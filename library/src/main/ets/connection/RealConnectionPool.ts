
import { TimeUnit } from "../utils/TimeUnit"
import { List } from "@kit.ArkTS"
import { Route } from "../Route"
import { RealCall } from "./RealCall"
import { Address } from "../Address"
import { RealConnection } from "./RealConnection"
import { ConnectionPool } from "../ConnectionPool"
import { TaskRunner } from "../concurrent/TaskRunner"
import { TaskQueue } from "../concurrent/TaskQueue"
import { Task } from "../concurrent/Task"
import { kotlinRequire } from "../utils/Utils"
import { IllegalArgumentException } from "../Error/error"
import { LogUtil } from "../utils/LogUtils"

/** okHttp name prefix for task and thread names */
const okHttpName = "OkHttp"


export class RealConnectionPool {
  private taskRunner: TaskRunner
  /** The maximum number of idle connections for each address. */
  private maxIdleConnections: number
  private keepAliveDuration: number
  private timeUnit: TimeUnit

  // 异步锁: 用于保护连接池的并发访问
  private acquireLock: Promise<void> = Promise.resolve()

  /** keep-alive duration in milliseconds */
  private keepAliveDurationMs: number

  /** Queue for scheduling cleanup tasks */
  private cleanupQueue: TaskQueue

  /** All connections in the pool */
  private connections: Array<RealConnection> = new Array<RealConnection>()

  /** Cleanup task for evicting idle connections */
  private cleanupTask: Task

  constructor(taskRunner: TaskRunner, maxIdleConnections: number, keepAliveDuration: number, timeUnit: TimeUnit) {
    kotlinRequire(keepAliveDuration > 0, `keepAliveDuration <= 0: ${keepAliveDuration}`)

    this.taskRunner = taskRunner
    this.maxIdleConnections = maxIdleConnections
    this.keepAliveDuration = keepAliveDuration
    this.timeUnit = timeUnit

    // Convert keepAliveDuration to milliseconds
    this.keepAliveDurationMs = timeUnit.toMillis(keepAliveDuration)

    // Initialize cleanup queue
    this.cleanupQueue = taskRunner.newQueue()

    // Initialize cleanup task
    this.cleanupTask = {
      name: `${okHttpName} ConnectionPool`,
      runOnce: (): number => {
        return this.cleanup(Date.now())
      }
    }
  }

  /**
   * Returns the RealConnectionPool from a ConnectionPool.
   */
  static get(connectionPool: ConnectionPool): RealConnectionPool {
    return connectionPool.delegate
  }

  idleConnectionCount(): number {
    return this.connections.filter(conn => conn.calls.length === 0).length;
  }

  connectionCount(): number {
    return this.connections.length;
  }

  /**
   * Attempts to acquire a recycled connection to [address] for [call]. Returns true if a connection
   * was acquired.
   *
   * If [routes] is non-null these are the resolved routes (ie. IP addresses) for the connection.
   * This is used to coalesce related domains to the same HTTP/2 connection, such as `square.com`
   * and `square.ca`.
   */
  async callAcquirePooledConnection(address: Address, call: RealCall, routes: List<Route> | null, requireMultiplexed: boolean): Promise<boolean> {
    // 使用异步锁确保同一时间只有一个请求在获取连接
    // 关键: 先创建新锁,再等待旧锁,确保锁链不会断开
    let releaseLock: () => void
    const previousLock = this.acquireLock
    this.acquireLock = new Promise<void>(resolve => {
      releaseLock = resolve
    })

    // 等待之前的操作完成
    await previousLock
    try {
      for (const connection of this.connections) {
        // synchronized(connection) {
        if (requireMultiplexed && !connection.isMultiplexed){
          continue
          // return@synchronized
        }
        if (!await connection.isEligible(address, routes)){
          continue
        } // return@synchronized
        call.acquireConnectionNoEvents(connection)
        return true
        // }
      }
      return false
    } finally {
      // 释放锁,允许下一个请求继续
      releaseLock!()
    }
  }

  put(connection: RealConnection): void {
    // connection.assertThreadHoldsLock()
    this.connections.push(connection);
    this.cleanupQueue.schedule(this.cleanupTask)
  }

  delete(connection: RealConnection): void{
    const index = this.connections.indexOf(connection)
    if (index !== -1) {
      this.connections.splice(index, 1)
    }
  }

