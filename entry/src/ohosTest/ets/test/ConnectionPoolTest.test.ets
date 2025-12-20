
import { describe, it, expect } from '@ohos/hypium'
import { ConnectionPool, RealConnectionPool, TimeUnit } from '@harmony-lib/okhttp'

export default function ConnectionPoolTest() {
  describe('ConnectionPoolTest', () => {
    /**
     * 测试默认构造函数
     */
    it('testDefaultConstructor', 0, async (done: Function) => {
      const pool = new ConnectionPool()
      // 默认配置：5个最大空闲连接，5分钟 keep-alive
      expect(pool.idleConnectionCount()).assertEqual(0)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试自定义参数构造函数
     */
    it('testCustomConstructor', 0, async (done: Function) => {
      const pool = new ConnectionPool(10, 30, TimeUnit.SECONDS)
      expect(pool.idleConnectionCount()).assertEqual(0)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试 idleConnectionCount() 初始值
     */
    it('testIdleConnectionCountInitial', 0, async (done: Function) => {
      const pool = new ConnectionPool()
      expect(pool.idleConnectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试 connectionCount() 初始值
     */
    it('testConnectionCountInitial', 0, async (done: Function) => {
      const pool = new ConnectionPool()
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试 evictAll() 在空连接池上调用
     */
    it('testEvictAllOnEmptyPool', 0, async (done: Function) => {
      const pool = new ConnectionPool()
      // 在空连接池上调用不应抛出错误
      pool.evictAll()
      expect(pool.idleConnectionCount()).assertEqual(0)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试不同时间单位的配置
     */
    it('testDifferentTimeUnits', 0, async (done: Function) => {
      const poolSeconds = new ConnectionPool(5, 300, TimeUnit.SECONDS)
      const poolMinutes = new ConnectionPool(5, 5, TimeUnit.MINUTES)
      const poolMillis = new ConnectionPool(5, 300000, TimeUnit.MILLISECONDS)
      // 所有池应该正常创建
      expect(poolSeconds.connectionCount()).assertEqual(0)
      expect(poolMinutes.connectionCount()).assertEqual(0)
      expect(poolMillis.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试最大空闲连接数为0
     */
    it('testMaxIdleConnectionsZero', 0, async (done: Function) => {
      const pool = new ConnectionPool(0, 5, TimeUnit.MINUTES)
      expect(pool.idleConnectionCount()).assertEqual(0)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试大的最大空闲连接数
     */
    it('testLargeMaxIdleConnections', 0, async (done: Function) => {
      const pool = new ConnectionPool(100, 10, TimeUnit.MINUTES)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试短的 keep-alive 时间
     */
    it('testShortKeepAlive', 0, async (done: Function) => {
      const pool = new ConnectionPool(5, 1, TimeUnit.SECONDS)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试长的 keep-alive 时间
     */
    it('testLongKeepAlive', 0, async (done: Function) => {
      const pool = new ConnectionPool(5, 60, TimeUnit.MINUTES)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试纳秒时间单位
     */
    it('testNanosecondTimeUnit', 0, async (done: Function) => {
      const pool = new ConnectionPool(5, 5000000000, TimeUnit.NANOSECONDS)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试微秒时间单位
     */
    it('testMicrosecondTimeUnit', 0, async (done: Function) => {
      const pool = new ConnectionPool(5, 5000000, TimeUnit.MICROSECONDS)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试小时时间单位
     */
    it('testHourTimeUnit', 0, async (done: Function) => {
      const pool = new ConnectionPool(5, 1, TimeUnit.HOURS)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试天时间单位
     */
    it('testDayTimeUnit', 0, async (done: Function) => {
      const pool = new ConnectionPool(5, 1, TimeUnit.DAYS)
      expect(pool.connectionCount()).assertEqual(0)
      done()
    })

    /**
     * 测试连接池委托是否正确创建
     */
    it('testDelegateCreation', 0, async (done: Function) => {
      const pool = new ConnectionPool()
      
      // 验证 delegate 存在
      expect(pool.delegate instanceof RealConnectionPool).assertTrue()
      done()
    })

  })
}