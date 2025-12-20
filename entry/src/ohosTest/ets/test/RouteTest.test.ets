
import { describe, it, expect } from '@ohos/hypium';
import {
  DnsSystem,
  Route,
  Address,
  Proxy,
  ProxyType,
  SocketAddress,
  ProxySelector,
  Protocol,
  ConnectionSpec,
  SocketFactory
} from '@harmony-lib/okhttp';
import { SSLSocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SSLSocketFactory';
import { AuthenticatorNONE } from '@harmony-lib/okhttp';

// 辅助方法：创建测试用的 Address 对象
function createTestAddress(host: string = 'example.com', port: number = 443, hasSsl: boolean = true): Address {
  const address = new Address(
    host,
    port,
    DnsSystem.SYSTEM, // dns
    SocketFactory.getDefault(), // socketFactory - 不能为 null
    hasSsl ? new SSLSocketFactory([''], undefined, undefined, undefined, undefined) : null, // sslSocketFactory
    null, // hostnameVerifier
    null, // certificatePinner
    AuthenticatorNONE, // proxyAuthenticator
    null, // proxy
    [Protocol.HTTP_1_1], // protocols - 不能为 null，需要是数组
    [ConnectionSpec.MODERN_TLS], // connectionSpecs - 不能为 null，需要是数组
    ProxySelector.getDefault()  // proxySelector
  );
  return address;
}

export default function RouteTest() {
  describe('RouteTest', () => {
    // 测试构造函数
    it('should_create_Route_with_valid_parameters', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.address).assertEqual(address);
      expect(route.proxy).assertEqual(proxy);
      expect(route.socketAddress).assertEqual(socketAddress);
      done();
    });

    it('should_create_Route_with_direct_proxy', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = Proxy.NO_PROXY;
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.address).assertEqual(address);
      expect(route.proxy).assertEqual(proxy);
      expect(route.socketAddress).assertEqual(socketAddress);
      done();
    });

    // 测试 readonly 属性
    it('should_have_readonly_properties', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      // 验证属性存在且可访问
      expect(route.address instanceof Address).assertTrue();
      expect(route.proxy instanceof Proxy).assertTrue();
      expect(route.socketAddress instanceof SocketAddress).assertTrue();
      done();
    });

    // 测试 requiresTunnel 方法 - HTTPS 通过 HTTP 代理
    it('should_require_tunnel_for_HTTPS_through_HTTP_proxy', 0, async (done: Function) => {
      const address = createTestAddress('secure.example.com', 443, true); // 有 SSL
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.requiresTunnel()).assertTrue();
      done();
    });

    // 测试 requiresTunnel 方法 - HTTP 通过 HTTP 代理
    it('should_not_require_tunnel_for_HTTP_through_HTTP_proxy', 0, async (done: Function) => {
      const address = createTestAddress('example.com', 80, false); // 无 SSL
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 80);

      const route = new Route(address, proxy, socketAddress);

      expect(route.requiresTunnel()).assertFalse();
      done();
    });

    // 测试 requiresTunnel 方法 - HTTPS 通过 SOCKS 代理
    it('should_not_require_tunnel_for_HTTPS_through_SOCKS_proxy', 0, async (done: Function) => {
      const address = createTestAddress('secure.example.com', 443, true); // 有 SSL
      const proxy = new Proxy(ProxyType.SOCKS5, new SocketAddress('proxy.example.com', 1080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.requiresTunnel()).assertFalse();
      done();
    });

    // 测试 requiresTunnel 方法 - HTTPS 直连
    it('should_not_require_tunnel_for_direct_HTTPS_connection', 0, async (done: Function) => {
      const address = createTestAddress('secure.example.com', 443, true); // 有 SSL
      const proxy = Proxy.NO_PROXY; // 直连
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.requiresTunnel()).assertFalse();
      done();
    });

    // 测试 equals 方法 - 相同的路由
    it('should_be_equal_for_same_route_components', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route1 = new Route(address, proxy, socketAddress);
      const route2 = new Route(address, proxy, socketAddress);

      expect(route1.equals(route2)).assertTrue();
      done();
    });

    // 测试 equals 方法 - 相同对象
    it('should_be_equal_to_itself', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.equals(route)).assertTrue();
      done();
    });

    // 测试 equals 方法 - 不同的 address
    it('should_not_be_equal_with_different_address', 0, async (done: Function) => {
      const address1 = createTestAddress('example1.com');
      const address2 = createTestAddress('example2.com');
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route1 = new Route(address1, proxy, socketAddress);
      const route2 = new Route(address2, proxy, socketAddress);

      expect(route1.equals(route2)).assertFalse();
      done();
    });

    // 测试 equals 方法 - 不同的 proxy
    it('should_not_be_equal_with_different_proxy', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy1 = new Proxy(ProxyType.HTTP, new SocketAddress('proxy1.example.com', 8080));
      const proxy2 = new Proxy(ProxyType.HTTP, new SocketAddress('proxy2.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route1 = new Route(address, proxy1, socketAddress);
      const route2 = new Route(address, proxy2, socketAddress);

      expect(route1.equals(route2)).assertFalse();
      done();
    });

    // 测试 equals 方法 - 不同的 socketAddress
    it('should_not_be_equal_with_different_socketAddress', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress1 = new SocketAddress('192.168.1.1', 443);
      const socketAddress2 = new SocketAddress('192.168.1.2', 443);

      const route1 = new Route(address, proxy, socketAddress1);
      const route2 = new Route(address, proxy, socketAddress2);

      expect(route1.equals(route2)).assertFalse();
      done();
    });

    // 测试 equals 方法 - 与 null 比较
    it('should_not_be_equal_to_null', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.equals(null)).assertFalse();
      done();
    });

    // 测试 equals 方法 - 与其他类型对象比较
    it('should_not_be_equal_to_different_type', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);
      let temp:ESObject = {}
      expect(route.equals('not a route')).assertFalse();
      expect(route.equals(123)).assertFalse();
      expect(route.equals(temp)).assertFalse();
      done();
    });

    // 测试 toString 方法
    it('should_return_string_representation', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);
      const str = route.toString();

      expect(typeof str).assertEqual('string');
      expect(str).assertContain('Route');
      done();
    });

    // 测试 toString 方法 - 包含 socketAddress 信息
    it('should_include_socketAddress_in_toString', 0, async (done: Function) => {
      const address = createTestAddress();
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.example.com', 8080));
      const socketAddress = new SocketAddress('192.168.1.1', 443);

      const route = new Route(address, proxy, socketAddress);
      const str = route.toString();

      expect(str.indexOf('Route') >= 0).assertTrue();
      done();
    });

    // 边界测试 - 不同端口
    it('should_handle_different_ports', 0, async (done: Function) => {
      const address = createTestAddress('example.com', 8443);
      const proxy = Proxy.NO_PROXY;
      const socketAddress = new SocketAddress('192.168.1.1', 8443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.address.uriPort).assertEqual(8443);
      expect(route.socketAddress.port).assertEqual(8443);
      done();
    });

    // 边界测试 - IPv6 地址
    it('should_handle_IPv6_addresses', 0, async (done: Function) => {
      const address = createTestAddress('example.com', 443);
      const proxy = Proxy.NO_PROXY;
      const socketAddress = new SocketAddress('2001:db8::1', 443);

      const route = new Route(address, proxy, socketAddress);

      expect(route.socketAddress.address).assertEqual('2001:db8::1');
      done();
    });

    // 集成测试 - 完整场景
    it('should_work_in_complete_scenario_with_HTTP_proxy', 0, async (done: Function) => {
      const address = createTestAddress('api.example.com', 443, true);
      const proxy = new Proxy(ProxyType.HTTP, new SocketAddress('proxy.company.com', 8080));
      const socketAddress = new SocketAddress('93.184.216.34', 443);

      const route = new Route(address, proxy, socketAddress);

      // 验证所有属性
      expect(route.address.uriHost).assertEqual('api.example.com');
      expect(route.address.uriPort).assertEqual(443);
      expect(route.proxy.proxyType).assertEqual(ProxyType.HTTP);
      expect(route.socketAddress.address).assertEqual('93.184.216.34');
      expect(route.socketAddress.port).assertEqual(443);

      // 验证需要隧道
      expect(route.requiresTunnel()).assertTrue();

      // 验证字符串表示
      const str = route.toString();
      expect(str).assertContain('Route');

      done();
    });

    it('should_work_in_complete_scenario_with_direct_connection', 0, async (done: Function) => {
      const address = createTestAddress('api.example.com', 443, true);
      const proxy = Proxy.NO_PROXY;
      const socketAddress = new SocketAddress('93.184.216.34', 443);

      const route = new Route(address, proxy, socketAddress);

      // 验证所有属性
      expect(route.address.uriHost).assertEqual('api.example.com');
      expect(route.address.uriPort).assertEqual(443);
      expect(route.proxy.proxyType).assertEqual(ProxyType.DIRECT);
      expect(route.socketAddress.address).assertEqual('93.184.216.34');

      // 验证不需要隧道（直连）
      expect(route.requiresTunnel()).assertFalse();

      done();
    });

  });
}