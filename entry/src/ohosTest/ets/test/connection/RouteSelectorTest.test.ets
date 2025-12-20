
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import { List } from '@kit.ArkTS'
import {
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
  ProxyType,
  NullProxySelector
} from '@harmony-lib/okhttp'
import { RouteDatabase } from '@harmony-lib/okhttp/src/main/ets/connection/RouteDatabase'
import { RouteSelector, Selection } from '@harmony-lib/okhttp/src/main/ets/connection/RouteSelector'
import { EventListener, EventListenerNONE } from '@harmony-lib/okhttp/src/main/ets/EventListener'
import { SocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketFactory'
import { AuthenticatorNONE } from '@harmony-lib/okhttp'

export default function RouteSelectorTest() {
  describe('RouteSelectorTest', () => {
    let address: Address
    let routeDatabase: RouteDatabase
    let call: RealCall
    let eventListener: EventListener

    beforeEach(() => {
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
        NullProxySelector
      )
      routeDatabase = new RouteDatabase()
      const client = new OkHttpClient.Builder().build()
      const request = new Request.Builder().url('http://example.com').build()
      call = new RealCall(client, request, false)
      eventListener = EventListenerNONE
    })

    /**
     * 测试 RouteSelector 构造函数
     */
    it('testRouteSelectorConstruction', 0, async (done: Function) => {
      const selector = new RouteSelector(address, routeDatabase, call, eventListener)

      expect(selector instanceof RouteSelector).assertTrue()
      done()
    })

    /**
     * 测试新建的 RouteSelector hasNext 返回 true
     */
    it('testNewSelectorHasNext', 0, async (done: Function) => {
      const selector = new RouteSelector(address, routeDatabase, call, eventListener)

      expect(selector.hasNext()).assertTrue()
      done()
    })

    /**
     * 测试 Selection 构造函数
     */
    it('testSelectionConstruction', 0, async (done: Function) => {
      const routes = new List<Route>()
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      routes.add(route)

      const selection = new Selection(routes)

      expect(selection.routes).assertEqual(routes)
      expect(selection.hasNext()).assertTrue()
      done()
    })

    /**
     * 测试空 Selection hasNext 返回 false
     */
    it('testEmptySelectionHasNextFalse', 0, async (done: Function) => {
      const routes = new List<Route>()
      const selection = new Selection(routes)

      expect(selection.hasNext()).assertFalse()
      done()
    })

    /**
     * 测试 Selection next 返回路由
     */
    it('testSelectionNextReturnsRoute', 0, async (done: Function) => {
      const routes = new List<Route>()
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      routes.add(route)

      const selection = new Selection(routes)
      const nextRoute = selection.next()

      expect(nextRoute).assertEqual(route)
      done()
    })

    /**
     * 测试 Selection 遍历多个路由
     */
    it('testSelectionIteratesMultipleRoutes', 0, async (done: Function) => {
      const routes = new List<Route>()
      const route1 = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      const route2 = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.2', 80))
      const route3 = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.3', 80))
      routes.add(route1)
      routes.add(route2)
      routes.add(route3)

      const selection = new Selection(routes)

      expect(selection.hasNext()).assertTrue()
      expect(selection.next()).assertEqual(route1)

      expect(selection.hasNext()).assertTrue()
      expect(selection.next()).assertEqual(route2)

      expect(selection.hasNext()).assertTrue()
      expect(selection.next()).assertEqual(route3)

      expect(selection.hasNext()).assertFalse()
      done()
    })

    /**
     * 测试空 Selection 调用 next 抛出异常
     */
    it('testEmptySelectionNextThrows', 0, async (done: Function) => {
      const routes = new List<Route>()
      const selection = new Selection(routes)

      try {
        selection.next()
        expect(false).assertTrue() // 不应该到达这里
      } catch (e) {
        expect(e.message).assertContain('No Such Element')
      }
      done()
    })

    /**
     * 测试 Selection 耗尽后调用 next 抛出异常
     */
    it('testExhaustedSelectionNextThrows', 0, async (done: Function) => {
      const routes = new List<Route>()
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      routes.add(route)

      const selection = new Selection(routes)
      selection.next() // 消耗唯一的路由

      try {
        selection.next()
        expect(false).assertTrue() // 不应该到达这里
      } catch (e) {
        expect(e.message).assertContain('No Such Element')
      }
      done()
    })

    /**
     * 测试 Selection nextRouteIndex 初始为 0
     */
    it('testSelectionInitialIndex', 0, async (done: Function) => {
      const routes = new List<Route>()
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      routes.add(route)

      const selection = new Selection(routes)

      expect(selection.nextRouteIndex).assertEqual(0)
      done()
    })

    /**
     * 测试 Selection 调用 next 后 nextRouteIndex 增加
     */
    it('testSelectionIndexIncrementsAfterNext', 0, async (done: Function) => {
      const routes = new List<Route>()
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      routes.add(route)

      const selection = new Selection(routes)
      selection.next()

      expect(selection.nextRouteIndex).assertEqual(1)
      done()
    })

    /**
     * 测试使用指定代理的 RouteSelector
     */
    it('testRouteSelectorWithProxy', 0, async (done: Function) => {
      const proxyAddress = new SocketAddress('proxy.example.com', 8080)
      const proxy = new Proxy(ProxyType.NONE, proxyAddress)
      const addressWithProxy = new Address(
        'example.com',
        80,
        DnsSystem.SYSTEM,
        SocketFactory.getDefault(),
        null,
        null,
        null,
        AuthenticatorNONE,
        proxy,
        [],
        [ConnectionSpec.CLEARTEXT],
        ProxySelector.getDefault()
      )

      const selector = new RouteSelector(addressWithProxy, routeDatabase, call, eventListener)

      expect(selector.hasNext()).assertTrue()
      done()
    })

    /**
     * 测试使用 HTTPS 地址的 RouteSelector
     */
    it('testRouteSelectorWithHttps', 0, async (done: Function) => {
      const httpsAddress = new Address(
        'example.com',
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
        NullProxySelector
      )

      const selector = new RouteSelector(httpsAddress, routeDatabase, call, eventListener)

      expect(selector.hasNext()).assertTrue()
      done()
    })

    /**
     * 测试使用自定义端口的 RouteSelector
     */
    it('testRouteSelectorWithCustomPort', 0, async (done: Function) => {
      const customPortAddress = new Address(
        'example.com',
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
        NullProxySelector
      )

      const selector = new RouteSelector(customPortAddress, routeDatabase, call, eventListener)

      expect(selector.hasNext()).assertTrue()
      done()
    })

    /**
     * 测试失败的路由会被延迟
     */
    it('testFailedRoutesArePostponed', 0, async (done: Function) => {
      // 预先标记一个路由为失败
      const failedRoute = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      routeDatabase.failed(failedRoute)

      expect(routeDatabase.shouldPostpone(failedRoute)).assertTrue()
      done()
    })

    /**
     * 测试成功连接后路由不再被延迟
     */
    it('testConnectedRouteNotPostponed', 0, async (done: Function) => {
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))

      // 先标记为失败
      routeDatabase.failed(route)
      expect(routeDatabase.shouldPostpone(route)).assertTrue()

      // 然后标记为成功
      routeDatabase.connected(route)
      expect(routeDatabase.shouldPostpone(route)).assertFalse()
      done()
    })

  })
}
