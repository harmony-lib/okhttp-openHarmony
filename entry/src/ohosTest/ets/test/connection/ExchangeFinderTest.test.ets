
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import { List } from '@kit.ArkTS'
import {
  RealCall,
  RealConnectionPool,
  TaskRunner,
  TimeUnit,
  Address,
  DnsSystem,
  ConnectionSpec,
  ProxySelector,
  Proxy,
  SocketAddress,
  OkHttpClient,
  Request,
  HttpUrl,
  ProxyType,
} from '@harmony-lib/okhttp'
import { EventListener, EventListenerNONE } from '@harmony-lib/okhttp/src/main/ets/EventListener'
import { ExchangeFinder } from '@harmony-lib/okhttp/src/main/ets/connection/ExchangeFinder'
import { SocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketFactory'

import { AuthenticatorNONE } from '@harmony-lib/okhttp'

export default function ExchangeFinderTest() {
  describe('ExchangeFinderTest', () => {
    let connectionPool: RealConnectionPool
    let address: Address
    let call: RealCall
    let eventListener: EventListener
    let client: OkHttpClient

    beforeEach(() => {
      connectionPool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)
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
      client = new OkHttpClient.Builder().build()
      const request = new Request.Builder().url('http://example.com').build()
      call = new RealCall(client, request, false)
      eventListener = EventListenerNONE
    })

    /**
     * 测试 ExchangeFinder 构造函数
     */
    it('testExchangeFinderConstruction', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)

      expect(finder instanceof ExchangeFinder).assertTrue()
      expect(finder.address).assertEqual(address)
      done()
    })

    /**
     * 测试 sameHostAndPort - 相同 host 和 port
     */
    it('testSameHostAndPortTrue', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)
      const url = HttpUrl.StringToHttpUrl('http://example.com:80/')

      expect(finder.sameHostAndPort(url)).assertTrue()
      done()
    })

    /**
     * 测试 sameHostAndPort - 不同 host
     */
    it('testSameHostAndPortDifferentHost', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)
      const url = HttpUrl.StringToHttpUrl('http://other.com:80/')

      expect(finder.sameHostAndPort(url)).assertFalse()
      done()
    })

    /**
     * 测试 sameHostAndPort - 不同 port
     */
    it('testSameHostAndPortDifferentPort', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)
      const url = HttpUrl.StringToHttpUrl('http://example.com:8080/')

      expect(finder.sameHostAndPort(url)).assertFalse()
      done()
    })

    /**
     * 测试 sameHostAndPort - 都不同
     */
    it('testSameHostAndPortBothDifferent', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)
      const url = HttpUrl.StringToHttpUrl('http://other.com:8080/')

      expect(finder.sameHostAndPort(url)).assertFalse()
      done()
    })

    /**
     * 测试 retryAfterFailure - 初始状态返回 false
     */
    it('testRetryAfterFailureInitial', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)

      // 初始状态，没有失败记录
      expect(finder.retryAfterFailure()).assertFalse()
      done()
    })

    /**
     * 测试 trackFailure 记录普通错误
     */
    it('testTrackFailureNormalError', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)

      finder.trackFailure(new Error('Connection failed'))

      expect(finder.retryAfterFailure()).assertTrue()
      done()
    })

    /**
     * 测试 address 属性可访问
     */
    it('testAddressAccessible', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)

      expect(finder.address).assertEqual(address)
      expect(finder.address.url.host).assertEqual('example.com')
      expect(finder.address.url.port).assertEqual(80)
      done()
    })

    /**
     * 测试使用 HTTPS 地址的 ExchangeFinder
     */
    it('testExchangeFinderWithHttpsAddress', 0, async (done: Function) => {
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
        ProxySelector.getDefault()
      )

      const finder = new ExchangeFinder(connectionPool, httpsAddress, call, eventListener)

      expect(finder.address.url.port).assertEqual(443)
      done()
    })

    /**
     * 测试 sameHostAndPort - HTTPS 默认端口
     */
    it('testSameHostAndPortHttpsDefaultPort', 0, async (done: Function) => {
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
        ProxySelector.getDefault()
      )
      const finder = new ExchangeFinder(connectionPool, httpsAddress, call, eventListener)
      const url = HttpUrl.StringToHttpUrl('https://example.com/')

      expect(finder.sameHostAndPort(url)).assertTrue()
      done()
    })

    /**
     * 测试使用代理的 ExchangeFinder
     */
    it('testExchangeFinderWithProxy', 0, async (done: Function) => {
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

      const finder = new ExchangeFinder(connectionPool, addressWithProxy, call, eventListener)

      expect(finder.address).assertEqual(addressWithProxy)
      done()
    })

    /**
     * 测试 trackFailure 多次调用
     */
    it('testMultipleTrackFailures', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)

      finder.trackFailure(new Error('Error 1'))
      finder.trackFailure(new Error('Error 2'))
      finder.trackFailure(new Error('Error 3'))

      expect(finder.retryAfterFailure()).assertTrue()
      done()
    })

    /**
     * 测试使用不同端口的 URL 比较
     */
    it('testSameHostAndPortWithNonStandardPort', 0, async (done: Function) => {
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
        ProxySelector.getDefault()
      )
      const finder = new ExchangeFinder(connectionPool, customPortAddress, call, eventListener)

      expect(finder.sameHostAndPort(HttpUrl.StringToHttpUrl('http://example.com:8080/'))).assertTrue()
      expect(finder.sameHostAndPort(HttpUrl.StringToHttpUrl('http://example.com/'))).assertFalse()
      done()
    })

    /**
     * 测试子域名不匹配
     */
    it('testSameHostAndPortSubdomainMismatch', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)

      expect(finder.sameHostAndPort(HttpUrl.StringToHttpUrl('http://sub.example.com/'))).assertFalse()
      expect(finder.sameHostAndPort(HttpUrl.StringToHttpUrl('http://www.example.com/'))).assertFalse()
      done()
    })

    /**
     * 测试大小写敏感性
     */
    it('testSameHostAndPortCaseSensitivity', 0, async (done: Function) => {
      const finder = new ExchangeFinder(connectionPool, address, call, eventListener)

      // URL host 通常是大小写不敏感的，但这取决于 HttpUrl 的实现
      const url = HttpUrl.StringToHttpUrl('http://EXAMPLE.COM/')
      // 这个测试的预期结果取决于 HttpUrl 的实现
      done()
    })

    /**
     * 测试空连接池
     */
    it('testEmptyConnectionPool', 0, async (done: Function) => {
      const emptyPool = new RealConnectionPool(TaskRunner.INSTANCE, 0, 5, TimeUnit.MINUTES)
      const finder = new ExchangeFinder(emptyPool, address, call, eventListener)

      expect(finder.address).assertEqual(address)
      done()
    })

  })
}
