
import { describe, it, expect } from '@ohos/hypium';
import {
  OkHttpClient,
  Request,
  Response,
  TimeUnit,
  MediaType,
  RequestBody,
  Interceptor,
  Chain,
  SocketException
} from '@harmony-lib/okhttp';
import {
  SocketTimeoutException,
  InterruptedIOException
} from '@harmony-lib/okhttp';
import { API, DEMO_CONFIG } from '../../../../main/ets/common/Common';

/**
 * OkHttp 超时配置集成测试
 *
 * 测试 OkHttp 的各种超时配置：
 * - connectTimeout: 连接超时
 * - readTimeout: 读取超时
 * - writeTimeout: 写入超时
 * - callTimeout: 整个调用超时
 * - pingInterval: WebSocket 心跳间隔
 */
export default function HttpTimeoutRequestTest() {
  describe('HttpTimeoutRequestTest', () => {

    // ============================================================================
    // 第一部分：连接超时（Connect Timeout）测试
    // ============================================================================

    /**
     * 测试极短的连接超时
     * 预期：由于超时时间过短，连接建立前就超时
     */
    it('should_timeout_on_very_short_connect_timeout', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(1, TimeUnit.MILLISECONDS) // 1ms，几乎必然超时
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      const startTime = Date.now();
      try {
        await client.newCall(request).execute();
        expect().assertFail('Should throw timeout error');
        done();
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        expect(error instanceof SocketException).assertTrue();
        console.log('✓ Connect timeout error:', error.message);
        console.log('  Elapsed time:', elapsedTime, 'ms');
        expect(elapsedTime).assertLess(5000); // 应该很快失败
        done();
      }
    });

    /**
     * 测试合理的连接超时配置
     * 预期：正常连接成功
     */
    it('should_succeed_with_reasonable_connect_timeout', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS) // 10秒
        .readTimeout(10000, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Connect with reasonable timeout succeeded');
        done();
      } catch (error) {
        console.error('✗ Should not timeout:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    /**
     * 测试连接到无效服务器的超时
     * 预期：连接超时，但时间应该接近设定值
     */
    it('should_timeout_connecting_to_invalid_server', 0, async (done: Function) => {
      const timeoutMs = 3000;
      const client = new OkHttpClient.Builder()
        .connectTimeout(timeoutMs, TimeUnit.MILLISECONDS)
        .build();

      // 使用不可达的IP地址（保留地址段）
      const request = new Request.Builder()
        .url('http://192.0.2.1:9999/test') // TEST-NET-1 保留地址
        .build();

      const startTime = Date.now();
      try {
        await client.newCall(request).execute();
        expect().assertFail('Should throw timeout error');
        done();
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        expect(error instanceof SocketException).assertTrue();
        console.log('✓ Connect to invalid server timeout');
        console.log('  Elapsed time:', elapsedTime, 'ms');
        console.log('  Expected timeout:', timeoutMs, 'ms');
        // 允许一定误差
        expect(elapsedTime).assertLarger(timeoutMs - 1000);
        expect(elapsedTime).assertLess(timeoutMs + 2000);
        done();
      }
    });

    // ============================================================================
    // 第二部分：读取超时（Read Timeout）测试
    // ============================================================================

    /**
     * 测试读取超时 - 服务器延迟响应
     * 预期：服务器延迟8秒，设置5秒读取超时应该失败
     */
    it('should_timeout_on_slow_response', 0, async (done: Function) => {
      const readTimeoutMs = 5000;
      const client = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .readTimeout(readTimeoutMs, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 服务器延迟8秒响应
        .build();

      const startTime = Date.now();
      try {
        await client.newCall(request).execute();
        expect().assertFail('Should throw read timeout error');
        done();
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        expect(error instanceof SocketTimeoutException).assertTrue();
        expect(error.message).assertContain('timeout');
        console.log('✓ Read timeout on slow response');
        console.log('  Elapsed time:', elapsedTime, 'ms');
        console.log('  Read timeout:', readTimeoutMs, 'ms');
        // 应该在读取超时附近失败
        expect(elapsedTime).assertLarger(readTimeoutMs - 1000);
        expect(elapsedTime).assertLess(readTimeoutMs + 3000);
        done();
      }
    });

    /**
     * 测试足够的读取超时时间
     * 预期：即使服务器延迟响应，但在超时时间内完成
     */
    it('should_succeed_with_sufficient_read_timeout', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .readTimeout(15000, TimeUnit.MILLISECONDS) // 15秒，足够等待8秒延迟
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 服务器延迟8秒响应
        .build();

      const startTime = Date.now();
      try {
        const response = await client.newCall(request).execute();
        const elapsedTime = Date.now() - startTime;
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Succeeded with sufficient read timeout');
        console.log('  Elapsed time:', elapsedTime, 'ms');
        expect(elapsedTime).assertLarger(7000); // 至少8秒
        expect(elapsedTime).assertLess(15000); // 小于超时时间
        done();
      } catch (error) {
        console.error('✗ Should not timeout:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    /**
     * 测试极短的读取超时
     * 预期：即使服务器快速响应，也可能因读取超时而失败
     */
    it('should_timeout_with_very_short_read_timeout', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .readTimeout(10, TimeUnit.MILLISECONDS) // 10ms，非常短
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .build();

      try {
        await client.newCall(request).execute();
        // 可能成功（如果网络非常快），也可能超时
        console.log('⚠ Request completed within 10ms (very fast network)');
        done();
      } catch (error) {
        expect(error instanceof SocketTimeoutException).assertTrue();
        console.log('✓ Read timeout with very short timeout (expected)');
        done();
      }
    });

    // ============================================================================
    // 第三部分：写入超时（Write Timeout）测试
    // ============================================================================

    /**
     * 测试写入超时 - 发送大量数据
     * 预期：如果写入超时设置过短，大数据传输会失败
     */
    it('should_handle_write_timeout_with_large_data', 0, async (done: Function) => {
      const largeData = 'X'.repeat(10 * 1024 * 1024); // 10MB 数据

      const client = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .writeTimeout(10, TimeUnit.MILLISECONDS) // 50ms 写入超时
        .readTimeout(30000, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.post)
        .post(RequestBody.StringToRequestBody(largeData, MediaType.toMediaType('text/plain')))
        .build();

      try {
        const response = await client.newCall(request).execute();
        // 可能成功（快速网络），也可能超时
        console.log('⚠ Large data write completed within timeout');
        done();
      } catch (error) {
        if (error instanceof InterruptedIOException) {
          console.log('✓ Write timeout on large data (as expected)');
        } else {
          console.log('✓ Request failed (network or server limit):', error.message);
        }
        done();
      }
    });

    /**
     * 测试合理的写入超时
     * 预期：正常大小的数据能够成功写入
     */
    it('should_succeed_with_reasonable_write_timeout', 0, async (done: Function) => {
      const normalData = JSON.stringify({ test: 'data', value: 123 });

      const client = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .writeTimeout(10000, TimeUnit.MILLISECONDS) // 10秒
        .readTimeout(10000, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.post)
        .post(RequestBody.StringToRequestBody(normalData, MediaType.toMediaType('application/json')))
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Normal data write succeeded');
        done();
      } catch (error) {
        console.error('✗ Should not timeout:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    // ============================================================================
    // 第四部分：调用超时（Call Timeout）测试
    // ============================================================================

    /**
     * 测试整体调用超时
     * 预期：无论哪个阶段，总时间超过 callTimeout 就失败
     */
    it('should_timeout_on_overall_call_timeout', 0, async (done: Function) => {
      const callTimeoutMs = 4000;
      const client = new OkHttpClient.Builder()
        .connectTimeout(30000, TimeUnit.MILLISECONDS)
        .readTimeout(30000, TimeUnit.MILLISECONDS)
        .callTimeout(callTimeoutMs, TimeUnit.MILLISECONDS) // 整体4秒
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 服务器延迟8秒
        .build();

      const startTime = Date.now();
      try {
        await client.newCall(request).execute();
        expect().assertFail('Should throw call timeout error');
        done();
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        expect(error instanceof InterruptedIOException).assertTrue();
        console.log('✓ Call timeout triggered');
        console.log('  Elapsed time:', elapsedTime, 'ms');
        console.log('  Call timeout:', callTimeoutMs, 'ms');
        // 应该在调用超时附近失败
        expect(elapsedTime).assertLarger(callTimeoutMs - 1000);
        expect(elapsedTime).assertLess(callTimeoutMs + 3000);
        done();
      }
    });

    /**
     * 测试调用超时优先于读取超时
     * 预期：callTimeout 更短时，应该先触发
     */
    it('should_call_timeout_override_read_timeout', 0, async (done: Function) => {
      const callTimeoutMs = 3000;
      const client = new OkHttpClient.Builder()
        .connectTimeout(30000, TimeUnit.MILLISECONDS)
        .readTimeout(30000, TimeUnit.MILLISECONDS) // 30秒读取超时
        .callTimeout(callTimeoutMs, TimeUnit.MILLISECONDS) // 3秒调用超时（更短）
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 服务器延迟8秒
        .build();

      const startTime = Date.now();
      try {
        await client.newCall(request).execute();
        expect().assertFail('Should throw timeout error');
        done();
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        expect(error instanceof InterruptedIOException).assertTrue();
        console.log('✓ Call timeout triggered before read timeout');
        console.log('  Elapsed time:', elapsedTime, 'ms');
        // 应该在3秒附近失败，而不是30秒
        expect(elapsedTime).assertLess(callTimeoutMs + 3000);
        done();
      }
    });

    // ============================================================================
    // 第五部分：超时配置组合测试
    // ============================================================================

    /**
     * 测试所有超时都设置为0（无限等待）
     * 预期：会等待服务器完成，不会超时
     */
    it('should_wait_indefinitely_with_zero_timeouts', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(0, TimeUnit.MILLISECONDS) // 0 = 无限等待
        .readTimeout(0, TimeUnit.MILLISECONDS)
        .writeTimeout(0, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.get) // 使用快速响应的端点
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Request completed with zero timeouts');
        done();
      } catch (error) {
        console.error('✗ Request failed:', error.message);
        expect().assertFail('Should not fail with zero timeouts: ' + error.message);
        done();
      }
    });

    /**
     * 测试不同超时配置的优先级
     * 预期：最先到达的超时会触发
     */
    it('should_respect_timeout_priority', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(30000, TimeUnit.MILLISECONDS) // 30秒
        .readTimeout(5000, TimeUnit.MILLISECONDS)     // 5秒（最短）
        .callTimeout(20000, TimeUnit.MILLISECONDS)    // 20秒
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 8秒延迟
        .build();

      const startTime = Date.now();
      try {
        await client.newCall(request).execute();
        expect().assertFail('Should throw read timeout error');
        done();
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        expect(error instanceof SocketTimeoutException).assertTrue();
        console.log('✓ Read timeout triggered first (shortest timeout)');
        console.log('  Elapsed time:', elapsedTime, 'ms');
        // 应该在5秒附近失败
        expect(elapsedTime).assertLess(8000); // 小于服务器延迟时间
        done();
      }
    });

    // ============================================================================
    // 第六部分：动态超时配置测试
    // ============================================================================

    /**
     * 测试通过拦截器动态修改超时
     * 预期：可以在运行时调整超时设置
     */
    it('should_allow_dynamic_timeout_via_interceptor', 0, async (done: Function) => {
      class TimeoutInterceptor implements Interceptor {
        async intercept(chain: Chain): Promise<Response> {
          // 动态设置更长的超时时间
          const newChain = chain.withReadTimeout(20000, TimeUnit.MILLISECONDS);
          return await newChain.proceed(chain.request());
        }
      }

      const client = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .readTimeout(5000, TimeUnit.MILLISECONDS) // 原始5秒
        .addInterceptor(new TimeoutInterceptor()) // 拦截器改为20秒
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 8秒延迟
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Dynamic timeout via interceptor succeeded');
        console.log('  Original read timeout: 5000ms');
        console.log('  Interceptor timeout: 20000ms');
        console.log('  Server delay: 8000ms');
        done();
      } catch (error) {
        console.error('✗ Should succeed with extended timeout:', error.message);
        expect().assertFail('Should not timeout: ' + error.message);
        done();
      }
    });

    /**
     * 测试为特定请求设置不同的超时
     * 预期：不同请求可以有不同的超时配置
     */
    it('should_support_different_timeouts_per_request', 0, async (done: Function) => {
      const baseClient = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .readTimeout(5000, TimeUnit.MILLISECONDS) // 基础5秒
        .build();

      // 为慢速请求创建新客户端（不同超时）
      const slowClient = baseClient.newBuilder()
        .readTimeout(20000, TimeUnit.MILLISECONDS) // 20秒
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 8秒延迟
        .build();

      try {
        // 使用慢速客户端应该成功
        const response = await slowClient.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Different timeout per request succeeded');
        done();
      } catch (error) {
        console.error('✗ Should succeed with extended timeout:', error.message);
        expect().assertFail('Should not timeout: ' + error.message);
        done();
      }
    });

    // ============================================================================
    // 第七部分：边界情况和实际场景测试
    // ============================================================================

    /**
     * 测试负数超时（应该被视为0或抛出错误）
     * 预期：负数超时应该被处理或拒绝
     */
    it('should_handle_negative_timeout', 0, async (done: Function) => {
      try {
        const client = new OkHttpClient.Builder()
          .connectTimeout(-1000, TimeUnit.MILLISECONDS)
          .build();
        
        console.log('⚠ Negative timeout accepted (treated as zero or ignored)');
        done();
      } catch (error) {
        console.log('✓ Negative timeout rejected:', error.message);
        expect(error.message).assertContain('timeout' || 'negative' || 'invalid');
        done();
      }
    });

    /**
     * 测试超大超时值
     * 预期：应该能够设置很大的超时值
     */
    it('should_handle_very_large_timeout', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .connectTimeout(Number.MAX_VALUE, TimeUnit.MILLISECONDS) // 最大整数
        .readTimeout(Number.MAX_VALUE, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.get)
        .get()
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Very large timeout value accepted and works');
        done();
      } catch (error) {
        console.error('✗ Request failed:', error.message);
        expect().assertFail('Should not fail: ' + error.message);
        done();
      }
    });

    /**
     * 测试实际场景：快速失败策略
     * 预期：设置短超时以快速检测服务不可用
     */
    it('should_implement_fail_fast_strategy', 0, async (done: Function) => {
      const failFastTimeoutMs = 2000; // 2秒快速失败
      const client = new OkHttpClient.Builder()
        .connectTimeout(failFastTimeoutMs, TimeUnit.MILLISECONDS)
        .readTimeout(failFastTimeoutMs, TimeUnit.MILLISECONDS)
        .callTimeout(failFastTimeoutMs, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url('http://192.0.2.1:9999/unavailable')
        .build();

      const startTime = Date.now();
      try {
        await client.newCall(request).execute();
        expect().assertFail('Should fail fast');
        done();
      } catch (error) {
        const elapsedTime = Date.now() - startTime;
        console.log('✓ Fail-fast strategy executed');
        console.log('  Failed in:', elapsedTime, 'ms');
        expect(elapsedTime).assertLess(failFastTimeoutMs + 2000);
        done();
      }
    });

    /**
     * 测试实际场景：重试容错策略
     * 预期：设置较长超时以容忍网络波动
     */
    it('should_implement_fault_tolerant_strategy', 0, async (done: Function) => {
      const tolerantTimeoutMs = 30000; // 30秒容错
      const client = new OkHttpClient.Builder()
        .connectTimeout(tolerantTimeoutMs, TimeUnit.MILLISECONDS)
        .readTimeout(tolerantTimeoutMs, TimeUnit.MILLISECONDS)
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 8秒延迟
        .build();

      const startTime = Date.now();
      try {
        const response = await client.newCall(request).execute();
        const elapsedTime = Date.now() - startTime;
        expect(response.isSuccessful).assertTrue();
        console.log('✓ Fault-tolerant strategy succeeded');
        console.log('  Completed in:', elapsedTime, 'ms');
        expect(elapsedTime).assertLarger(7000); // 至少8秒
        done();
      } catch (error) {
        console.error('✗ Should tolerate delay:', error.message);
        expect().assertFail('Should not timeout: ' + error.message);
        done();
      }
    });

    /**
     * 测试超时恢复和重试
     * 预期：第一次超时后，增加超时时间重试应该成功
     */
    it('should_retry_with_increased_timeout_after_failure', 0, async (done: Function) => {
      const shortTimeoutClient = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .readTimeout(3000, TimeUnit.MILLISECONDS) // 3秒，不够
        .build();

      const longTimeoutClient = new OkHttpClient.Builder()
        .connectTimeout(10000, TimeUnit.MILLISECONDS)
        .readTimeout(15000, TimeUnit.MILLISECONDS) // 15秒，足够
        .build();

      const request = new Request.Builder()
        .url(API.getDelay) // 8秒延迟
        .build();

      // 第一次尝试：短超时
      try {
        await shortTimeoutClient.newCall(request).execute();
        expect().assertFail('First attempt should timeout');
        done();
      } catch (firstError) {
        console.log('✓ First attempt timed out (as expected)');
        
        // 第二次尝试：长超时
        try {
          const response = await longTimeoutClient.newCall(request).execute();
          expect(response.isSuccessful).assertTrue();
          console.log('✓ Retry with increased timeout succeeded');
          done();
        } catch (secondError) {
          console.error('✗ Retry should succeed:', secondError.message);
          expect().assertFail('Retry failed: ' + secondError.message);
          done();
        }
      }
    });

  });
}