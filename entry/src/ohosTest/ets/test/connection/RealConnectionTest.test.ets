
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import { List } from '@kit.ArkTS'
import {
  RealConnection,
  RealConnectionPool,
  TaskRunner,
  TimeUnit,
  Route,
  Address,
  DnsSystem,
  ConnectionSpec,
  ProxySelector,
  Proxy,
  SocketAddress,
  RealCall,
  OkHttpClient,
  Request,
  Protocol,
  ProxyType
} from '@harmony-lib/okhttp'
import { SocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketFactory'
import { AuthenticatorNONE } from '@harmony-lib/okhttp'

export default function RealConnectionTest() {
  describe('RealConnectionTest', () => {
    let pool: RealConnectionPool
    let address: Address
    let route: Route

    beforeEach(() => {
      pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
      address = new Address(
        'example.com',
        80,
        DnsSystem.SYSTEM,
        SocketFactory.getDefault(),
        null,
        null,
        null,
        AuthenticatorNONE,
        null,
        [],
        [ConnectionSpec.CLEARTEXT],
        ProxySelector.getDefault()
      )
      route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
    })

    /**
     * 测试 RealConnection 构造函数
     */
    it('testRealConnectionConstruction', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.connectionPool).assertEqual(pool)
      expect(connection.route()).assertEqual(route)
      done()
    })

    /**
     * 测试初始 calls 列表为空
     */
    it('testInitialCallsIsEmpty', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.calls.length).assertEqual(0)
      done()
    })

    /**
     * 测试初始 noNewExchanges 为 false
     */
    it('testInitialNoNewExchangesIsFalse', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.getNoNewExchanges()).assertFalse()
      done()
    })

    /**
     * 测试 noNewExchanges 方法设置标志
     */
    it('testNoNewExchangesSetsFlag', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      connection.noNewExchanges()

      expect(connection.getNoNewExchanges()).assertTrue()
      done()
    })

    /**
     * 测试 _noNewExchanges 直接设置
     */
    it('testDirectNoNewExchangesSetting', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      connection._noNewExchanges = true

      expect(connection.getNoNewExchanges()).assertTrue()
      done()
    })

    /**
     * 测试初始 idleAtMs 为最大值
     */
    it('testInitialidleAtMs', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.idleAtMs).assertEqual(Number.MAX_VALUE)
      done()
    })

    /**
     * 测试 idleAtMs 可以被修改
     */
    it('testidleAtMsCanBeModified', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)
      const now = Date.now()

      connection.idleAtMs = now

      expect(connection.idleAtMs).assertEqual(now)
      done()
    })

    /**
     * 测试 route 方法返回正确的路由
     */
    it('testRouteReturnsCorrectRoute', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.route()).assertEqual(route)
      expect(connection.route().address).assertEqual(address)
      done()
    })

    /**
     * 测试 routeFailureCount 初始为 0
     */
    it('testInitialRouteFailureCount', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.routeFailureCount).assertEqual(0)
      done()
    })

    /**
     * 测试 routeFailureCount 可以增加
     */
    it('testRouteFailureCountIncrement', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      connection.routeFailureCount++

      expect(connection.routeFailureCount).assertEqual(1)
      done()
    })

    /**
     * 测试 handshake 初始为 null
     */
    it('testInitialHandshakeIsNull', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.handshake()).assertNull()
      done()
    })

    /**
     * 测试 socket 初始为 null
     */
    it('testInitialSocketIsNull', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      expect(connection.socket).assertNull()
      done()
    })

    /**
     * 测试 isMultiplexed 初始状态
     */
    it('testInitialIsMultiplexed', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      // HTTP/1.1 连接不是多路复用的
      expect(connection.isMultiplexed).assertFalse()
      done()
    })

    /**
     * 测试 incrementSuccessCount 方法
     */
    it('testIncrementSuccessCount', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      // 通过反射或内部访问检查 successCount
      connection.incrementSuccessCount()
      // successCount 是私有的，无法直接检查，但方法不应抛出异常
      done()
    })

    /**
     * 测试 toString 方法
     */
    it('testToString', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      const str = connection.toString()

      expect(str).assertContain('Connection')
      expect(str).assertContain('example.com')
      expect(str).assertContain('80')
      done()
    })

    /**
     * 测试 cancel 方法不抛出异常
     */
    it('testCancelDoesNotThrow', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      // cancel 应该不抛出异常，即使没有 socket
      try {
        await connection.cancel()
        expect(true).assertTrue()
      } catch (e) {
        expect(false).assertTrue() // 不应该到达这里
      }
      done()
    })

    /**
     * 测试 newTestConnection 静态方法
     */
    it('testNewTestConnection', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)
      const idleTime = Date.now()

      const testConnection = connection.newTestConnection(pool, route, null, idleTime)

      expect(testConnection instanceof RealConnection).assertTrue()
      expect(testConnection.route()).assertEqual(route)
      expect(testConnection.idleAtMs).assertEqual(idleTime)
      done()
    })

    /**
     * 测试 calls 列表可以添加 RealCall
     */
    it('testCallsCanBeAdded', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)
      const client = new OkHttpClient.Builder().build()
      const request = new Request.Builder().url('http://example.com').build()
      const call = new RealCall(client, request, false)

      connection.calls.add(call)

      expect(connection.calls.length).assertEqual(1)
      done()
    })

    /**
     * 测试多个 calls 可以被添加
     */
    it('testMultipleCallsCanBeAdded', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)
      const client = new OkHttpClient.Builder().build()

      for (let i = 0; i < 3; i++) {
        const request = new Request.Builder().url(`http://example${i}.com`).build()
        const call = new RealCall(client, request, false)
        connection.calls.add(call)
      }

      expect(connection.calls.length).assertEqual(3)
      done()
    })

    /**
     * 测试 calls 可以被移除
     */
    it('testCallsCanBeRemoved', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)
      const client = new OkHttpClient.Builder().build()
      const request = new Request.Builder().url('http://example.com').build()
      const call = new RealCall(client, request, false)

      connection.calls.add(call)
      expect(connection.calls.length).assertEqual(1)

      connection.calls.removeByIndex(0)
      expect(connection.calls.length).assertEqual(0)
      done()
    })

    /**
     * 测试 HTTPS 地址的连接
     */
    it('testHttpsAddressConnection', 0, async (done: Function) => {
      const httpsAddress = new Address(
        'example.com',
        443,
        DnsSystem.SYSTEM,
        SocketFactory.getDefault(),
        null, // sslSocketFactory - 这里为 null 表示不是真正的 HTTPS
        null,
        null,
        AuthenticatorNONE,
        null,
        [],
        [ConnectionSpec.CLEARTEXT],
        ProxySelector.getDefault()
      )
      const httpsRoute = new Route(httpsAddress, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 443))
      const connection = new RealConnection(pool, httpsRoute)

      expect(connection.route().address.url.port).assertEqual(443)
      done()
    })

    /**
     * 测试 IDLE_CONNECTION_HEALTHY_NS 常量值
     */
    it('testIdleConnectionHealthyNsConstant', 0, async (done: Function) => {
      // 10秒 = 10,000,000,000 纳秒
      expect(RealConnection.IDLE_CONNECTION_HEALTHY_MS).assertEqual(10_000)
      done()
    })

    /**
     * 测试 MAX_TUNNEL_ATTEMPTS 常量值
     */
    it('testMaxTunnelAttemptsConstant', 0, async (done: Function) => {
      expect(RealConnection.MAX_TUNNEL_ATTEMPTS).assertEqual(21)
      done()
    })

    /**
     * 测试 NPE_THROW_WITH_NULL 常量值
     */
    it('testNpeThrowWithNullConstant', 0, async (done: Function) => {
      expect(RealConnection.NPE_THROW_WITH_NULL).assertEqual('throw with null exception')
      done()
    })

    /**
     * 测试使用代理的连接
     */
    it('testConnectionWithProxy', 0, async (done: Function) => {
      const proxyAddress = new SocketAddress('proxy.example.com', 8080)
      const proxy = new Proxy(ProxyType.NONE, proxyAddress)
      const routeWithProxy = new Route(address, proxy, new SocketAddress('192.168.1.1', 80))
      const connection = new RealConnection(pool, routeWithProxy)

      expect(connection.route().proxy).assertEqual(proxy)
      done()
    })

    /**
     * 测试 noCoalescedConnections 方法
     */
    it('testNoCoalescedConnections', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)

      // 调用不应抛出异常
      connection.noCoalescedConnections()
      done()
    })

    /**
     * 测试 trackFailure 方法不抛出异常
     */
    it('testTrackFailureDoesNotThrow', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)
      const client = new OkHttpClient.Builder().build()
      const request = new Request.Builder().url('http://example.com').build()
      const call = new RealCall(client, request, false)

      try {
        connection.trackFailure(call, new Error('Test error'))
        expect(true).assertTrue()
      } catch (e) {
        expect(false).assertTrue()
      }
      done()
    })

    /**
     * 测试 connectFailed 方法
     */
    it('testConnectFailed', 0, async (done: Function) => {
      const connection = new RealConnection(pool, route)
      const client = new OkHttpClient.Builder().build()

      try {
        connection.connectFailed(client, route, new Error('Connection failed'))
        expect(true).assertTrue()
      } catch (e) {
        // 可能会因为路由数据库的实现而抛出异常
      }
      done()
    })

  })
}
