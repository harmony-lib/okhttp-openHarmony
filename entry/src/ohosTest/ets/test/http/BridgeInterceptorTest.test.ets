
import { describe, it, expect } from '@ohos/hypium';
import { BridgeInterceptor } from '@harmony-lib/okhttp/src/main/ets/http/BridgeInterceptor';
import { CookieJar, Cookie, HttpUrl, Request, Response, Protocol, Chain, MediaType, ResponseBody, TimeUnit, Call, Connection, Exchange,
  RealCall,
  OkHttpClient} from '@harmony-lib/okhttp';
import { List } from '@kit.ArkTS';

class MockCookieJar implements CookieJar {
  savedCookies: List<Cookie> | null = null;
  cookiesToLoad: List<Cookie> = new List<Cookie>();

  saveFromResponse(url: HttpUrl, cookies: List<Cookie>) {
    this.savedCookies = cookies;
  }

  loadForRequest(url: HttpUrl): List<Cookie> {
    return this.cookiesToLoad;
  }
}

class MockChain implements Chain {
  requestVal: Request;
  responseToReturn: Response;
  processedRequest: Request | null = null;

  constructor(request: Request, response: Response) {
    this.requestVal = request;
    this.responseToReturn = response;
  }

  request(): Request {
    return this.requestVal;
  }

  async proceed(request: Request): Promise<Response> {
    this.processedRequest = request;
    return this.responseToReturn;
  }

  connection(): Connection | null { return null; }
  call(): Call {
    const client = new OkHttpClient.Builder().build()
    const request = new Request.Builder().url('http://example.com').build()
    const realCall = new RealCall(client, request, false)
    return realCall;
  }
  connectTimeoutMillis(): number { return 0; }
  withConnectTimeout(timeout: number, unit: TimeUnit): Chain { return this; }
  readTimeoutMillis(): number { return 0; }
  withReadTimeout(timeout: number, unit: TimeUnit): Chain { return this; }
  writeTimeoutMillis(): number { return 0; }
  withWriteTimeout(timeout: number, unit: TimeUnit): Chain { return this; }
  exchange(): Exchange | null { return null; }
}

export default function BridgeInterceptorTest() {
  describe('BridgeInterceptorTest', () => {

    it('should_add_default_headers', 0, async (done: Function) => {
      const cookieJar = new MockCookieJar();
      const interceptor = new BridgeInterceptor(cookieJar);

      const request = new Request.Builder()
        .url("http://example.com/")
        .build();

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message("OK")
        .build();

      const chain = new MockChain(request, response);

      await interceptor.intercept(chain);

      const networkRequest = chain.processedRequest;
      expect(networkRequest).not().assertNull();
      if (networkRequest) {
        expect(networkRequest.header("Host")).assertEqual("example.com");
        expect(networkRequest.header("Connection")).assertEqual("Keep-Alive");
        expect(networkRequest.header("Accept-Encoding")).assertEqual("gzip");
        expect(networkRequest.header("User-Agent")).not().assertNull();
      }
      done();
    });

    it('should_add_cookies', 0, async (done: Function) => {
      const cookieJar = new MockCookieJar();
      const cookie = new Cookie.Builder().name("foo").value("bar").domain("example.com").build();
      cookieJar.cookiesToLoad.add(cookie);

      const interceptor = new BridgeInterceptor(cookieJar);

      const request = new Request.Builder()
        .url("http://example.com/")
        .build();

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message("OK")
        .build();

      const chain = new MockChain(request, response);

      await interceptor.intercept(chain);

      const networkRequest = chain.processedRequest;
      expect(networkRequest).not().assertNull();
      if (networkRequest) {
        expect(networkRequest.header("Cookie")).assertEqual("foo=bar");
      }
      done();
    });

    it('should_save_cookies_from_response', 0, async (done: Function) => {
      const cookieJar = new MockCookieJar();
      const interceptor = new BridgeInterceptor(cookieJar);

      const request = new Request.Builder()
        .url("http://example.com/")
        .build();

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message("OK")
        .header("Set-Cookie", "a=b; Path=/")
        .build();

      const chain = new MockChain(request, response);

      await interceptor.intercept(chain);

      expect(cookieJar.savedCookies).not().assertNull();
      if (cookieJar.savedCookies) {
        expect(cookieJar.savedCookies.length).assertEqual(1);
        expect(cookieJar.savedCookies.get(0).name).assertEqual("a");
        expect(cookieJar.savedCookies.get(0).value).assertEqual("b");
      }
      done();
    });
    
    it('should_handle_gzip_response', 0, async (done: Function) => {
        // This is hard to test fully without a real Gzip source, 
        // but we can check if headers are stripped and body wrapper is applied
        const cookieJar = new MockCookieJar();
        const interceptor = new BridgeInterceptor(cookieJar);
  
        const request = new Request.Builder()
          .url("http://example.com/")
          .build();
  
        // Mock a response with Content-Encoding: gzip
        // And a body
        const response = new Response.Builder()
          .request(request)
          .protocol(Protocol.HTTP_1_1)
          .code(200)
          .message("OK")
          .header("Content-Encoding", "gzip")
          .header("Content-Length", "100")
          .body(ResponseBody.toResponseBody("content", MediaType.toMediaType("text/plain")))
          .build();
  
        // We need promisesBody() to return true. 200 OK does.
        
        const chain = new MockChain(request, response);
  
        const resultResponse = await interceptor.intercept(chain as Chain);
  
        // BridgeInterceptor strips Content-Encoding and Content-Length if it handles gzip
        expect(resultResponse.header("Content-Encoding")).assertNull();
        expect(resultResponse.header("Content-Length")).assertNull();
        
        // Verify body source is marked as gzip (implementation detail: responseBody.source().isGzip = true)
        // This might be hard to verify if we can't access source().isGzip property easily on the interface
        // But stripping headers is a good sign.
        done();
      });
  });
}

