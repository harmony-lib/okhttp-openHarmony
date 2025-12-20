
import { describe, it, expect } from '@ohos/hypium'
import {
  Address,
  DnsSystem,
  Protocol,
  ConnectionSpec,
  NullProxySelector,
  Proxy,
  ProxyType,
  SocketAddress,
  SocketFactory,
  SSLSocketFactory
} from '@harmony-lib/okhttp'
import { AuthenticatorNONE } from '@harmony-lib/okhttp'

// 测试辅助类 - 用于创建测试 Address
export class AddressTestHelper {
  static dns = DnsSystem.SYSTEM
  static socketFactory = SocketFactory.getDefault()
  static proxyAuthenticator = AuthenticatorNONE
  static protocols: Protocol[] = [Protocol.HTTP_1_1]
  static connectionSpecs: ConnectionSpec[] = [ConnectionSpec.MODERN_TLS]
  static proxySelector = NullProxySelector
  // 用于 HTTPS 测试的 SSLSocketFactory
  static sslSocketFactory = new SSLSocketFactory()

  static createHttpAddress(host: string, port: number): Address {
    return new Address(
      host,
      port,
      AddressTestHelper.dns,
      AddressTestHelper.socketFactory,
      null,
      null,
      null,
      AddressTestHelper.proxyAuthenticator,
      null,
      AddressTestHelper.protocols,
      AddressTestHelper.connectionSpecs,
      AddressTestHelper.proxySelector
    )
  }

  static createHttpsAddress(host: string, port: number): Address {
    return new Address(
      host,
      port,
      AddressTestHelper.dns,
      AddressTestHelper.socketFactory,
      AddressTestHelper.sslSocketFactory,
      null,
      null,
      AddressTestHelper.proxyAuthenticator,
      null,
      AddressTestHelper.protocols,
      AddressTestHelper.connectionSpecs,
      AddressTestHelper.proxySelector
    )
  }
}

