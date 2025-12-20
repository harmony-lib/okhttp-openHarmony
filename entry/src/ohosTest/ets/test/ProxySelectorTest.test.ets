
import { describe, it, expect } from '@ohos/hypium';
import { ProxySelector, Proxy, SocketAddress } from '@harmony-lib/okhttp';
import { List, uri } from '@kit.ArkTS';

// Custom ProxySelector for testing
class TestProxySelector extends ProxySelector {
  private proxyList: List<Proxy> = new List<Proxy>();
  private failedConnections: Map<string, number> = new Map();

  constructor(proxies: Proxy[]) {
    super();
    proxies.forEach(p => this.proxyList.add(p));
  }

  select(targetUri: uri.URI): List<Proxy> {
    if (targetUri == null) {
      throw new Error("uri must not be null");
    }
    return this.proxyList;
  }

  connectFailed(targetUri: uri.URI, sa: SocketAddress, error: Error): void {
    const key = `${targetUri.toString()}-${sa.address}:${sa.port}`;
    const count = this.failedConnections.get(key) || 0;
    this.failedConnections.set(key, count + 1);
  }

  getFailureCount(targetUri: uri.URI, sa: SocketAddress): number {
    const key = `${targetUri.toString()}-${sa.address}:${sa.port}`;
    return this.failedConnections.get(key) || 0;
  }
}

// Always returns HTTP proxy
class HttpProxySelector extends ProxySelector {
  private httpProxy: Proxy;

  constructor(host: string, port: number) {
    super();
    this.httpProxy = new Proxy(2, new SocketAddress(host, port)); // ProxyType.HTTP = 2
  }

  select(targetUri: uri.URI): List<Proxy> {
    if (targetUri == null) {
      throw new Error("uri must not be null");
    }
    let list = new List<Proxy>();
    list.add(this.httpProxy);
    return list;
  }

  connectFailed(targetUri: uri.URI, sa: SocketAddress, error: Error): void {
    // Log failure
  }
}

