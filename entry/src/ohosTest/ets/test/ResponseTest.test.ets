
import { describe, it, expect } from '@ohos/hypium';
import { Response, Request, HttpUrl, Headers, Protocol, CacheControl } from '@harmony-lib/okhttp';

// 辅助方法：创建基本的 Request 对象
function createTestRequest(url: string = 'https://example.com'): Request {
  const httpUrl: HttpUrl = HttpUrl.StringToHttpUrl(url);
  const headers: Headers = new Headers.Builder().build();
  return new Request(httpUrl, 'GET', headers, null, new Map());
}

// 辅助方法：创建基本的 Response
function createTestResponse(code: number = 200, message: string = 'OK'): Response {
  const request = createTestRequest();
  const headers: Headers = new Headers.Builder()
    .add('Content-Type', 'text/plain')
    .build();

  return new Response.Builder()
    .request(request)
    .protocol(Protocol.HTTP_1_1)
    .code(code)
    .message(message)
    .headers(headers)
    .build();
}

export default function ResponseTest() {
  describe('ResponseTest', () => {
    // 测试 Builder 构造函数 - 空构造
    it('should_create_empty_builder', 0, async (done: Function) => {
      const builder = new Response.Builder();
      expect(builder instanceof Response.Builder).assertTrue();
      done();
    });

    // 测试 Builder 构造函数 - 从现有 Response 创建
    it('should_create_builder_from_existing_response', 0, async (done: Function) => {
      const response = createTestResponse(200, 'OK');
      const builder = new Response.Builder(response);
      
      const newResponse = builder.build();
      expect(newResponse.code).assertEqual(200);
      expect(newResponse.message).assertEqual('OK');
      done();
    });

    // 测试 Builder.request()
    it('should_set_request_in_builder', 0, async (done: Function) => {
      const request = createTestRequest('https://test.com');
      const builder = new Response.Builder();
      
      builder.request(request);
      const response = builder
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build();
      
      expect(response.request === request).assertTrue();
      done();
    });

    // 测试 Builder.protocol()
    it('should_set_protocol_in_builder', 0, async (done: Function) => {
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_2)
        .code(200)
        .message('OK')
        .build();
      
      expect(response.protocol).assertEqual(Protocol.HTTP_2);
      done();
    });

    // 测试 Builder.code()
    it('should_set_code_in_builder', 0, async (done: Function) => {
      const response = createTestResponse(404, 'Not Found');
      expect(response.code).assertEqual(404);
      done();
    });

    // 测试 Builder.message()
    it('should_set_message_in_builder', 0, async (done: Function) => {
      const response = createTestResponse(500, 'Internal Server Error');
      expect(response.message).assertEqual('Internal Server Error');
      done();
    });

    // 测试 Builder.header()
    it('should_set_header_in_builder', 0, async (done: Function) => {
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('X-Custom-Header', 'custom-value')
        .build();
      
      expect(response.header('X-Custom-Header')).assertEqual('custom-value');
      done();
    });

    // 测试 Builder.addHeader()
    it('should_add_multiple_headers_with_same_name', 0, async (done: Function) => {
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .addHeader('Set-Cookie', 'cookie1=value1')
        .addHeader('Set-Cookie', 'cookie2=value2')
        .build();
      
      const cookies = response.headers.values('Set-Cookie');
      expect(cookies.length).assertEqual(2);
      done();
    });

    // 测试 Builder.removeHeader()
    it('should_remove_header_in_builder', 0, async (done: Function) => {
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('X-Test', 'value')
        .removeHeader('X-Test')
        .build();
      
      expect(response.header('X-Test')).assertEqual(null);
      done();
    });

    // 测试 Builder.headers()
    it('should_replace_all_headers_in_builder', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .add('Content-Length', '100')
        .build();
      
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .headers(headers)
        .build();
      
      expect(response.header('Content-Type')).assertEqual('application/json');
      expect(response.header('Content-Length')).assertEqual('100');
      done();
    });

    // 测试 Builder.build() - 缺少必需字段
    it('should_throw_error_when_building_without_request', 0, async (done: Function) => {
      try {
        new Response.Builder()
          .protocol(Protocol.HTTP_1_1)
          .code(200)
          .message('OK')
          .build();
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('request');
      }
      done();
    });

    it('should_throw_error_when_building_without_protocol', 0, async (done: Function) => {
      try {
        new Response.Builder()
          .request(createTestRequest())
          .code(200)
          .message('OK')
          .build();
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('protocol');
      }
      done();
    });

    it('should_throw_error_when_building_without_message', 0, async (done: Function) => {
      try {
        new Response.Builder()
          .request(createTestRequest())
          .protocol(Protocol.HTTP_1_1)
          .code(200)
          .build();
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('message');
      }
      done();
    });

    // 测试 isSuccessful getter
    it('should_return_true_for_successful_2xx_responses', 0, async (done: Function) => {
      expect(createTestResponse(200).isSuccessful).assertTrue();
      expect(createTestResponse(201).isSuccessful).assertTrue();
      expect(createTestResponse(204).isSuccessful).assertTrue();
      expect(createTestResponse(299).isSuccessful).assertTrue();
      done();
    });

    it('should_return_false_for_non_2xx_responses', 0, async (done: Function) => {
      expect(createTestResponse(199).isSuccessful).assertFalse();
      expect(createTestResponse(300).isSuccessful).assertFalse();
      expect(createTestResponse(404).isSuccessful).assertFalse();
      expect(createTestResponse(500).isSuccessful).assertFalse();
      done();
    });

    // 测试 isRedirect getter
    it('should_return_true_for_redirect_responses', 0, async (done: Function) => {
      expect(createTestResponse(300).isRedirect).assertTrue(); // MULT_CHOICE
      expect(createTestResponse(301).isRedirect).assertTrue(); // MOVED_PERM
      expect(createTestResponse(302).isRedirect).assertTrue(); // MOVED_TEMP
      expect(createTestResponse(303).isRedirect).assertTrue(); // SEE_OTHER
      expect(createTestResponse(307).isRedirect).assertTrue(); // TEMP_REDIRECT
      expect(createTestResponse(308).isRedirect).assertTrue(); // PERM_REDIRECT
      done();
    });

    it('should_return_false_for_non_redirect_responses', 0, async (done: Function) => {
      expect(createTestResponse(200).isRedirect).assertFalse();
      expect(createTestResponse(404).isRedirect).assertFalse();
      expect(createTestResponse(500).isRedirect).assertFalse();
      done();
    });

    // 测试 header() 方法
    it('should_return_header_value', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .build();
      
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .headers(headers)
        .build();
      
      expect(response.header('Content-Type')).assertEqual('application/json');
      done();
    });

    it('should_return_null_for_missing_header', 0, async (done: Function) => {
      const response = createTestResponse();
      expect(response.header('X-Missing-Header')).assertEqual(null);
      done();
    });

    it('should_return_default_value_for_missing_header', 0, async (done: Function) => {
      const response = createTestResponse();
      expect(response.header('X-Missing-Header', 'default')).assertEqual('default');
      done();
    });

    // 测试 newBuilder() 方法
    it('should_create_new_builder_from_response', 0, async (done: Function) => {
      const original = createTestResponse(200, 'OK');
      const modified = original.newBuilder()
        .code(201)
        .message('Created')
        .build();
      
      expect(modified.code).assertEqual(201);
      expect(modified.message).assertEqual('Created');
      expect(modified.request === original.request).assertTrue();
      done();
    });

    // 测试 toString() 方法
    it('should_return_string_representation', 0, async (done: Function) => {
      const response = createTestResponse(200, 'OK');
      const str = response.toString();
      
      expect(str).assertContain('Response');
      expect(str).assertContain('200');
      expect(str).assertContain('OK');
      expect(str).assertContain('http');
      done();
    });

    // 测试 networkResponse 和 cacheResponse
    it('should_set_network_response', 0, async (done: Function) => {
      const networkResp = createTestResponse(200, 'OK');
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(304)
        .message('Not Modified')
        .networkResponse(networkResp)
        .build();
      
      expect(response.networkResponse).assertEqual(networkResp);
      done();
    });

    it('should_set_cache_response', 0, async (done: Function) => {
      const cacheResp = createTestResponse(200, 'OK');
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .cacheResponse(cacheResp)
        .build();
      
      expect(response.cacheResponse).assertEqual(cacheResp);
      done();
    });

    // 测试 priorResponse
    it('should_set_prior_response', 0, async (done: Function) => {
      const priorResp = createTestResponse(301, 'Moved Permanently');
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .priorResponse(priorResp)
        .build();
      
      expect(response.priorResponse).assertEqual(priorResp);
      done();
    });

    // 测试时间戳
    it('should_set_sent_request_timestamp', 0, async (done: Function) => {
      const timestamp = Date.now();
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .sentRequestAtMillis(timestamp)
        .build();
      
      expect(response.sentRequestAtMillis).assertEqual(timestamp);
      done();
    });

    it('should_set_received_response_timestamp', 0, async (done: Function) => {
      const timestamp = Date.now();
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .receivedResponseAtMillis(timestamp)
        .build();
      
      expect(response.receivedResponseAtMillis).assertEqual(timestamp);
      done();
    });

    // 测试 challenges() 方法
    it('should_return_empty_list_for_non_auth_responses', 0, async (done: Function) => {
      const response = createTestResponse(200);
      const challenges = response.challenges();
      expect(challenges.length).assertEqual(0);
      done();
    });

    it('should_return_challenges_for_401_response', 0, async (done: Function) => {
      const response = createTestResponse(401, 'Unauthorized');
      const challenges = response.challenges();
      // Currently returns empty list as parsing is not implemented
      expect(challenges.length).assertEqual(0);
      done();
    });

    it('should_return_challenges_for_407_response', 0, async (done: Function) => {
      const response = createTestResponse(407, 'Proxy Authentication Required');
      const challenges = response.challenges();
      // Currently returns empty list as parsing is not implemented
      expect(challenges.length).assertEqual(0);
      done();
    });

    // 测试 cacheControl getter
    it('should_return_cache_control', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Cache-Control', 'max-age=3600')
        .build();
      
      const response = new Response.Builder()
        .request(createTestRequest())
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .headers(headers)
        .build();
      
      const cacheControl = response.cacheControl;
      expect(cacheControl instanceof CacheControl).assertTrue();
      done();
    });

    it('should_cache_cache_control_instance', 0, async (done: Function) => {
      const response = createTestResponse();
      const cacheControl1 = response.cacheControl;
      const cacheControl2 = response.cacheControl;
      
      // Should return same instance (cached)
      expect(cacheControl1).assertEqual(cacheControl2);
      done();
    });

    // 测试不同的 HTTP 状态码
    it('should_handle_informational_1xx_responses', 0, async (done: Function) => {
      const response = createTestResponse(100, 'Continue');
      expect(response.code).assertEqual(100);
      expect(response.isSuccessful).assertFalse();
      done();
    });

    it('should_handle_redirection_3xx_responses', 0, async (done: Function) => {
      const response = createTestResponse(302, 'Found');
      expect(response.code).assertEqual(302);
      expect(response.isSuccessful).assertFalse();
      expect(response.isRedirect).assertTrue();
      done();
    });

    it('should_handle_client_error_4xx_responses', 0, async (done: Function) => {
      const response = createTestResponse(404, 'Not Found');
      expect(response.code).assertEqual(404);
      expect(response.isSuccessful).assertFalse();
      expect(response.isRedirect).assertFalse();
      done();
    });

    it('should_handle_server_error_5xx_responses', 0, async (done: Function) => {
      const response = createTestResponse(500, 'Internal Server Error');
      expect(response.code).assertEqual(500);
      expect(response.isSuccessful).assertFalse();
      done();
    });

    // 集成测试 - 完整场景
    it('should_work_in_complete_success_scenario', 0, async (done: Function) => {
      const request = createTestRequest('https://api.example.com/users');
      const headers = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .add('Content-Length', '1234')
        .add('Cache-Control', 'max-age=3600')
        .build();
      
      const sentTime = Date.now() - 100;
      const receivedTime = Date.now();
      
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_2)
        .code(200)
        .message('OK')
        .headers(headers)
        .sentRequestAtMillis(sentTime)
        .receivedResponseAtMillis(receivedTime)
        .build();
      
      // 验证所有属性
      expect(response.code).assertEqual(200);
      expect(response.message).assertEqual('OK');
      expect(response.isSuccessful).assertTrue();
      expect(response.isRedirect).assertFalse();
      expect(response.protocol).assertEqual(Protocol.HTTP_2);
      expect(response.header('Content-Type')).assertEqual('application/json');
      expect(response.sentRequestAtMillis).assertEqual(sentTime);
      expect(response.receivedResponseAtMillis).assertEqual(receivedTime);
      
      done();
    });

    it('should_work_in_redirect_scenario', 0, async (done: Function) => {
      const originalRequest = createTestRequest('https://example.com/old');
      const priorResponse = createTestResponse(301, 'Moved Permanently');
      
      const newRequest = createTestRequest('https://example.com/new');
      const response = new Response.Builder()
        .request(newRequest)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .priorResponse(priorResponse)
        .build();
      
      expect(response.isSuccessful).assertTrue();
      expect(response.priorResponse).assertEqual(priorResponse);
      expect(response.priorResponse!.isRedirect).assertTrue();
      
      done();
    });

  });
}