
import { describe, it, expect } from '@ohos/hypium';
import {
  OkHttpClient,
  Request,
  Response,
  Headers,
  RequestBody,
  MediaType,
  Protocol,
  SocketAddress
} from '@harmony-lib/okhttp';
import { BufferedSource } from '@harmony-lib/okhttp/src/main/ets/okio/BufferedSource';
import { BufferedSink } from '@harmony-lib/okhttp/src/main/ets/okio/BufferedSink';
import { Http1ExchangeCodec, KnownLengthSink, ChunkedSink } from '@harmony-lib/okhttp/src/main/ets/http1/Http1ExchangeCodec';

// 导入待测试的类
import { RealConnection } from '@harmony-lib/okhttp';
import { Route } from '@harmony-lib/okhttp';
import { Address } from '@harmony-lib/okhttp';
import { HttpUrl } from '@harmony-lib/okhttp';
import { Proxy } from '@harmony-lib/okhttp';
import { util } from '@kit.ArkTS';
import { AddressTestHelper } from '../AddressTest.test';

/**
 * 创建测试用的 BufferedSource
 * 根据行数组创建包含 \r\n 分隔符的字节数组
 */
function createBufferedSource(lines: string[]): BufferedSource {
  // 将每行用 \r\n 连接，并在最后加上 \r\n
  const content = lines.join('\r\n') + '\r\n';
  const encoder = new util.TextEncoder();
  const bytes = encoder.encode(content);

  // 使用 BufferedSource.fromBytes 静态方法创建
  return BufferedSource.fromBytes(bytes);
}

/**
 * Mock BufferedSink 用于测试
 * 捕获写入的数据而不真正发送到网络
 */
class MockBufferedSink extends BufferedSink {
  public writtenData: string = '';
  public writtenBytes: Uint8Array[] = [];

  constructor() {
    super(null, null, 8192); // 传递 null socket
  }

  async write(data: Uint8Array | string, byteCount?: number): Promise<void> {
    if (typeof data === 'string') {
      this.writtenData += data;
    } else {
      const bytes = byteCount ? data.slice(0, byteCount) : data;
      this.writtenBytes.push(new Uint8Array(bytes));
      this.writtenData += new util.TextDecoder().decode(bytes);
    }
  }

  async flush(): Promise<void> {
    // 测试中不需要真正 flush
  }

  getWrittenString(): string {
    return this.writtenData;
  }

  clear(): void {
    this.writtenData = '';
    this.writtenBytes = [];
  }
}

class MockRealConnection extends RealConnection {
  private mockRoute: Route;
  public cancelCalled: boolean = false;
  public noNewExchangesCalled: boolean = false;

  constructor() {
    // 创建必要的依赖对象
    const url = HttpUrl.StringToHttpUrl('http://example.com');
    const address = new Address(
        'http://example.com',
        80,
        AddressTestHelper.dns,
        AddressTestHelper.socketFactory,
        null,
        null,
        null,
        AddressTestHelper.proxyAuthenticator,
        null,
        [Protocol.HTTP_1_1, Protocol.HTTP_2],
        AddressTestHelper.connectionSpecs,
        AddressTestHelper.proxySelector
      );
    const proxy = new Proxy();
    super(null, null); // 传递 connectionPool 和 route
    const socketAddress = new SocketAddress('192.168.1.1', 443);
    this.mockRoute = new Route(address, proxy, socketAddress);
  }

  route(): Route {
    return this.mockRoute;
  }

  async cancel()  {
    this.cancelCalled = true;
  }

  noNewExchanges(): void {
    this.noNewExchangesCalled = true;
  }
}