  /**
   * Notify this pool that [connection] has become idle. Returns true if the connection has been
   * removed from the pool and should be closed.
   */
  connectionBecameIdle(connection: RealConnection): boolean {
    // connection.assertThreadHoldsLock()
    if (connection.getNoNewExchanges() || this.maxIdleConnections === 0) {
      connection._noNewExchanges = true;
      const index = this.connections.indexOf(connection);
      if (index !== -1) {
        this.connections.splice(index, 1);
      }
      if (this.connections.length === 0) {
        this.cleanupQueue.cancelAll()
      }
      return true;
    } else {
      this.cleanupQueue.schedule(this.cleanupTask)
      return false;
    }
  }

  evictAll(): void {
    // 遍历所有连接，关闭空闲的连接
    const toClose: RealConnection[] = []

    for (let i = this.connections.length - 1; i >= 0; i--) {
      const connection = this.connections[i]
      if (connection.calls.length === 0) {
        this.connections.splice(i, 1)
        connection._noNewExchanges = true
        toClose.push(connection)
      }
    }

    // 关闭连接
    for (const connection of toClose) {
      connection.cancel().catch(() => {
        // 忽略关闭错误
      })
    }

    if (this.connections.length === 0) {
      this.cleanupQueue.cancelAll()
    }
  }

  /**
   * Performs maintenance on this pool, evicting the connection that has been idle the longest if
   * either it has exceeded the keep alive limit or the idle connections limit.
   *
   * Returns the duration in milliseconds to sleep until the next scheduled call to this method.
   * Returns -1 if no further cleanups are required.
   */
  cleanup(now: number): number {
    let inUseConnectionCount = 0
    let idleConnectionCount = 0
    let longestIdleConnection: RealConnection | null = null
    let longestIdleDurationMs = Number.MIN_SAFE_INTEGER

    // Find either a connection to evict, or the time that the next eviction is due.
    for (const connection of this.connections) {
      // If the connection is in use, keep searching.
      if (this.pruneAndGetAllocationCount(connection, now) > 0) {
        inUseConnectionCount++
      } else {
        idleConnectionCount++

        // If the connection is ready to be evicted, we're done.
        const idleDurationMs = now - connection.idleAtMs
        if (idleDurationMs > longestIdleDurationMs) {
          longestIdleDurationMs = idleDurationMs
          longestIdleConnection = connection
        }
      }
    }

    if (longestIdleDurationMs >= this.keepAliveDurationMs ||
      idleConnectionCount > this.maxIdleConnections) {
      // We've chosen a connection to evict. Confirm it's still okay to be evict, then close it.
      const connection = longestIdleConnection!
      // Double check: connection should still be idle
      if (connection.calls.length > 0) {
        return 0 // No longer idle. 0ms = 立即执行
      }
      if (connection.idleAtMs + longestIdleDurationMs !== now) {
        return 0 // No longer oldest. 0ms = 立即执行
      }
      connection._noNewExchanges = true
      const index = this.connections.indexOf(connection)
      if (index !== -1) {
        this.connections.splice(index, 1)
      }

      // Close socket quietly
      connection.cancel().catch(() => {
        // Ignore close errors
      })

      if (this.connections.length === 0) {
        this.cleanupQueue.cancelAll()
      }

      // Clean up again immediately.
      return 0 // 0ms = 立即执行
    } else if (idleConnectionCount > 0) {
      // A connection will be ready to evict soon.
      return this.keepAliveDurationMs - longestIdleDurationMs
    } else if (inUseConnectionCount > 0) {
      // All connections are in use. It'll be at least the keep alive duration 'til we run again.
      return this.keepAliveDurationMs
    } else {
      // No connections, idle or in use.
      return -1
    }
  }

  /**
   * Prunes any leaked calls and then returns the number of remaining live calls on [connection].
   * Calls are leaked if the connection is tracking them but the application code has abandoned
   * them. Leak detection is imprecise and relies on garbage collection.
   *
   * Note: In TypeScript/ArkTS, we don't have WeakReference like Java, so leak detection is limited.
   * We simply return the current call count.
   */
  private pruneAndGetAllocationCount(connection: RealConnection, now: number): number {
    const references = connection.calls
    let i = 0
    while (i < references.length) {
      const reference = references.get(i)

      // In TypeScript/ArkTS, we don't have weak references like Java, so we just check if the
      // reference exists
      if (reference !== null && reference !== undefined) {
        i++
        continue
      }

      // We've discovered a leaked call. This is an application bug.
      const message = `A connection to ${connection.route().address.url} was leaked. ` +
        `Did you forget to close a response body?`
      LogUtil.warn(message)

      references.removeByIndex(i)
      connection._noNewExchanges = true

      // If this was the last allocation, the connection is eligible for immediate eviction.
      if (references.length === 0) {
        connection.idleAtMs = now - this.keepAliveDurationMs
        return 0
      }
    }

    return references.length
  }
}