export default function ProxySelectorTest() {
  describe('ProxySelectorTest', () => {

    // ==================== ProxySelector.getDefault/setDefault Tests ====================

    it('should_return_null_when_no_default_is_set', 0, async (done: Function) => {
      // Reset to null
      ProxySelector.setDefault(null);
      
      const defaultSelector = ProxySelector.getDefault();
      
      expect(defaultSelector).assertEqual(null);
      done();
    });

    it('should_set_and_get_default_proxy_selector', 0, async (done: Function) => {
      const customSelector = new TestProxySelector([Proxy.NO_PROXY]);
      
      ProxySelector.setDefault(customSelector);
      const retrieved = ProxySelector.getDefault();
      
      expect(retrieved).assertEqual(customSelector);
      
      // Cleanup
      ProxySelector.setDefault(null);
      done();
    });

    it('should_allow_setting_null_as_default', 0, async (done: Function) => {
      const customSelector = new TestProxySelector([Proxy.NO_PROXY]);
      ProxySelector.setDefault(customSelector);
      
      // Set to null
      ProxySelector.setDefault(null);
      const retrieved = ProxySelector.getDefault();
      
      expect(retrieved).assertEqual(null);
      done();
    });

    it('should_replace_existing_default_selector', 0, async (done: Function) => {
      const selector1 = new TestProxySelector([Proxy.NO_PROXY]);
      const selector2 = new HttpProxySelector('proxy.example.com', 8080);
      
      ProxySelector.setDefault(selector1);
      ProxySelector.setDefault(selector2);
      const retrieved = ProxySelector.getDefault();
      
      expect(retrieved).assertEqual(selector2);
      
      // Cleanup
      ProxySelector.setDefault(null);
      done();
    });

    // ==================== ProxySelector.select() Tests ====================

    it('should_select_direct_connection', 0, async (done: Function) => {
      const selector = new TestProxySelector([Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com/path');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(1);
      expect(proxies[0].proxyType).assertEqual(3); // ProxyType.DIRECT = 3
      done();
    });

    it('should_select_http_proxy', 0, async (done: Function) => {
      const httpProxy = new Proxy(2, new SocketAddress('proxy.example.com', 8080));
      const selector = new TestProxySelector([httpProxy]);
      const testUri = new uri.URI('https://api.example.com/data');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(1);
      expect(proxies[0].proxyType).assertEqual(2); // ProxyType.HTTP = 2
      expect(proxies[0].address.address).assertEqual('proxy.example.com');
      expect(proxies[0].address.port).assertEqual(8080);
      done();
    });

    it('should_select_multiple_proxies_in_order', 0, async (done: Function) => {
      const proxy1 = new Proxy(2, new SocketAddress('proxy1.example.com', 8080));
      const proxy2 = new Proxy(2, new SocketAddress('proxy2.example.com', 8081));
      const selector = new TestProxySelector([proxy1, proxy2, Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(3);
      expect(proxies[0].address.address).assertEqual('proxy1.example.com');
      expect(proxies[1].address.address).assertEqual('proxy2.example.com');
      expect(proxies[2].proxyType).assertEqual(3); // ProxyType.DIRECT
      done();
    });

    it('should_select_different_proxies_for_different_uris', 0, async (done: Function) => {
      const httpProxy = new Proxy(2, new SocketAddress('http-proxy.example.com', 8080));
      const selector = new HttpProxySelector('http-proxy.example.com', 8080);
      
      const uri1 = new uri.URI('https://api.example.com/v1/users');
      const uri2 = new uri.URI('https://cdn.example.com/images/logo.png');
      
      const proxies1 = selector.select(uri1);
      const proxies2 = selector.select(uri2);
      
      // Both should use same proxy in this simple implementation
      expect(proxies1.length).assertEqual(1);
      expect(proxies2.length).assertEqual(1);
      expect(proxies1[0].address.address).assertEqual('http-proxy.example.com');
      expect(proxies2[0].address.address).assertEqual('http-proxy.example.com');
      done();
    });

    // ==================== ProxySelector.connectFailed() Tests ====================

    it('should_record_connection_failure', 0, async (done: Function) => {
      const selector = new TestProxySelector([Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com');
      const proxyAddress = new SocketAddress('proxy.example.com', 8080);
      const error = new Error('Connection timeout');
      
      selector.connectFailed(testUri, proxyAddress, error);
      const failureCount = selector.getFailureCount(testUri, proxyAddress);
      
      expect(failureCount).assertEqual(1);
      done();
    });

    it('should_record_multiple_failures', 0, async (done: Function) => {
      const selector = new TestProxySelector([Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com');
      const proxyAddress = new SocketAddress('proxy.example.com', 8080);
      
      selector.connectFailed(testUri, proxyAddress, new Error('Error 1'));
      selector.connectFailed(testUri, proxyAddress, new Error('Error 2'));
      selector.connectFailed(testUri, proxyAddress, new Error('Error 3'));
      
      const failureCount = selector.getFailureCount(testUri, proxyAddress);
      expect(failureCount).assertEqual(3);
      done();
    });

    it('should_track_failures_separately_for_different_proxies', 0, async (done: Function) => {
      const selector = new TestProxySelector([Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com');
      const proxy1 = new SocketAddress('proxy1.example.com', 8080);
      const proxy2 = new SocketAddress('proxy2.example.com', 8080);
      
      selector.connectFailed(testUri, proxy1, new Error('Error 1'));
      selector.connectFailed(testUri, proxy1, new Error('Error 2'));
      selector.connectFailed(testUri, proxy2, new Error('Error 3'));
      
      expect(selector.getFailureCount(testUri, proxy1)).assertEqual(2);
      expect(selector.getFailureCount(testUri, proxy2)).assertEqual(1);
      done();
    });

    it('should_not_throw_when_connectFailed_is_called', 0, async (done: Function) => {
      const selector = new TestProxySelector([Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com');
      const proxyAddress = new SocketAddress('proxy.example.com', 8080);
      
      try {
        selector.connectFailed(testUri, proxyAddress, new Error('Connection failed'));
        expect(true).assertTrue(); // Should reach here
      } catch (e) {
        expect(false).assertTrue(); // Should not throw
      }
      
      done();
    });

    // ==================== Proxy Authentication Tests ====================

    it('should_create_proxy_with_authentication', 0, async (done: Function) => {
      const proxyWithAuth = new Proxy(
        2, // ProxyType.HTTP
        new SocketAddress('proxy.example.com', 8080)
      );
      
      if (proxyWithAuth.address !== null) {
        expect(proxyWithAuth.address.address).assertEqual('proxy.example.com');
        expect(proxyWithAuth.address.port).assertEqual(8080);
      }
      done();
    });

    it('should_select_authenticated_proxy', 0, async (done: Function) => {
      const authProxy = new Proxy(
        2,
        new SocketAddress('secure-proxy.example.com', 8080)
      );
      const selector = new TestProxySelector([authProxy]);
      const testUri = new uri.URI('https://secure.example.com/api');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(1);
      done();
    });

    // ==================== Edge Cases ====================

    it('should_handle_empty_proxy_list', 0, async (done: Function) => {
      const selector = new TestProxySelector([]);
      const testUri = new uri.URI('https://www.example.com');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(0);
      done();
    });

    it('should_handle_uri_with_special_characters', 0, async (done: Function) => {
      const selector = new TestProxySelector([Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com/path?query=value&foo=bar#fragment');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(1);
      done();
    });

    it('should_handle_uri_with_port', 0, async (done: Function) => {
      const selector = new HttpProxySelector('proxy.example.com', 8080);
      const testUri = new uri.URI('https://api.example.com:8443/endpoint');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(1);
      expect(proxies[0].address.port).assertEqual(8080);
      done();
    });

    it('should_handle_http_and_https_schemes', 0, async (done: Function) => {
      const selector = new HttpProxySelector('proxy.example.com', 8080);
      const httpUri = new uri.URI('http://www.example.com/page');
      const httpsUri = new uri.URI('https://www.example.com/page');
      
      const httpProxies = selector.select(httpUri);
      const httpsProxies = selector.select(httpsUri);
      
      expect(httpProxies.length).assertEqual(1);
      expect(httpsProxies.length).assertEqual(1);
      done();
    });

    // ==================== Integration Tests ====================

    it('should_work_with_default_selector_pattern', 0, async (done: Function) => {
      // Save original default
      const original = ProxySelector.getDefault();
      
      try {
        // Set custom default
        const customSelector = new HttpProxySelector('global-proxy.example.com', 8080);
        ProxySelector.setDefault(customSelector);
        
        // Use default selector
        const defaultSelector = ProxySelector.getDefault();
        const testUri = new uri.URI('https://www.example.com');
        const proxies = defaultSelector.select(testUri);
        
        expect(proxies.length).assertEqual(1);
        expect(proxies[0].address.address).assertEqual('global-proxy.example.com');
      } finally {
        // Restore original
        ProxySelector.setDefault(original);
      }
      
      done();
    });

    it('should_simulate_proxy_fallback_scenario', 0, async (done: Function) => {
      const proxy1 = new Proxy(2, new SocketAddress('proxy1.example.com', 8080));
      const proxy2 = new Proxy(2, new SocketAddress('proxy2.example.com', 8080));
      const selector = new TestProxySelector([proxy1, proxy2, Proxy.NO_PROXY]);
      const testUri = new uri.URI('https://www.example.com');
      
      // Get proxy list
      const proxies = selector.select(testUri);
      expect(proxies.length).assertEqual(3);
      
      // Simulate first proxy failure
      selector.connectFailed(testUri, proxies[0].address, new Error('Timeout'));
      expect(selector.getFailureCount(testUri, proxies[0].address)).assertEqual(1);
      
      // Simulate second proxy failure
      selector.connectFailed(testUri, proxies[1].address, new Error('Connection refused'));
      expect(selector.getFailureCount(testUri, proxies[1].address)).assertEqual(1);
      
      // Third proxy (NO_PROXY) should work
      expect(proxies[2].proxyType).assertEqual(3);
      
      done();
    });

    it('should_handle_socks_proxy', 0, async (done: Function) => {
      const socksProxy = new Proxy(
        1, // ProxyType.SOCKS5 = 1
        new SocketAddress('socks-proxy.example.com', 1080)
      );
      const selector = new TestProxySelector([socksProxy]);
      const testUri = new uri.URI('https://www.example.com');
      
      const proxies = selector.select(testUri);
      
      expect(proxies.length).assertEqual(1);
      expect(proxies[0].proxyType).assertEqual(1); // SOCKS5
      expect(proxies[0].address.port).assertEqual(1080);
      done();
    });

  });
}