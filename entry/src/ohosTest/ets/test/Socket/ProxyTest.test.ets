
import { describe, it, expect } from '@ohos/hypium'
import { Proxy, ProxyType } from '@harmony-lib/okhttp/src/main/ets/Socket/Proxy'
import { SocketAddress } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketAddress'
import { socket } from '@kit.NetworkKit'

/**
 * Proxy 单元测试
 * 测试代理配置的各项功能
 */
export default function ProxyTest() {
  describe('ProxyTest', () => {

    // ========== NO_PROXY 测试 ==========

    it('testNoProxyNotNull', 0, async (done: Function) => {
      expect(Proxy.NO_PROXY !== null).assertTrue()
      done()
    })

    it('testNoProxyIsDirect', 0, async (done: Function) => {
      expect(Proxy.NO_PROXY.isDirect()).assertTrue()
      done()
    })

    it('testNoProxyType', 0, async (done: Function) => {
      expect(Proxy.NO_PROXY.proxyType).assertEqual(ProxyType.DIRECT)
      done()
    })

    it('testNoProxyAddressIsNull', 0, async (done: Function) => {
      expect(Proxy.NO_PROXY.address === null).assertTrue()
      done()
    })

    // ========== 构造函数测试 ==========

    it('testConstructorDefault', 0, async (done: Function) => {
      const proxy = new Proxy()
      expect(proxy.isDirect()).assertTrue()
      expect(proxy.proxyType).assertEqual(ProxyType.DIRECT)
      done()
    })

    it('testConstructorWithType', 0, async (done: Function) => {
      const address = new SocketAddress('proxy.example.com', 8080)
      const proxy = new Proxy(ProxyType.HTTP, address)
      expect(proxy.proxyType).assertEqual(ProxyType.HTTP)
      expect(proxy.address!.address).assertEqual('proxy.example.com')
      expect(proxy.address!.port).assertEqual(8080)
      done()
    })

    // testConstructorWithAuth - 已移除（与原版 OkHttp 保持一致）
    // 认证信息通过 ProxyAuthenticator 配置

    // ========== 静态工厂方法测试 ==========

    it('testDirectFactory', 0, async (done: Function) => {
      const proxy = Proxy.direct()
      expect(proxy.isDirect()).assertTrue()
      expect(proxy === Proxy.NO_PROXY).assertTrue()
      done()
    })

    it('testCreateHttpProxy', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.isHttpProxy()).assertTrue()
      expect(proxy.proxyType).assertEqual(ProxyType.HTTP)
      expect(proxy.getHost()).assertEqual('proxy.example.com')
      expect(proxy.getPort()).assertEqual(8080)
      done()
    })

    // testCreateHttpProxyWithAuth - 已移除（与原版 OkHttp 保持一致）
    // HTTP 代理认证通过 OkHttpClient.Builder.proxyAuthenticator() 配置

    it('testCreateSocks5Proxy', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy('socks.example.com', 1080)
      expect(proxy.isSocks5Proxy()).assertTrue()
      expect(proxy.proxyType).assertEqual(ProxyType.SOCKS5)
      expect(proxy.getHost()).assertEqual('socks.example.com')
      expect(proxy.getPort()).assertEqual(1080)
      done()
    })

    // testCreateSocks5ProxyWithAuth - 已移除（与原版 OkHttp 保持一致）
    // SOCKS5 代理认证在底层 socket 连接时通过 toProxyOptions() 传递

    // ========== fromUrl 测试 ==========

    it('testFromUrlHttp', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('http://proxy.example.com:8080')
      expect(proxy.isHttpProxy()).assertTrue()
      expect(proxy.getHost()).assertEqual('proxy.example.com')
      expect(proxy.getPort()).assertEqual(8080)
      done()
    })

    it('testFromUrlHttpWithAuth', 0, async (done: Function) => {
      // URL 中的认证信息会被忽略（与原版 OkHttp 一致）
      const proxy = Proxy.fromUrl('http://user:pass@proxy.example.com:8080')
      expect(proxy.isHttpProxy()).assertTrue()
      expect(proxy.getHost()).assertEqual('proxy.example.com')
      expect(proxy.getPort()).assertEqual(8080)
      // 认证信息不会被解析，需要通过 ProxyAuthenticator 配置
      done()
    })

    it('testFromUrlHttps', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('https://proxy.example.com:8443')
      expect(proxy.isHttpProxy()).assertTrue()
      expect(proxy.getHost()).assertEqual('proxy.example.com')
      expect(proxy.getPort()).assertEqual(8443)
      done()
    })

    it('testFromUrlSocks5', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('socks5://socks.example.com:1080')
      expect(proxy.isSocks5Proxy()).assertTrue()
      expect(proxy.getHost()).assertEqual('socks.example.com')
      expect(proxy.getPort()).assertEqual(1080)
      done()
    })

    it('testFromUrlSocks', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('socks://socks.example.com:1080')
      expect(proxy.isSocks5Proxy()).assertTrue()
      done()
    })

    it('testFromUrlSocks5WithAuth', 0, async (done: Function) => {
      // URL 中的认证信息会被忽略（与原版 OkHttp 一致）
      const proxy = Proxy.fromUrl('socks5://user:pass@socks.example.com:1080')
      expect(proxy.isSocks5Proxy()).assertTrue()
      expect(proxy.getHost()).assertEqual('socks.example.com')
      expect(proxy.getPort()).assertEqual(1080)
      // SOCKS5 认证凭证在连接时通过 toProxyOptions() 传递
      done()
    })

    it('testFromUrlDirect', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('direct')
      expect(proxy.isDirect()).assertTrue()
      expect(proxy === Proxy.NO_PROXY).assertTrue()
      done()
    })

    it('testFromUrlEmpty', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('')
      expect(proxy.isDirect()).assertTrue()
      done()
    })

    it('testFromUrlInvalid', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('invalid-url')
      expect(proxy.isDirect()).assertTrue()
      done()
    })

    it('testFromUrlDefaultHttpPort', 0, async (done: Function) => {
      const proxy = Proxy.fromUrl('http://proxy.example.com')
      expect(proxy.isHttpProxy()).assertTrue()
      expect(proxy.getPort()).assertEqual(8080) // HTTP 代理默认端口
      done()
    })

    // ========== 类型检查方法测试 ==========

    it('testIsDirectTrue', 0, async (done: Function) => {
      const proxy = new Proxy()
      expect(proxy.isDirect()).assertTrue()
      done()
    })

    it('testIsDirectFalse', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.isDirect()).assertFalse()
      done()
    })

    it('testIsHttpProxyTrue', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.isHttpProxy()).assertTrue()
      done()
    })

    it('testIsHttpProxyFalse', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy('socks.example.com', 1080)
      expect(proxy.isHttpProxy()).assertFalse()
      done()
    })

    it('testIsSocks5ProxyTrue', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy('socks.example.com', 1080)
      expect(proxy.isSocks5Proxy()).assertTrue()
      done()
    })

    it('testIsSocks5ProxyFalse', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.isSocks5Proxy()).assertFalse()
      done()
    })

    // ========== requiresAuthentication 测试 ==========
    // 已移除 - Proxy 类不再存储认证信息（与原版 OkHttp 保持一致）
    // 认证通过 ProxyAuthenticator 处理

    // ========== getHost 和 getPort 测试 ==========

    it('testGetHost', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.getHost()).assertEqual('proxy.example.com')
      done()
    })

    it('testGetHostDirect', 0, async (done: Function) => {
      expect(Proxy.NO_PROXY.getHost() === null).assertTrue()
      done()
    })

    it('testGetPort', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.getPort()).assertEqual(8080)
      done()
    })

    it('testGetPortDirect', 0, async (done: Function) => {
      expect(Proxy.NO_PROXY.getPort() === null).assertTrue()
      done()
    })

    // ========== toProxyOptions 测试 ==========

    it('testToProxyOptionsDirect', 0, async (done: Function) => {
      const proxy = Proxy.NO_PROXY
      const options: socket.ProxyOptions | undefined = proxy.toProxyOptions()
      expect(options === undefined).assertTrue()
      done()
    })

    it('testToProxyOptionsHttp', 0, async (done: Function) => {
      // HTTP 代理不使用 socket.ProxyOptions（在应用层实现）
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      const options: socket.ProxyOptions | undefined = proxy.toProxyOptions()
      expect(options === undefined).assertTrue()
      done()
    })

    it('testToProxyOptionsSocks5WithAuth', 0, async (done: Function) => {
      // SOCKS5 代理的认证在连接时传递
      const proxy = Proxy.createSocks5Proxy('socks.example.com', 1080)
      const options: socket.ProxyOptions | undefined = proxy.toProxyOptions('user', 'pass')
      expect(options !== undefined).assertTrue()
      if (options !== undefined) {
        expect(options.username).assertEqual('user')
        expect(options.password).assertEqual('pass')
      }
      done()
    })

    // ========== equals 测试 ==========

    it('testEqualsSame', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.equals(proxy)).assertTrue()
      done()
    })

    it('testEqualsIdentical', 0, async (done: Function) => {
      const proxy1 = Proxy.createHttpProxy('proxy.example.com', 8080)
      const proxy2 = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy1.equals(proxy2)).assertTrue()
      done()
    })

    it('testEqualsDifferentHost', 0, async (done: Function) => {
      const proxy1 = Proxy.createHttpProxy('proxy1.example.com', 8080)
      const proxy2 = Proxy.createHttpProxy('proxy2.example.com', 8080)
      expect(proxy1.equals(proxy2)).assertFalse()
      done()
    })

    it('testEqualsDifferentPort', 0, async (done: Function) => {
      const proxy1 = Proxy.createHttpProxy('proxy.example.com', 8080)
      const proxy2 = Proxy.createHttpProxy('proxy.example.com', 8081)
      expect(proxy1.equals(proxy2)).assertFalse()
      done()
    })

    it('testEqualsDifferentType', 0, async (done: Function) => {
      const proxy1 = Proxy.createHttpProxy('proxy.example.com', 8080)
      const proxy2 = Proxy.createSocks5Proxy('proxy.example.com', 8080)
      expect(proxy1.equals(proxy2)).assertFalse()
      done()
    })

    it('testEqualsDirectProxies', 0, async (done: Function) => {
      const proxy1 = new Proxy()
      const proxy2 = new Proxy()
      expect(proxy1.equals(proxy2)).assertTrue()
      done()
    })

    it('testEqualsNull', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.equals(null)).assertFalse()
      done()
    })

    it('testEqualsNonProxy', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      expect(proxy.equals('not a proxy')).assertFalse()
      done()
    })


    // ========== toString 测试 ==========

    it('testToStringDirect', 0, async (done: Function) => {
      const str = Proxy.NO_PROXY.toString()
      expect(str).assertEqual('Proxy[DIRECT]')
      done()
    })

    it('testToStringHttp', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      const str = proxy.toString()
      expect(str.includes('HTTP')).assertTrue()
      expect(str.includes('proxy.example.com')).assertTrue()
      expect(str.includes('8080')).assertTrue()
      done()
    })

    it('testToStringSocks5', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy('socks.example.com', 1080)
      const str = proxy.toString()
      expect(str.includes('SOCKS5')).assertTrue()
      expect(str.includes('socks.example.com')).assertTrue()
      expect(str.includes('1080')).assertTrue()
      done()
    })

    // testToStringWithAuth - 已移除
    // Proxy 类不再存储认证信息（与原版 OkHttp 保持一致）

    // ========== ProxyType 枚举测试 ==========

    it('testProxyTypeValues', 0, async (done: Function) => {
      expect(ProxyType.NONE).assertEqual(0)
      expect(ProxyType.SOCKS5).assertEqual(1)
      expect(ProxyType.HTTP).assertEqual(2)
      expect(ProxyType.DIRECT).assertEqual(3)
      done()
    })
  })
}

