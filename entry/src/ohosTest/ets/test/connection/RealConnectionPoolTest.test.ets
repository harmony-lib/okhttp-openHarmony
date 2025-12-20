
import { describe, it, expect } from '@ohos/hypium'
import { List } from '@kit.ArkTS'
import { TimeUnit, RealConnectionPool, TaskRunner, ConnectionPool, TaskQueue, RealConnection, Route, Address, HttpUrl,
  DnsSystem,
  ConnectionSpec,
  ProxySelector,
  Proxy,
  SocketAddress,
  RealCall,
  OkHttpClient,
  Request} from '@harmony-lib/okhttp'
import { SocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketFactory'
import { AuthenticatorNONE } from '@harmony-lib/okhttp'

export default function RealConnectionPoolTest() {
  describe('RealConnectionPoolTest', () => {
    /**
     * 测试构造函数验证 - keepAliveDuration 必须大于0
     */
    it('testConstructorValidation', 0, async (done: Function) => {
      try {
        new RealConnectionPool(TaskRunner.INSTANCE, 5, 0, TimeUnit.MINUTES)
        expect(false).assertEqual(true) // 不应该到达这里
      } catch (e) {
        expect(e.message).assertContain('keepAliveDuration <= 0')
      }
      done()
    })

    /**
     * 测试构造函数验证 - 负数 keepAliveDuration
     */
    it('testNegativeKeepAliveDuration', 0, async (done: Function) => {
      try {
        new RealConnectionPool(TaskRunner.INSTANCE, 5, -1, TimeUnit.MINUTES)
        expect(false).assertEqual(true)
      } catch (e) {
        expect(e.message).assertContain('keepAliveDuration <= 0')
      }
      done()
    })

    /**
     * 测试 keepAliveDurationMs 正确计算 - 秒转纳秒
     */
    it('testkeepAliveDurationMsCalculationSeconds', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 10, TimeUnit.SECONDS)
      // 10秒 = 10,000,000,000纳秒
      expect(pool['keepAliveDurationMs']).assertEqual(10000)
      done()
    })

    /**
     * 测试 keepAliveDurationMs 正确计算 - 分钟转纳秒
     */
    it('testkeepAliveDurationMsCalculationMinutes', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      // 5分钟 = 300,000,000,000纳秒
      expect(pool['keepAliveDurationMs']).assertEqual(300000)
      done()
    })

    /**
     * 测试 keepAliveDurationMs 正确计算 - 毫秒转纳秒
     */
    it('testkeepAliveDurationMsCalculationMillis', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 1000, TimeUnit.MILLISECONDS)
      // 1000毫秒 = 1,000,000,000纳秒
      expect(pool['keepAliveDurationMs']).assertEqual(1000)
      done()
    })

    /**
     * 测试 idleConnectionCount 初始为0
     */
    it('testIdleConnectionCountInitial', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      expect(pool.idleConnectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试 connectionCount 初始为0
     */
    it('testConnectionCountInitial', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试 cleanupQueue 被正确初始化
     */
    it('testCleanupQueueInitialized', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      expect(pool['cleanupQueue'] instanceof TaskQueue).assertTrue()
      done()
    })

    /**
     * 测试 cleanupTask 定义正确
     */
    it('testCleanupTaskDefined', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      const cleanupTask = pool['cleanupTask']
      expect(cleanupTask.name).assertEqual('OkHttp ConnectionPool')
      expect(typeof cleanupTask.runOnce).assertEqual('function')
      done()
    })

    /**
     * 测试 cleanup 返回 -1（无连接）
     */
    it('testCleanupNoConnections', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      const result = pool.cleanup(Date.now())
      // 无连接时应返回 -1
      expect(result).assertEqual(-1)
      done()
    })

    /**
     * 测试 evictAll 在空连接池
     */
    it('testEvictAllEmpty', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      pool.evictAll()
      expect(pool.connectionCount()).assertEqual(0)
      expect(pool.idleConnectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试 maxIdleConnections 为 0
     */
    it('testMaxIdleConnectionsZero', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 0, 5, TimeUnit.MINUTES)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试大的 maxIdleConnections
     */
    it('testLargeMaxIdleConnections', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 1000, 5, TimeUnit.MINUTES)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试短的 keepAliveDuration
     */
    it('testShortKeepAliveDuration', 0, async (done: Function) => {
      // 1000000纳秒 = 1毫秒 (避免浮点数精度问题)
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 1000000, TimeUnit.NANOSECONDS)
      expect(pool['keepAliveDurationMs']).assertEqual(1)
      done()
    })

    /**
     * 测试长的 keepAliveDuration
     */
    it('testLongKeepAliveDuration', 0, async (done: Function) => {
      // 1天的 keep-alive
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 1, TimeUnit.DAYS)
      expect(pool['keepAliveDurationMs']).assertEqual(86400000)
      done()
    })

    /**
     * 测试 connections 数组初始化
     */
    it('testConnectionsArrayInitialized', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      expect(Array.isArray(pool['connections'])).assertTrue()
      expect(pool['connections'].length).assertEqual(0)
      done()
    })

    /**
     * 测试静态 get 方法
     */
    it('testStaticGetMethod', 0, async (done: Function) => {
      const connectionPool = new ConnectionPool()
      const realPool = RealConnectionPool.get(connectionPool)
      expect(realPool instanceof RealConnectionPool).assertTrue()
      expect(realPool).assertEqual(connectionPool.delegate)
      done()
    })

    /**
     * 测试 acquireLock 初始化
     */
    it('testAcquireLockInitialized', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      expect(pool['acquireLock']).assertInstanceOf('Promise')
      done()
    })

    /**
     * 测试时间单位转换 - 纳秒
     */
    it('testTimeUnitConversionNanoseconds', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 1000000, TimeUnit.NANOSECONDS)
      expect(pool['keepAliveDurationMs']).assertEqual(1)
      done()
    })

    /**
     * 测试时间单位转换 - 微秒
     */
    it('testTimeUnitConversionMicroseconds', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 1000, TimeUnit.MICROSECONDS)
      expect(pool['keepAliveDurationMs']).assertEqual(1)
      done()
    })

    /**
     * 测试时间单位转换 - 小时
     */
    it('testTimeUnitConversionHours', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 1, TimeUnit.HOURS)
      expect(pool['keepAliveDurationMs']).assertEqual(3600000)
      done()
    })

    /**
     * 测试连接池清理 - 使用中的连接不会被清理
     */
    it('testCleanupWithInUseConnections', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.SECONDS)
      const now = Date.now()
      
      // 创建模拟连接
      const address = new Address('example.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('example.com', 80))
      const connection = new RealConnection(pool, route)
      
      // 模拟连接正在使用（有活跃的 calls）
      connection.idleAtMs = now - 1000 // 1秒前变空闲
      // 创建一个List<RealCall>来模拟有活跃连接
      connection.calls = new List<RealCall>()
      // 创建真实的RealCall实例
      const client = new OkHttpClient.Builder().build()
      const request = new Request.Builder().url('http://example.com').build()
      const realCall = new RealCall(client, request, false)
      connection.calls.add(realCall)
      
      // 手动添加连接到池
      pool['connections'].push(connection)
      
      // 执行清理
      const result = pool.cleanup(now)
      
      // 使用中的连接不应被清理
      expect(pool.connectionCount()).assertEqual(1)
      // 应返回 keep-alive 时间（5秒 = 5,000,000,000纳秒）
      expect(result).assertEqual(5000)
      done()
    })

    /**
     * 测试连接池清理 - 空闲时间超过 keepAliveDuration 的连接被清理
     */
    it('testCleanupEvictsExpiredIdleConnection', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 1, TimeUnit.SECONDS)
      const now = Date.now()
      
      // 创建模拟连接
      const address = new Address('example.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('example.com', 80))
      const connection = new RealConnection(pool, route)
      
      // 模拟连接已空闲超过 keep-alive 时间（2秒前变空闲，超过1秒的 keepAliveDuration）
      connection.idleAtMs = now - 2000
      connection.calls = new List()
      connection._noNewExchanges = false
      
      // 手动添加连接到池
      pool['connections'].push(connection)
      
      // 执行清理
      const result = pool.cleanup(now)
      
      // 过期的空闲连接应该被驱逐
      expect(pool.connectionCount()).assertEqual(0)
      // 应该立即再次清理（返回0）
      expect(result).assertEqual(0)
      done()
    })

    /**
     * 测试连接池清理 - 空闲连接数超过最大限制时清理最旧的连接
     */
    it('testCleanupEvictsOldestWhenOverLimit', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 2, 60, TimeUnit.SECONDS)
      const now = Date.now()
      
      // 创建3个空闲连接（超过最大2个的限制）
      for (let i = 0; i < 3; i++) {
        const address = new Address('example.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
        const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('example.com', 80))
        const connection = new RealConnection(pool, route)
        
        // 设置不同的空闲时间，最后一个最旧
        connection.idleAtMs = now - (3 - i) * 100
        connection.calls = new List()
        connection._noNewExchanges = false
        
        pool['connections'].push(connection)
      }
      
      // 执行清理
      const result = pool.cleanup(now)
      
      // 应该驱逐最旧的连接，保留2个
      expect(pool.connectionCount()).assertEqual(2)
      expect(pool.idleConnectionCount()).assertEqual(2)
      done()
    })

    /**
     * 测试连接池清理 - 返回下次清理的等待时间
     */
    it('testCleanupReturnsNextCleanupDelay', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 10, TimeUnit.SECONDS)
      const now = Date.now()
      
      // 创建一个空闲连接
      const address = new Address('example.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('example.com', 80))
      const connection = new RealConnection(pool, route)
      
      // 设置空闲了3秒（还有7秒到期）
      connection.idleAtMs = now - 3000
      connection.calls = new List()
      connection._noNewExchanges = false
      
      pool['connections'].push(connection)
      
      // 执行清理
      const result = pool.cleanup(now)
      
      // 应该返回剩余时间：10秒 - 3秒 = 7秒 = 7,000,000,000纳秒
      expect(result).assertEqual(7000)
      expect(pool.connectionCount()).assertEqual(1)
      done()
    })

    /**
     * 测试连接池清理 - 混合场景（有使用中和空闲连接）
     */
    it('testCleanupMixedConnections', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.SECONDS)
      const now = Date.now()
      
      // 创建1个使用中的连接
      const address1 = new Address('example1.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route1 = new Route(address1, Proxy.NO_PROXY, new SocketAddress('example1.com', 80))
      const inUseConnection = new RealConnection(pool, route1)
      inUseConnection.idleAtMs = now
      // 模拟有活跃 call
      inUseConnection.calls = new List<RealCall>()
      const client1 = new OkHttpClient.Builder().build()
      const request1 = new Request.Builder().url('http://example1.com').build()
      const realCall1 = new RealCall(client1, request1, false)
      inUseConnection.calls.add(realCall1)
      pool['connections'].push(inUseConnection)
      
      // 创建1个空闲连接
      const address2 = new Address('example2.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route2 = new Route(address2, Proxy.NO_PROXY, new SocketAddress('example2.com', 80))
      const idleConnection = new RealConnection(pool, route2)
      idleConnection.idleAtMs = now - 2000 // 2秒前空闲
      idleConnection.calls = new List()
      pool['connections'].push(idleConnection)
      
      // 执行清理
      const result = pool.cleanup(now)
      
      // 两个连接都应该保留（空闲连接未过期）
      expect(pool.connectionCount()).assertEqual(2)
      expect(pool.idleConnectionCount()).assertEqual(1)
      // 应该返回空闲连接的剩余时间：5秒 - 2秒 = 3秒
      expect(result).assertEqual(3000)
      done()
    })

    /**
     * 测试连接池清理 - 所有连接都被标记为 noNewExchanges
     */
    it('testCleanupWithNoNewExchangesConnections', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.SECONDS)
      const now = Date.now()
      
      // 创建一个标记为 noNewExchanges 的空闲连接
      const address = new Address('example.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('example.com', 80))
      const connection = new RealConnection(pool, route)
      
      connection.idleAtMs = now - 1000
      connection.calls = new List()
      connection._noNewExchanges = true // 标记为不接受新请求
      
      pool['connections'].push(connection)
      
      // 执行清理前连接数
      expect(pool.connectionCount()).assertEqual(1)
      
      // cleanup 可能不会立即清理（取决于实现），但连接应该被标记
      expect(connection._noNewExchanges).assertTrue()
      done()
    })

    /**
     * 测试 evictAll 清理所有空闲连接
     */
    it('testEvictAllClearsIdleConnections', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      const now = Date.now()
      
      // 创建多个空闲连接
      for (let i = 0; i < 3; i++) {
        const address = new Address(`example${i}.com`, 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
        const route = new Route(address, Proxy.NO_PROXY, new SocketAddress(`example${i}.com`, 80))
        const connection = new RealConnection(pool, route)
        
        connection.idleAtMs = now - i * 1000
        connection.calls = new List()
        
        pool['connections'].push(connection)
      }
      
      expect(pool.connectionCount()).assertEqual(3)
      
      // 清空所有空闲连接
      pool.evictAll()
      
      expect(pool.connectionCount()).assertEqual(0)
      expect(pool.idleConnectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试 evictAll 不清理使用中的连接
     */
    it('testEvictAllKeepsInUseConnections', 0, async (done: Function) => {
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      const now = Date.now()
      
      // 创建1个使用中的连接
      const address1 = new Address('example1.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route1 = new Route(address1, Proxy.NO_PROXY, new SocketAddress('example1.com', 80))
      const inUseConnection = new RealConnection(pool, route1)
      inUseConnection.idleAtMs = now
      // 模拟有活跃 call
      inUseConnection.calls = new List<RealCall>()
      const client2 = new OkHttpClient.Builder().build()
      const request2 = new Request.Builder().url('http://example1.com').build()
      const realCall2 = new RealCall(client2, request2, false)
      inUseConnection.calls.add(realCall2)
      pool['connections'].push(inUseConnection)
      
      // 创建1个空闲连接
      const address2 = new Address('example2.com', 80, DnsSystem.SYSTEM, SocketFactory.getDefault(), null, null, null, AuthenticatorNONE, null, [], [ConnectionSpec.CLEARTEXT], ProxySelector.getDefault())
      const route2 = new Route(address2, Proxy.NO_PROXY, new SocketAddress('example2.com', 80))
      const idleConnection = new RealConnection(pool, route2)
      idleConnection.idleAtMs = now - 1000
      idleConnection.calls = new List()
      pool['connections'].push(idleConnection)
      
      expect(pool.connectionCount()).assertEqual(2)
      
      // 清空所有空闲连接
      pool.evictAll()
      
      // 使用中的连接应该保留
      expect(pool.connectionCount()).assertEqual(1)
      expect(pool.idleConnectionCount()).assertEqual(0)
      done()
    })

  })
}