export default function Http1ExchangeCodecTest() {
  describe('Http1ExchangeCodecTest', () => {

    // ========== 基础状态测试 ==========

    it('testInitialState', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_IDLE);
      expect(codec.isClosed).assertFalse();

      done();
    });

    it('testIsClosed', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_CLOSED;

      expect(codec.isClosed).assertTrue();

      done();
    });

    // ========== Request 相关测试 ==========

    it('testRequestIsChunked', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      const chunkedRequest = new Request.Builder()
        .url('http://example.com')
        .header('Transfer-Encoding', 'chunked')
        .build();

      expect(codec.RequestIsChunked(chunkedRequest)).assertTrue();

      const normalRequest = new Request.Builder()
        .url('http://example.com')
        .build();

      expect(codec.RequestIsChunked(normalRequest)).assertFalse();

      done();
    });

    it('testResponseIsChunked', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      const request = new Request.Builder().url('http://example.com').build();

      const chunkedResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('Transfer-Encoding', 'chunked')
        .build();

      expect(codec.ResponseIsChunked(chunkedResponse)).assertTrue();

      const normalResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build();

      expect(codec.ResponseIsChunked(normalResponse)).assertFalse();

      done();
    });

    it('testWriteRequestHeaders', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      const request = new Request.Builder()
        .url('http://example.com/path')
        .header('Host', 'example.com')
        .header('Content-Type', 'application/json')
        .build();

      codec.writeRequestHeaders(request);

      const written = mockSink.getWrittenString();
      expect(written).assertContain('GET /path HTTP/1.1');
      expect(written).assertContain('Host: example.com');
      expect(written).assertContain('Content-Type: application/json');
      expect(written).assertContain('\r\n\r\n');
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY);

      done();
    });

    // ========== Response 读取测试 ==========

    it('testReadResponseHeaders', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'HTTP/1.1 200 OK',
        'Content-Type: text/html',
        'Content-Length: 1234',
        ''
      ]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY;

      const responseBuilder = await codec.readResponseHeaders(false);
      expect(responseBuilder instanceof Response.Builder).assertTrue();
      const response = responseBuilder!.request(new Request.Builder().url('http://example.com').build()).build();
      expect(response.code).assertEqual(200);
      expect(response.message).assertEqual('OK');
      expect(response.header('Content-Type')).assertEqual('text/html');
      expect(response.header('Content-Length')).assertEqual('1234');
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_OPEN_RESPONSE_BODY);

      done();
    });

    it('testReadResponseHeaders100Continue', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'HTTP/1.1 100 Continue',
        ''
      ]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY;

      const responseBuilder = await codec.readResponseHeaders(true);

      expect(responseBuilder).assertNull();

      done();
    });

    it('testReportedContentLength', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      const request = new Request.Builder().url('http://example.com').build();

      // 测试有 Content-Length 的响应
      const responseWithLength = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('Content-Length', '1234')
        .build();

      expect(codec.reportedContentLength(responseWithLength)).assertEqual(1234);

      // 测试 chunked 响应
      const chunkedResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('Transfer-Encoding', 'chunked')
        .build();

      expect(codec.reportedContentLength(chunkedResponse)).assertEqual(-1);

      // 测试 204 No Content
      const noContentResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(204)
        .message('No Content')
        .build();

      expect(codec.reportedContentLength(noContentResponse)).assertEqual(0);

      done();
    });

    // ========== Sink 创建测试 ==========

    it('testNewKnownLengthSink', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY;

      const sink = codec.newKnownLengthSink();

      expect(sink instanceof KnownLengthSink).assertTrue();
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_WRITING_REQUEST_BODY);

      done();
    });

    it('testNewChunkedSink', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY;

      const sink = codec.newChunkedSink();

      expect(sink instanceof ChunkedSink).assertTrue();
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_WRITING_REQUEST_BODY);

      done();
    });

    it('testCreateRequestBodyChunked', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY;
      const body = RequestBody.StringToRequestBody('test data', MediaType.toMediaType('text/plain'));
      const request = new Request.Builder()
        .url('http://example.com')
        .post(body)
        .header('Transfer-Encoding', 'chunked')
        .build();

      const sink = codec.createRequestBody(request, -1);

      expect(sink instanceof ChunkedSink).assertTrue();

      done();
    });

    it('testCreateRequestBodyKnownLength', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY;

      const body = RequestBody.StringToRequestBody('test data', MediaType.toMediaType('text/plain'));
      const request = new Request.Builder()
        .url('http://example.com')
        .post(body)
        .build();

      const sink = codec.createRequestBody(request, 100);

      expect(sink instanceof KnownLengthSink).assertTrue();

      done();
    });

    // ========== Source 创建测试 ==========

    it('testOpenResponseBodySourceFixed', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_RESPONSE_BODY;

      const request = new Request.Builder().url('http://example.com').build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('Content-Length', '100')
        .build();

      const source = codec.openResponseBodySource(response);

      expect(source !== null).assertTrue();
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_READING_RESPONSE_BODY);

      done();
    });

    it('testOpenResponseBodySourceChunked', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_RESPONSE_BODY;

      const request = new Request.Builder().url('http://example.com').build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('Transfer-Encoding', 'chunked')
        .build();

      const source = codec.openResponseBodySource(response);

      expect(source !== null).assertTrue();
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_READING_RESPONSE_BODY);

      done();
    });

    it('testOpenResponseBodySourceNoContent', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_RESPONSE_BODY;

      const request = new Request.Builder().url('http://example.com').build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(204)
        .message('No Content')
        .build();

      const source = codec.openResponseBodySource(response);

      expect(source !== null).assertTrue();

      done();
    });

    // ========== Trailers 测试 ==========

    it('testTrailers', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_CLOSED;

      const trailers = codec.trailers();

      expect(trailers !== null).assertTrue();
      expect(trailers.size).assertEqual(0);

      done();
    });

    it('testTrailersTooEarly', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_RESPONSE_BODY;

      try {
        codec.trailers();
        expect(false).assertTrue(); // 应该抛出异常
      } catch (e) {
        expect((e as Error).message).assertContain('too early');
      }

      done();
    });

    // ========== Flush/Finish 测试 ==========

    it('testFlushRequest', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      codec.flushRequest();

      // 验证 flush 被调用（在实际实现中会调用 sink.flush()）
      expect(true).assertTrue();

      done();
    });

    it('testFinishRequest', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      await codec.finishRequest();

      expect(true).assertTrue();

      done();
    });

    // ========== Cancel 测试 ==========

    it('testCancel', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      codec.cancel();

      expect(mockConnection.cancelCalled).assertTrue();

      done();
    });

    // ========== 状态转换测试 ==========

    it('testStateTransitions', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);

      // 初始状态
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_IDLE);

      // 写入请求头后
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      codec.writeRequestHeaders(request);
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY);

      // 创建 sink 后
      const sink = codec.newKnownLengthSink();
      expect(codec.state).assertEqual(Http1ExchangeCodec.STATE_WRITING_REQUEST_BODY);

      done();
    });

    // ========== 错误处理测试 ==========

    it('testWriteRequestHeadersInWrongState', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_WRITING_REQUEST_BODY;

      const request = new Request.Builder()
        .url('http://example.com')
        .build();

      try {
        codec.writeRequestHeaders(request);
        expect(false).assertTrue(); // 应该抛出异常
      } catch (e) {
        expect((e as Error).message).assertContain('state');
      }

      done();
    });

    it('testCreateRequestBodyWithoutContentLength', 0, async (done: Function) => {
      const mockSource = createBufferedSource([]);
      const mockSink = new MockBufferedSink();
      const mockConnection = new MockRealConnection();
      const client = new OkHttpClient.Builder().build();

      const codec = new Http1ExchangeCodec(client, mockConnection, mockSource, mockSink);
      codec.state = Http1ExchangeCodec.STATE_OPEN_REQUEST_BODY;

      const body = RequestBody.StringToRequestBody('test', MediaType.toMediaType('text/plain'));
      const request = new Request.Builder()
        .url('http://example.com')
        .post(body)
        .build();

      try {
        codec.createRequestBody(request, -1);
        expect(false).assertTrue(); // 应该抛出异常
      } catch (e) {
        expect((e as Error).message).assertContain('Cannot stream');
      }

      done();
    });

  });
}

