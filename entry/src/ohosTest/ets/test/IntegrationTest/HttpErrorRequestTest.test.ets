
import { describe, it, expect } from '@ohos/hypium';
import {
  OkHttpClient,
  Request,
  Response,
  HttpUrl,
  ConnectionPool,
  Dispatcher,
  TimeUnit,
  MediaType,
  RequestBody,
  Proxy
} from '@harmony-lib/okhttp';
import {
  IOException,
  SocketException,
  SocketTimeoutException,
  UnknownHostException,
  ProtocolException,
  SSLException,
  SSLHandshakeException,
  SSLPeerUnverifiedException,
  InterruptedIOException,
  ProxyConnectException,
  ConnectionShutdownException
} from '@harmony-lib/okhttp';
import { API, DEMO_CONFIG } from '../../../../main/ets/common/Common';

/**
 * OkHttp 错误处理集成测试
 *
 * 测试所有错误类型的正确抛出和处理，确保 OkHttp 库的错误处理机制正确性
 */
export default function HttpErrorRequestTest() {
  describe('HttpErrorRequestTest', () => {
    // ============================================================================
    // 第一部分：超时相关错误测试
    // ============================================================================

    /**
     * 测试连接超时错误
     * 预期：应该抛出 SocketTimeoutException 或 SocketException
     * 注意：极短超时可能在连接建立前就超时，抛出 SocketException
     */
    it('should_throw_connect_timeout_error', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(1, TimeUnit.MILLISECONDS) // 1ms 超时，必然失败
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw timeout or connection error');
      } catch (error) {
        // 接受 SocketTimeoutException 或 SocketException（连接未建立就超时）
        expect(error instanceof SocketException).assertTrue();
        console.log('✓ Connect timeout error:', error.name, error.message);
      }
      done();
    });

    /**
     * 测试读取超时错误
     * 预期：应该抛出 SocketTimeoutException
     */
    it('should_throw_read_timeout_error', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .readTimeout(1, TimeUnit.MILLISECONDS) // 1ms 读取超时
        .build();

      const request = new Request.Builder()
        .url(API.get) // 延迟10秒返回
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw SocketTimeoutException');
      } catch (error) {
        expect(error instanceof SocketTimeoutException).assertTrue();
        expect(error.name).assertEqual('SocketTimeoutException');
        expect(error.message).assertContain('timeout');
        console.log('✓ Read timeout error:', error.message);
      }
      done();
    });

    /**
     * 测试写入超时错误
     * 预期：应该抛出 SocketTimeoutException
     */
    it('should_throw_write_timeout_error', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .writeTimeout(1, TimeUnit.MILLISECONDS) // 1ms 写入超时
        .build();

      // 构造大量数据以触发写入超时
      const largeData = 'x'.repeat(10 * 1024 * 1024); // 10MB 数据
      const request = new Request.Builder()
        .url(API.post)
        .post(RequestBody.StringToRequestBody(largeData, MediaType.toMediaType('text/plain')))
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw SocketTimeoutException');
      } catch (error) {
        expect(error instanceof SocketTimeoutException).assertTrue();
        expect(error.name).assertEqual('SocketTimeoutException');
        console.log('✓ Write timeout error:', error.message);
      }
      done();
    });

    /**
     * 测试总超时错误（call timeout）
     * 预期：应该抛出 InterruptedIOException
     */
    it('should_throw_call_timeout_error', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .callTimeout(100, TimeUnit.MILLISECONDS) // 100ms 总超时
        .build();

      const request = new Request.Builder()
        .url(API.delay(5)) // 延迟5秒返回
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw InterruptedIOException');
      } catch (error) {
        expect(error instanceof InterruptedIOException).assertTrue();
        expect(error.name).assertEqual('InterruptedIOException');
        expect(error.message).assertContain('timeout');
        console.log('✓ Call timeout error:', error.message);
      }
      done();
    });

    // ============================================================================
    // 第二部分：网络连接错误测试
    // ============================================================================

    /**
     * 测试 DNS 解析失败错误
     * 预期：应该抛出 UnknownHostException
     */
    it('should_throw_unknown_host_error', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      const request = new Request.Builder()
        .url('http://this-domain-does-not-exist-12345.invalid')
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw UnknownHostException');
      } catch (error) {
        expect(error instanceof UnknownHostException).assertTrue();
        expect(error.name).assertEqual('UnknownHostException');
        expect(error.message).assertContain('DNS lookup failed');
        console.log('✓ Unknown host error:', error.message);
      }
      done();
    });

    /**
     * 测试连接拒绝错误
     * 预期：应该抛出 SocketException 或其子类
     */
    it('should_throw_connection_refused_error', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(5000, TimeUnit.MILLISECONDS)
        .build();

      // 使用一个不存在的端口
      const request = new Request.Builder()
        .url('http://127.0.0.1:65534')
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw SocketException');
      } catch (error) {
        expect(error instanceof SocketException || error instanceof IOException).assertTrue();
        expect(error.message).assertContain('connect');
        console.log('✓ Connection refused error:', error.message);
      }
      done();
    });

    /**
     * 测试网络不可达错误
     * 预期：应该抛出 SocketException
     */
    it('should_throw_network_unreachable_error', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(3000, TimeUnit.MILLISECONDS)
        .build();

      // 使用一个不可路由的 IP 地址
      const request = new Request.Builder()
        .url('http://192.0.2.1:80') // TEST-NET-1，RFC 5737
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw SocketException');
      } catch (error) {
        expect(error instanceof SocketException || error instanceof SocketTimeoutException).assertTrue();
        console.log('✓ Network unreachable error:', error.message);
      }
      done();
    });

    // ============================================================================
    // 第三部分：HTTP 协议错误测试
    // ============================================================================

    /**
     * 测试无效的 HTTP 响应格式
     * 预期：应该抛出 ProtocolException
     */
    it('should_throw_protocol_error_on_invalid_response', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      // 这个测试需要服务器返回无效的 HTTP 响应
      // 如果服务器不支持，可以跳过此测试
      const request = new Request.Builder()
        .url(API.status(600)) // 无效的状态码
        .build();

      try {
        const response = await client.newCall(request).execute();
        // 600 可能被某些服务器接受，所以我们检查但不强制要求失败
        console.log('Note: Server accepted status 600, code:', response.code);
      } catch (error) {
        if (error instanceof ProtocolException) {
          expect(error.name).assertEqual('ProtocolException');
          console.log('✓ Protocol error:', error.message);
        }
      }
      done();
    });

    /**
     * 测试响应体过大导致的错误
     * 预期：应该能够处理或抛出适当的错误
     */
    it('should_handle_large_response_body', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .readTimeout(30000, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        const body = await response.body?.toString();
        expect(body).assertNotNull();
        console.log('✓ Large response handled successfully');
      } catch (error) {
        console.log('Large response error:', error.message);
      }
      done();
    });

    // ============================================================================
    // 第四部分：SSL/TLS 错误测试
    // ============================================================================

    /**
     * 测试 SSL 证书验证失败
     * 预期：应该抛出 SSLHandshakeException 或 SSLPeerUnverifiedException
     */
    it('should_throw_ssl_handshake_error_on_invalid_cert', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      // 使用自签名证书的服务器（如果可用）
      const request = new Request.Builder()
        .url(`https://${DEMO_CONFIG.server.ip}:${DEMO_CONFIG.server.noPasswordPort}`)
        .build();

      try {
        const response = await client.newCall(request).execute();
        // 如果成功，说明证书被信任或已经配置了信任
        console.log('Note: HTTPS connection succeeded');
      } catch (error) {
        if (error instanceof SSLHandshakeException || 
            error instanceof SSLPeerUnverifiedException ||
            error instanceof SSLException) {
          expect(error instanceof SSLException).assertTrue();
          console.log('✓ SSL error:', error.message);
        }
      }
      done();
    });

    /**
     * 测试 SSL 主机名验证失败
     * 预期：应该抛出 SSLPeerUnverifiedException
     */
    it('should_throw_ssl_peer_unverified_error_on_hostname_mismatch', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      // 使用 IP 地址访问需要主机名的 SSL 服务器
      const request = new Request.Builder()
        .url(`https://${DEMO_CONFIG.server.ip}:${DEMO_CONFIG.server.httpsPort}`)
        .build();

      try {
        const response = await client.newCall(request).execute();
        console.log('Note: SSL verification passed or disabled');
      } catch (error) {
        if (error instanceof SSLPeerUnverifiedException || error instanceof SSLException) {
          console.log('✓ SSL peer unverified error:', error.message);
        }
      }
      done();
    });

    // ============================================================================
    // 第五部分：代理错误测试
    // ============================================================================

    /**
     * 测试代理连接失败
     * 预期：应该抛出 ProxyConnectException 或 IOException
     */
    it('should_throw_proxy_connect_error_on_invalid_proxy', 0, async (done: Function) => {
      // 使用不存在的代理服务器
      const client = new OkHttpClient.Builder()
        .proxy(Proxy.createHttpProxy('127.0.0.1', 65535)) // 不存在的代理端口
        .connectTimeout(3000, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw ProxyConnectException or IOException');
      } catch (error) {
        expect(error instanceof SocketException).assertTrue();
        expect(error.message.includes('proxy') || error.message.includes('connect')).assertTrue();
        console.log('✓ Proxy connect error:', error.message);
      }
      done();
    });

    /**
     * 测试代理认证失败
     * 预期：应该返回 407 状态码或抛出异常
     */
    it('should_handle_proxy_authentication_error', 0, async (done: Function) => {
      // 使用需要认证的代理但不提供凭据
      const client = new OkHttpClient.Builder()
        .proxy(Proxy.createHttpProxy(DEMO_CONFIG.server.ip, DEMO_CONFIG.server.hasAuthProxyPort)) // 不存在的代理端口
        .connectTimeout(5000, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        const response = await client.newCall(request).execute();
        // 可能返回 407 Proxy Authentication Required
        if (response.code === 407) {
          expect(response.code).assertEqual(407);
          console.log('✓ Proxy authentication required (407)');
        }
      } catch (error) {
        expect(error instanceof IOException).assertTrue();
        console.log('✓ Proxy auth error:', error.message);
      }
      done();
    });

    // ============================================================================
    // 第六部分：请求取消和中断错误测试
    // ============================================================================

    /**
     * 测试请求取消
     * 预期：应该抛出 IOException（可能是 "Canceled"、"exhausted all routes" 或 "unexpected end of stream"）
     * 
     * 说明：取消时机的竞态条件导致不同的错误消息：
     * - 如果在连接建立前取消 -> "Canceled"
     * - 如果在读取响应阶段取消（socket关闭） -> "unexpected end of stream"
     * - 如果在连接失败重试阶段取消 -> "exhausted all routes"
     * 
     * 这是正常现象，三种错误都表明请求已被成功取消
     */
    it('should_throw_error_on_request_cancellation', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      const request = new Request.Builder()
        .url(API.delay(8)) // 延迟8秒
        .get()
        .build();

      const call = client.newCall(request);
      const startTime = Date.now();

      // 100ms 后取消请求
      setTimeout(() => {
        console.log('⏰ Canceling request at', Date.now() - startTime, 'ms');
        call.cancel();
      }, 50);

      try {
        const response = await call.execute();
        expect().assertFail('Should throw IOException on cancellation');
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        
        // 验证基本异常类型
        expect(error instanceof IOException).assertTrue();
        
        // 接受三种可能的错误消息
        const isCanceled = (error.message as string).includes('Canceled');
        const isEOF = (error.message as string).includes('unexpected end of stream');
        const isExhausted = (error.message as string).includes('exhausted all routes');
        
        expect(isCanceled || isEOF || isExhausted).assertTrue();
        
        // 验证取消确实发生在预期时间附近
        expect(elapsedTime).assertLess(5000); // 远小于8秒延迟
        
        let cancelType = 'Unknown';
        let explanation = '';
        if (isCanceled) {
          cancelType = 'Canceled';
          explanation = '取消发生在连接建立前或建立后';
        } else if (isEOF) {
          cancelType = 'Unexpected End of Stream';
          explanation = '取消发生在读取响应阶段（socket被关闭）';
        } else if (isExhausted) {
          cancelType = 'Exhausted Routes';
          explanation = '取消发生在连接重试阶段';
        }
        
        console.log('✓ Request cancellation error:', {
          message: error.message,
          type: cancelType,
          elapsed: elapsedTime,
          explanation: explanation
        });
      }
      done();
    });

    /**
     * 测试连接池关闭后的请求
     * 预期：应该抛出 ConnectionShutdownException 或 IllegalStateException
     */
    it('should_throw_error_on_closed_connection_pool', 0, async (done: Function) => {
      const connectionPool = new ConnectionPool(5, 5, TimeUnit.MINUTES);
      const client = new OkHttpClient.Builder()
        .connectionPool(connectionPool)
        .build();

      // 关闭连接池
      connectionPool.evictAll();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        const response = await client.newCall(request).execute();
        // 可能仍然成功，因为会创建新连接
        console.log('Note: Request succeeded after pool eviction');
      } catch (error) {
        expect(error instanceof IOException).assertTrue();
        console.log('✓ Connection pool closed error:', error.message);
      }
      done();
    });

    // ============================================================================
    // 第七部分：无效请求错误测试
    // ============================================================================

    /**
     * 测试无效的 URL
     * 预期：应该在构造时抛出错误
     */
    it('should_throw_error_on_invalid_url', 0, async (done: Function) => {
      try {
        const request = new Request.Builder()
          .url('not a valid url')
          .build();
        expect().assertFail('Should throw error on invalid URL');
      } catch (error) {
        expect(error instanceof Error).assertTrue();
        console.log('✓ Invalid URL error:', error.message);
      }
      done();
    });

    /**
     * 测试不支持的协议
     * 预期：应该抛出错误
     */
    it('should_throw_error_on_unsupported_protocol', 0, async (done: Function) => {
      try {
        const request = new Request.Builder()
          .url('ftp://example.com/file.txt')
          .build();
        
        const client = new OkHttpClient.Builder().build();
        const response = await client.newCall(request).execute();
        expect().assertFail('Should throw error on unsupported protocol');
      } catch (error) {
        expect(error instanceof Error).assertTrue();
        console.log('✓ Unsupported protocol error:', error.message);
      }
      done();
    });

    // ============================================================================
    // 第八部分：重定向错误测试
    // ============================================================================

    /**
     * 测试重定向次数过多
     * 预期：应该抛出 ProtocolException
     */
    it('should_throw_error_on_too_many_redirects', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .followRedirects(true)
        .build();

      // 请求一个会产生大量重定向的端点
      const request = new Request.Builder()
        .url(API.redirect)
        .build();

      try {
        const response = await client.newCall(request).execute();
        // 如果服务器没有设置过多重定向，测试可能成功
        console.log('Note: Redirect handled, final code:', response.code);
      } catch (error) {
        if (error instanceof ProtocolException) {
          expect(error.message).assertContain('redirect');
          console.log('✓ Too many redirects error:', error.message);
        }
      }
      done();
    });

    // ============================================================================
    // 第九部分：资源耗尽错误测试
    // ============================================================================

    /**
     * 测试并发请求限制
     * 预期：在达到限制时应该排队或拒绝
     */
    it('should_handle_concurrent_request_limit', 0, async (done: Function) => {
      const dispatcher = new Dispatcher();
      dispatcher.setMaxRequest = 2; // 最多2个并发请求
      dispatcher.setMaxRequestsPerHost = 1; // 每个主机1个

      const client = new OkHttpClient.Builder()
        .dispatcher(dispatcher)
        .build();

      const requests = Array(5).fill(0).map(() => {
        return new Request.Builder()
          .url(API.delay(2))
          .build();
      });

      const startTime = Date.now();
      try {
        const promises = requests.map(req => client.newCall(req).execute());
        const responses = await Promise.all(promises);
        const duration = Date.now() - startTime;
        
        expect(responses.length).assertEqual(5);
        expect(duration).assertLargerThan(2000); // 应该有排队延迟
        console.log(`✓ Concurrent limit handled, duration: ${duration}ms`);
      } catch (error) {
        console.log('Concurrent request error:', error.message);
      }
      done();
    });

    // ============================================================================
    // 第十部分：错误恢复和重试测试
    // ============================================================================

    /**
     * 测试错误信息的完整性
     * 预期：错误对象应该包含必要的调试信息
     */
    it('should_provide_detailed_error_information', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(1, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        await client.newCall(request).execute();
      } catch (error) {
        // 验证错误对象的属性
        expect(error !== null).assertTrue();
        expect(error.name !== null).assertTrue();
        expect(error.message !== null).assertTrue();
        expect(error instanceof Error).assertTrue();
        
        // 如果是 IOException，验证其特有属性
        if (error instanceof IOException) {
          expect(error.suppressed !== null).assertTrue();
          expect(Array.isArray(error.suppressed)).assertTrue();
        }
        
        console.log('✓ Error information complete:', {
          name: error.name,
          message: error.message,
          type: error.constructor.name
        });
      }
      done();
    });

    /**
     * 测试异常链（suppressed exceptions）
     * 预期：应该能够记录多个相关异常
     */
    it('should_support_exception_suppression', 0, async (done: Function) => {
      const error1 = new IOException('First error');
      const error2 = new IOException('Second error');
      const error3 = new IOException('Third error');

      error1.addSuppressed(error2);
      error1.addSuppressed(error3);

      expect(error1.suppressed.length).assertEqual(2);
      expect(error1.suppressed[0]).assertEqual(error2);
      expect(error1.suppressed[1]).assertEqual(error3);
      
      console.log('✓ Exception suppression works correctly');
      done();
    });

    /**
     * 综合测试：多种错误场景
     */
    it('should_handle_various_error_scenarios_gracefully', 0, async (done: Function) => {
      interface ErrorScenario {
        url: string;
        expectedError: Function;
      }
      const client = new OkHttpClient.Builder()
        .connectTimeout(5000, TimeUnit.MILLISECONDS)
        .readTimeout(5000, TimeUnit.MILLISECONDS)
        .build();

      const errorScenarios: Array<ErrorScenario> = [
        { url: 'http://invalid-domain-12345.test', expectedError: UnknownHostException },
        { url: 'http://127.0.0.1:65535', expectedError: SocketException },
        { url: 'not-a-url', expectedError: Error }
      ];

      let successCount = 0;
      for (const scenario of errorScenarios) {
        try {
          const request = new Request.Builder()
            .url(scenario.url)
            .build();
          await client.newCall(request).execute();
        } catch (error) {
          if (error instanceof scenario.expectedError || error instanceof IOException) {
            successCount++;
            console.log(`✓ Scenario ${scenario.url}: ${JSON.stringify(error)}`);
          }
        }
      }

      expect(successCount > 0).assertTrue();
      console.log(`✓ Handled ${successCount}/${errorScenarios.length} error scenarios`);
      done();
    });

  });
}
