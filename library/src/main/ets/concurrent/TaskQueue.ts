import { Task } from "./Task"
import { hilog } from "@kit.PerformanceAnalysisKit";

interface ScheduledTask {
  task: Task
  executeAtMs: number
}

/**
 * 任务队列 - 使用轮询机制替代频繁的 setTimeout
 * 核心思路：一个全局 setInterval 定期检查任务，避免创建/销毁定时器的开销
 */
export class TaskQueue {
  /** 待执行的任务队列 */
  private tasks: Map<Task, number> = new Map()  // Task -> executeAtMs
  
  /** 全局轮询定时器 */
  private static pollTimer: number | null = null
  
  /** 所有活跃的队列实例 */
  private static activeQueues: Set<TaskQueue> = new Set()
  
  /** 队列是否已关闭 */
  private shutdown: boolean = false

  constructor() {
    TaskQueue.activeQueues.add(this)
    TaskQueue.ensurePollTimer()
  }

  /**
   * 确保全局轮询定时器在运行
   */
  private static ensurePollTimer(): void {
    if (TaskQueue.pollTimer === null && TaskQueue.activeQueues.size > 0) {
      // 每 10ms 检查一次所有队列
      TaskQueue.pollTimer = setInterval(() => {
        const now = Date.now()
        for (const queue of TaskQueue.activeQueues) {
          queue.executeDueTasks(now)
        }
      }, 10) as unknown as number
    }
  }

  /**
   * 停止全局轮询定时器
   */
  private static stopPollTimer(): void {
    if (TaskQueue.pollTimer !== null && TaskQueue.activeQueues.size === 0) {
      clearInterval(TaskQueue.pollTimer)
      TaskQueue.pollTimer = null
    }
  }

  /**
   * 调度一个任务执行
   * @param task 要执行的任务
   * @param delayMs 延迟时间（毫秒），默认立即执行
   */
  schedule(task: Task, delayMs: number = 0): void {
    if (this.shutdown) {
      return
    }

    const now = Date.now()
    const delay = Math.max(1, delayMs) // 最小 1ms
    const executeAtMs = now + delay

    // 直接设置或更新执行时间，无需复杂逻辑
    this.tasks.set(task, executeAtMs)
  }

  /**
   * 执行所有到期的任务
   */
  private executeDueTasks(now: number): void {
    const tasksToRun: Task[] = []
    
    // 收集到期的任务
    for (const [task, executeAtMs] of this.tasks.entries()) {
      if (executeAtMs <= now) {
        tasksToRun.push(task)
        this.tasks.delete(task)
      }
    }

    // 执行任务
    for (const task of tasksToRun) {
      try {
        const nextDelayMs = task.runOnce()
        
        // 与 Kotlin 源码一致：只有返回 -1 才不调度，其他值都会调度
        if (nextDelayMs !== -1) {
          this.schedule(task, nextDelayMs)
        }
      } catch (e) {
        hilog.error(0, 'TaskQueue', `Task ${task.name} failed: ${e}`)
      }
    }
  }

  /**
   * 取消所有待执行的任务
   */
  cancelAll(): void {
    this.tasks.clear()
  }

  /**
   * 关闭队列
   */
  shutdownQueue(): void {
    this.shutdown = true
    this.cancelAll()
    TaskQueue.activeQueues.delete(this)
    TaskQueue.stopPollTimer()
  }

  /**
   * 获取待执行任务数量
   */
  getPendingTaskCount(): number {
    return this.tasks.size
  }
}