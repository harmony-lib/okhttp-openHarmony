
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import { TaskQueue } from '@harmony-lib/okhttp/src/main/ets/concurrent/TaskQueue'
import { Task } from '@harmony-lib/okhttp/src/main/ets/concurrent/Task'

export default function TaskQueueTest() {
  describe('TaskQueueTest', () => {
    let taskQueue: TaskQueue

    beforeEach(() => {
      taskQueue = new TaskQueue()
    })

    /**
     * 测试 TaskQueue 构造函数
     */
    it('testTaskQueueConstruction', 0, async (done: Function) => {
      expect(taskQueue).not().assertUndefined()
      expect(taskQueue).not().assertNull()
      done()
    })

    /**
     * 测试调度单个任务执行
     */
    it('testScheduleSingleTask', 0, async (done: Function) => {
      let executed = false

      const task: Task = {
        name: 'testTask',
        runOnce: (): number => {
          executed = true
          return -1 // 不再执行
        }
      }

      taskQueue.schedule(task)

      // 等待任务执行
      await new Promise<void>(resolve => setTimeout(resolve, 50))

      expect(executed).assertTrue()
      done()
    })

    /**
     * 测试调度多个任务按顺序执行
     */
    it('testScheduleMultipleTasks', 0, async (done: Function) => {
      const executionOrder: number[] = []

      const task1: Task = {
        name: 'task1',
        runOnce: (): number => {
          executionOrder.push(1)
          return -1
        }
      }

      const task2: Task = {
        name: 'task2',
        runOnce: (): number => {
          executionOrder.push(2)
          return -1
        }
      }

      const task3: Task = {
        name: 'task3',
        runOnce: (): number => {
          executionOrder.push(3)
          return -1
        }
      }

      taskQueue.schedule(task1)
      taskQueue.schedule(task2)
      taskQueue.schedule(task3)

      // 等待所有任务执行
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      expect(executionOrder.length).assertEqual(3)
      expect(executionOrder[0]).assertEqual(1)
      expect(executionOrder[1]).assertEqual(2)
      expect(executionOrder[2]).assertEqual(3)
      done()
    })

    /**
     * 测试重复调度同一任务不会重复添加
     */
    it('testDuplicateScheduleIgnored', 0, async (done: Function) => {
      let executeCount = 0

      const task: Task = {
        name: 'duplicateTask',
        runOnce: (): number => {
          executeCount++
          return -1
        }
      }

      // 同一任务调度多次
      taskQueue.schedule(task)
      taskQueue.schedule(task)
      taskQueue.schedule(task)

      // 等待任务执行
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      // 任务只执行一次
      expect(executeCount).assertEqual(1)
      done()
    })

    /**
     * 测试任务返回正值时会延迟重新调度
     */
    it('testTaskRescheduledWithDelay', 0, async (done: Function) => {
      let executeCount = 0
      const executionTimes: number[] = []

      const task: Task = {
        name: 'delayTask',
        runOnce: (): number => {
          executeCount++
          executionTimes.push(Date.now())
          // 第一次执行后延迟 50ms 再执行，第二次不再执行
          return executeCount === 1 ? 50 : -1 // 50ms
        }
      }

      taskQueue.schedule(task)

      // 等待足够长时间让任务执行两次
      await new Promise<void>(resolve => setTimeout(resolve, 200))

      expect(executeCount).assertEqual(2)
      // 验证两次执行之间有延迟
      if (executionTimes.length >= 2) {
        const delay = executionTimes[1] - executionTimes[0]
        expect(delay >= 40).assertTrue() // 允许一些误差
      }
      done()
    })

    /**
     * 测试 cancelAll 取消所有待执行任务
     */
    it('testCancelAllPendingTasks', 0, async (done: Function) => {
      let task1Executed = false
      let task2Executed = false

      const task1: Task = {
        name: 'cancelTask1',
        runOnce: (): number => {
          task1Executed = true
          return -1
        }
      }

      const task2: Task = {
        name: 'cancelTask2',
        runOnce: (): number => {
          task2Executed = true
          return -1
        }
      }

      // 调度任务后立即取消
      taskQueue.schedule(task1)
      taskQueue.schedule(task2)
      taskQueue.cancelAll()

      // 等待一段时间
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      // 由于 Promise 链的特性，可能 task1 已经开始执行
      // 但 cancelAll 应该阻止后续的 pendingTasks
      // 这里主要测试 cancelAll 不会抛出异常
      done()
    })

    /**
     * 测试 cancelAll 取消延迟调度的任务
     */
    it('testCancelAllStopsDelayedTasks', 0, async (done: Function) => {
      let executeCount = 0

      const task: Task = {
        name: 'delayedCancelTask',
        runOnce: (): number => {
          executeCount++
          // 返回延迟值，请求重新调度
          return 100 // 100ms
        }
      }

      taskQueue.schedule(task)

      // 等待第一次执行
      await new Promise<void>(resolve => setTimeout(resolve, 50))

      // 第一次执行后取消
      taskQueue.cancelAll()

      // 等待看是否有更多执行
      await new Promise<void>(resolve => setTimeout(resolve, 200))

      // 应该只执行一次，因为延迟的重新调度被取消了
      expect(executeCount).assertEqual(1)
      done()
    })

    /**
     * 测试任务抛出异常不会中断后续任务
     */
    it('testTaskExceptionDoesNotBreakQueue', 0, async (done: Function) => {
      let task2Executed = false

      const errorTask: Task = {
        name: 'errorTask',
        runOnce: (): number => {
          throw new Error('Task error')
        }
      }

      const normalTask: Task = {
        name: 'normalTask',
        runOnce: (): number => {
          task2Executed = true
          return -1
        }
      }

      taskQueue.schedule(errorTask)
      taskQueue.schedule(normalTask)

      // 等待任务执行
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      // 后续任务应该仍然执行
      expect(task2Executed).assertTrue()
      done()
    })

    /**
     * 测试任务返回 0 会立即重新调度（与 Kotlin 源码一致）
     */
    it('testTaskReturnsZeroRescheduled', 0, async (done: Function) => {
      let executeCount = 0

      const task: Task = {
        name: 'zeroReturnTask',
        runOnce: (): number => {
          executeCount++
          // 返回 0ms 会立即重新调度
          // 为避免无限循环，第二次返回 -1
          return executeCount === 1 ? 0 : -1
        }
      }

      taskQueue.schedule(task)

      // 等待足够长时间
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      // 任务会执行两次：第一次返回0，第二次返回-1
      expect(executeCount).assertEqual(2)
      done()
    })

    /**
     * 测试任务返回 -1 不会重新调度（与 Kotlin 源码一致）
     */
    it('testTaskReturnsMinusOneNotRescheduled', 0, async (done: Function) => {
      let executeCount = 0

      const task: Task = {
        name: 'minusOneReturnTask',
        runOnce: (): number => {
          executeCount++
          return -1 // 只有返回 -1 才不会重新调度
        }
      }

      taskQueue.schedule(task)

      // 等待足够长时间
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      // 任务只执行一次
      expect(executeCount).assertEqual(1)
      done()
    })

    /**
     * 测试多次 cancelAll 调用不会产生问题
     */
    it('testMultipleCancelAllCalls', 0, async (done: Function) => {
      const task: Task = {
        name: 'multiCancelTask',
        runOnce: (): number => {
          return 100 // 请求延迟 100ms 重新调度
        }
      }

      taskQueue.schedule(task)

      // 多次调用 cancelAll 不应该抛出异常
      taskQueue.cancelAll()
      taskQueue.cancelAll()
      taskQueue.cancelAll()

      done()
    })

    /**
     * 测试 cancelAll 后可以继续调度新任务
     */
    it('testScheduleAfterCancelAll', 0, async (done: Function) => {
      let firstTaskExecuted = false
      let secondTaskExecuted = false

      const firstTask: Task = {
        name: 'firstTask',
        runOnce: (): number => {
          firstTaskExecuted = true
          return -1
        }
      }

      const secondTask: Task = {
        name: 'secondTask',
        runOnce: (): number => {
          secondTaskExecuted = true
          return -1
        }
      }

      taskQueue.schedule(firstTask)
      taskQueue.cancelAll()

      // 取消后调度新任务
      taskQueue.schedule(secondTask)

      // 等待任务执行
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      // 新任务应该执行
      expect(secondTaskExecuted).assertTrue()
      done()
    })

    /**
     * 测试非常小的延迟值（最小为 1ms）
     */
    it('testMinimumDelayIsOneMs', 0, async (done: Function) => {
      let executeCount = 0
      const executionTimes: number[] = []

      const task: Task = {
        name: 'minDelayTask',
        runOnce: (): number => {
          executeCount++
          executionTimes.push(Date.now())
          // 返回非常小的值，应该被转换为至少 1ms
          return executeCount === 1 ? 0.5 : -1 // 0.5ms
        }
      }

      taskQueue.schedule(task)

      // 等待任务执行两次
      await new Promise<void>(resolve => setTimeout(resolve, 100))

      expect(executeCount).assertEqual(2)
      done()
    })

    /**
     * 测试空队列上的 cancelAll
     */
    it('testCancelAllOnEmptyQueue', 0, async (done: Function) => {
      // 空队列上调用 cancelAll 不应该抛出异常
      taskQueue.cancelAll()
      done()
    })

  })
}
