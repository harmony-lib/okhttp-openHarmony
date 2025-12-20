
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import {
  Route,
  Address,
  HttpUrl,
  DnsSystem,
  ConnectionSpec,
  ProxySelector,
  Proxy,
  SocketAddress,
  ProxyType,
  NullProxySelector
} from '@harmony-lib/okhttp'
import { RouteDatabase } from '@harmony-lib/okhttp/src/main/ets/connection/RouteDatabase'
import { SocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketFactory'
import { AuthenticatorNONE } from '@harmony-lib/okhttp'

export default function RouteDatabaseTest() {
  describe('RouteDatabaseTest', () => {
    let routeDatabase: RouteDatabase
    let route1: Route
    let route2: Route
    let route3: Route

    beforeEach(() => {
      routeDatabase = new RouteDatabase()

      // 创建测试用的 Route
      const address1 = new Address(
        'example1.com',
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
      route1 = new Route(address1, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))

      const address2 = new Address(
        'example2.com',
        443,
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
      route2 = new Route(address2, Proxy.NO_PROXY, new SocketAddress('192.168.1.2', 443))

      const address3 = new Address(
        'example3.com',
        8080,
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
      route3 = new Route(address3, Proxy.NO_PROXY, new SocketAddress('192.168.1.3', 8080))
    })

    /**
     * 测试新建的 RouteDatabase 不包含任何失败路由
     */
    it('testNewDatabaseHasNoFailedRoutes', 0, async (done: Function) => {
      expect(routeDatabase.shouldPostpone(route1)).assertFalse()
      expect(routeDatabase.shouldPostpone(route2)).assertFalse()
      done()
    })

    /**
     * 测试 failed 方法记录失败路由
     */
    it('testFailedRecordsRoute', 0, async (done: Function) => {
      routeDatabase.failed(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertTrue()
      expect(routeDatabase.shouldPostpone(route2)).assertFalse()
      done()
    })

    /**
     * 测试多个路由失败记录
     */
    it('testMultipleFailedRoutes', 0, async (done: Function) => {
      routeDatabase.failed(route1)
      routeDatabase.failed(route2)

      expect(routeDatabase.shouldPostpone(route1)).assertTrue()
      expect(routeDatabase.shouldPostpone(route2)).assertTrue()
      expect(routeDatabase.shouldPostpone(route3)).assertFalse()
      done()
    })

    /**
     * 测试 connected 方法移除失败路由
     */
    it('testConnectedRemovesFailedRoute', 0, async (done: Function) => {
      routeDatabase.failed(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertTrue()

      routeDatabase.connected(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertFalse()
      done()
    })

    /**
     * 测试 connected 只移除指定路由
     */
    it('testConnectedOnlyRemovesSpecificRoute', 0, async (done: Function) => {
      routeDatabase.failed(route1)
      routeDatabase.failed(route2)

      routeDatabase.connected(route1)

      expect(routeDatabase.shouldPostpone(route1)).assertFalse()
      expect(routeDatabase.shouldPostpone(route2)).assertTrue()
      done()
    })

    /**
     * 测试重复调用 failed 不会产生问题
     */
    it('testDuplicateFailedCalls', 0, async (done: Function) => {
      routeDatabase.failed(route1)
      routeDatabase.failed(route1)
      routeDatabase.failed(route1)

      expect(routeDatabase.shouldPostpone(route1)).assertTrue()

      routeDatabase.connected(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertFalse()
      done()
    })

    /**
     * 测试对未记录失败的路由调用 connected 不会产生问题
     */
    it('testConnectedOnNonFailedRoute', 0, async (done: Function) => {
      // 不应该抛出异常
      routeDatabase.connected(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertFalse()
      done()
    })

    /**
     * 测试相同地址不同代理的路由是不同的
     */
    it('testDifferentProxiesAreDifferentRoutes', 0, async (done: Function) => {
      const address = new Address(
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
        NullProxySelector
      )

      const routeNoProxy = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      const proxyAddress = new SocketAddress('proxy.example.com', 8080)
      const httpProxy = new Proxy(ProxyType.HTTP, proxyAddress)
      const routeWithProxy = new Route(address, httpProxy, new SocketAddress('192.168.1.1', 80))

      routeDatabase.failed(routeNoProxy)

      expect(routeDatabase.shouldPostpone(routeNoProxy)).assertTrue()
      // 不同代理应该是不同的路由
      expect(routeDatabase.shouldPostpone(routeWithProxy)).assertFalse()
      done()
    })

    /**
     * 测试相同地址不同 socket 地址的路由是不同的
     */
    it('testDifferentSocketAddressesAreDifferentRoutes', 0, async (done: Function) => {
      const address = new Address(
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

      const routeA = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      const routeB = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.2', 80))

      routeDatabase.failed(routeA)

      expect(routeDatabase.shouldPostpone(routeA)).assertTrue()
      expect(routeDatabase.shouldPostpone(routeB)).assertFalse()
      done()
    })

    /**
     * 测试清除所有失败路由后再添加
     */
    it('testFailAfterConnected', 0, async (done: Function) => {
      routeDatabase.failed(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertTrue()

      routeDatabase.connected(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertFalse()

      routeDatabase.failed(route1)
      expect(routeDatabase.shouldPostpone(route1)).assertTrue()
      done()
    })

  })
}