export default function AddressTest() {
  describe('AddressTest', () => {

    // ========== 构造函数测试 ==========

    it('testAddressConstruction', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.uriHost).assertEqual('example.com')
      expect(address.uriPort).assertEqual(80)
      expect(address.dns).assertEqual(AddressTestHelper.dns)
      expect(address.proxyAuthenticator).assertEqual(AddressTestHelper.proxyAuthenticator)
      expect(address.proxySelector).assertEqual(AddressTestHelper.proxySelector)
      done()
    })

    it('testAddressWithCustomPort', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 8080)

      expect(address.uriHost).assertEqual('example.com')
      expect(address.uriPort).assertEqual(8080)
      expect(address.url.port).assertEqual(8080)
      done()
    })

    // ========== URL 生成测试 ==========

    it('testHttpUrlScheme', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.url.scheme).assertEqual('http')
      expect(address.url.host).assertEqual('example.com')
      expect(address.url.port).assertEqual(80)
      done()
    })

    it('testHttpsUrlScheme', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpsAddress('example.com', 443)

      expect(address.url.scheme).assertEqual('https')
      expect(address.url.host).assertEqual('example.com')
      expect(address.url.port).assertEqual(443)
      done()
    })

    it('testUrlIsCachedNotRecreated', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      const url1 = address.url
      const url2 = address.url

      expect(url1 === url2).assertTrue()
      done()
    })

    // ========== sslSocketFactory 测试 ==========

    it('testSslSocketFactoryNullForHttp', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)
      expect(address.sslSocketFactory === null).assertTrue()
      done()
    })

    it('testSslSocketFactoryNotNullForHttps', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpsAddress('example.com', 443)
      expect(address.sslSocketFactory !== null).assertTrue()
      done()
    })

    // ========== protocols 测试 ==========

    it('testProtocolsProperty', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.protocols.length).assertEqual(1)
      expect(address.protocols[0]).assertEqual(Protocol.HTTP_1_1)
      done()
    })

    it('testProtocolsImmutability', 0, async (done: Function) => {
      const originalProtocols: Protocol[] = [Protocol.HTTP_1_1, Protocol.HTTP_2]
      const address = new Address(
        'example.com',
        80,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null,
        null,
        null,
        AddressTestHelper.proxyAuthenticator,
        null,
        originalProtocols,
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      )

      originalProtocols.push(Protocol.QUIC)

      expect(address.protocols.length).assertEqual(2)
      done()
    })

    // ========== connectionSpecs 测试 ==========

    it('testConnectionSpecsProperty', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.connectionSpecs.length).assertEqual(1)
      expect(address.connectionSpecs[0]).assertEqual(ConnectionSpec.MODERN_TLS)
      done()
    })

    // ========== proxy 测试 ==========

    it('testProxyNull', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)
      expect(address.proxy === null).assertTrue()
      done()
    })

    it('testProxyWithValue', 0, async (done: Function) => {
      const proxyAddress = new SocketAddress('proxy.example.com', 8080)
      const proxy = new Proxy(ProxyType.HTTP, proxyAddress)

      const address = new Address(
        'example.com',
        80,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null,
        null,
        null,
        AddressTestHelper.proxyAuthenticator,
        proxy,
        AddressTestHelper.protocols,
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      )

      expect(address.proxy !== null).assertTrue()
      expect(address.proxy).assertEqual(proxy)
      done()
    })

    // ========== equals 测试 ==========

    it('testEqualsSameAddress', 0, async (done: Function) => {
      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address1.equals(address2)).assertTrue()
      done()
    })

    it('testEqualsDifferentHost', 0, async (done: Function) => {
      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = AddressTestHelper.createHttpAddress('other.com', 80)

      expect(address1.equals(address2)).assertFalse()
      done()
    })

    it('testEqualsDifferentPort', 0, async (done: Function) => {
      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = AddressTestHelper.createHttpAddress('example.com', 8080)

      expect(address1.equals(address2)).assertFalse()
      done()
    })

    it('testEqualsHttpVsHttps', 0, async (done: Function) => {
      const httpAddress = AddressTestHelper.createHttpAddress('example.com', 443)
      const httpsAddress = AddressTestHelper.createHttpsAddress('example.com', 443)

      expect(httpAddress.equals(httpsAddress)).assertFalse()
      done()
    })

    it('testEqualsWithNull', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.equals(null)).assertFalse()
      done()
    })

    it('testEqualsWithString', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.equals('not an address')).assertFalse()
      done()
    })

    it('testEqualsWithNumber', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.equals(123)).assertFalse()
      done()
    })

    // ========== equalsNonHost 测试 ==========

    it('testEqualsNonHostSameConfig', 0, async (done: Function) => {
      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = AddressTestHelper.createHttpAddress('other.com', 80)

      expect(address1.equalsNonHost(address2)).assertTrue()
      done()
    })

    it('testEqualsNonHostDifferentPort', 0, async (done: Function) => {
      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = AddressTestHelper.createHttpAddress('example.com', 8080)

      expect(address1.equalsNonHost(address2)).assertFalse()
      done()
    })

    it('testEqualsNonHostDifferentProtocols', 0, async (done: Function) => {
      const protocols1: Protocol[] = [Protocol.HTTP_1_1]
      const protocols2: Protocol[] = [Protocol.HTTP_1_1, Protocol.HTTP_2]

      const address1 = new Address(
        'example.com', 80,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null, null, null,
        AddressTestHelper.proxyAuthenticator,
        null,
        protocols1,
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      )

      const address2 = new Address(
        'example.com', 80,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null, null, null,
        AddressTestHelper.proxyAuthenticator,
        null,
        protocols2,
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      )

      expect(address1.equalsNonHost(address2)).assertFalse()
      done()
    })

    it('testEqualsNonHostDifferentProxy', 0, async (done: Function) => {
      const proxyAddress = new SocketAddress('proxy.example.com', 8080)
      const proxy = new Proxy(ProxyType.HTTP, proxyAddress)

      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = new Address(
        'example.com', 80,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null, null, null,
        AddressTestHelper.proxyAuthenticator,
        proxy,
        AddressTestHelper.protocols,
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      )

      expect(address1.equalsNonHost(address2)).assertFalse()
      done()
    })

    // ========== toString 测试 ==========

    it('testToStringWithoutProxy', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      const str = address.toString()
      expect(str).assertContain('Address{')
      expect(str).assertContain('example.com:80')
      expect(str).assertContain('proxySelector=')
      done()
    })

    it('testToStringWithProxy', 0, async (done: Function) => {
      const proxyAddress = new SocketAddress('proxy.example.com', 8080)
      const proxy = new Proxy(ProxyType.HTTP, proxyAddress)

      const address = new Address(
        'example.com', 80,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null, null, null,
        AddressTestHelper.proxyAuthenticator,
        proxy,
        AddressTestHelper.protocols,
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      )

      const str = address.toString()
      expect(str).assertContain('Address{')
      expect(str).assertContain('example.com:80')
      expect(str).assertContain('proxy=')
      done()
    })

    // ========== getter 测试 ==========

    it('testAllGetters', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.dns).assertEqual(AddressTestHelper.dns)
      expect(address.proxyAuthenticator).assertEqual(AddressTestHelper.proxyAuthenticator)
      expect(address.proxySelector).assertEqual(AddressTestHelper.proxySelector)
      expect(address.proxy === null).assertTrue()
      expect(address.sslSocketFactory === null).assertTrue()
      expect(address.hostnameVerifier === null).assertTrue()
      expect(address.certificatePinner === null).assertTrue()
      done()
    })

    // ========== 边界情况测试 ==========

    it('testAddressWithStandardHttpPort', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)
      expect(address.url.port).assertEqual(80)
      done()
    })

    it('testAddressWithStandardHttpsPort', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpsAddress('example.com', 443)
      expect(address.url.port).assertEqual(443)
      done()
    })

    it('testAddressWithNonStandardPort', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 12345)
      expect(address.url.port).assertEqual(12345)
      done()
    })

    it('testAddressWithIPv4Host', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('192.168.1.1', 80)
      expect(address.uriHost).assertEqual('192.168.1.1')
      expect(address.url.host).assertEqual('192.168.1.1')
      done()
    })

    it('testAddressWithLocalhost', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('localhost', 8080)
      expect(address.uriHost).assertEqual('localhost')
      expect(address.url.host).assertEqual('localhost')
      done()
    })

    // ========== 多 protocols 测试 ==========

    it('testAddressWithMultipleProtocols', 0, async (done: Function) => {
      const multiProtocols: Protocol[] = [Protocol.HTTP_1_1, Protocol.HTTP_2]

      const address = new Address(
        'example.com', 443,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null, null, null,
        AddressTestHelper.proxyAuthenticator,
        null,
        multiProtocols,
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      )

      expect(address.protocols.length).assertEqual(2)
      expect(address.protocols[0]).assertEqual(Protocol.HTTP_1_1)
      expect(address.protocols[1]).assertEqual(Protocol.HTTP_2)
      done()
    })

    // ========== equals 数学特性测试 ==========

    it('testEqualsReflexive', 0, async (done: Function) => {
      const address = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address.equals(address)).assertTrue()
      done()
    })

    it('testEqualsSymmetric', 0, async (done: Function) => {
      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address1.equals(address2)).assertTrue()
      expect(address2.equals(address1)).assertTrue()
      done()
    })

    it('testEqualsTransitive', 0, async (done: Function) => {
      const address1 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address2 = AddressTestHelper.createHttpAddress('example.com', 80)
      const address3 = AddressTestHelper.createHttpAddress('example.com', 80)

      expect(address1.equals(address2)).assertTrue()
      expect(address2.equals(address3)).assertTrue()
      expect(address1.equals(address3)).assertTrue()
      done()
    })
  })
}
