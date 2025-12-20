
import { describe, it, expect } from '@ohos/hypium';
import { RequestLine } from '@harmony-lib/okhttp/src/main/ets/http/RequestLine';
import { Request, HttpUrl, ProxyType } from '@harmony-lib/okhttp';

export default function RequestLineTest() {
  describe('RequestLineTest', () => {

    it('should_generate_request_line_for_http_url', 0, (done: Function) => {
      const url = HttpUrl.StringToHttpUrl("http://example.com/foo?bar=baz");
      const request = new Request.Builder()
        .url(url)
        .get()
        .build();
      
      const requestLine = RequestLine.get(request, ProxyType.DIRECT);
      expect(requestLine).assertEqual("GET /foo?bar=baz HTTP/1.1");
      done();
    });

    it('should_generate_request_line_for_http_proxy', 0, (done: Function) => {
      const url = HttpUrl.StringToHttpUrl("http://example.com/foo");
      const request = new Request.Builder()
        .url(url)
        .get()
        .build();
      
      // HTTP proxy requests include the full URL
      const requestLine = RequestLine.get(request, ProxyType.HTTP);
      expect(requestLine).assertEqual("GET http://example.com/foo HTTP/1.1");
      done();
    });

    it('should_generate_request_line_for_https_proxy', 0, (done: Function) => {
      const url = HttpUrl.StringToHttpUrl("https://example.com/foo");
      const request = new Request.Builder()
        .url(url)
        .get()
        .build();
      
      // HTTPS requests (CONNECT) logic is handled elsewhere usually, but if passed here
      // RequestLine logic: !isHttps && proxyType == HTTP -> full URL
      // Here isHttps is true, so it should use path only (CONNECT tunnel established separately)
      const requestLine = RequestLine.get(request, ProxyType.HTTP);
      expect(requestLine).assertEqual("GET /foo HTTP/1.1");
      done();
    });

    it('should_get_request_path_simple', 0, (done: Function) => {
      const url = HttpUrl.StringToHttpUrl("http://example.com/foo");
      expect(RequestLine.requestPath(url)).assertEqual("/foo");
      done();
    });

    it('should_get_request_path_with_query', 0, (done: Function) => {
      const url = HttpUrl.StringToHttpUrl("http://example.com/foo?q=search");
      expect(RequestLine.requestPath(url)).assertEqual("/foo?q=search");
      done();
    });

    it('should_get_request_path_root', 0, (done: Function) => {
        const url = HttpUrl.StringToHttpUrl("http://example.com");
        expect(RequestLine.requestPath(url)).assertEqual("/");
        done();
      });
  });
}

