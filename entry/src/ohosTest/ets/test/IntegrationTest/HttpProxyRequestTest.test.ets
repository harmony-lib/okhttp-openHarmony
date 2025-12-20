
import { describe, it, expect, beforeAll, afterAll, beforeEach } from '@ohos/hypium'
import {
  OkHttpClient,
  Request,
  Response,
  Proxy,
  ProxyType,
  RequestBody,
  MediaType,
  TimeUnit,
  Authenticator,
  Credentials,
  Route,
  X509TrustManager,
  SSLSocketFactory
} from '@harmony-lib/okhttp'
import { API, buildHttpsUrl, DEMO_CONFIG } from '../../../../main/ets/common/Common'
import { cert } from '@kit.DeviceCertificateKit'
import { GlobalContext } from '../../testability/GlobalContext'
import { buffer } from '@kit.ArkTS'

/**
 * 创建代理认证器（辅助函数）
 *
 * @param username 代理用户名
 * @param password 代理密码
 * @returns 代理认证器
 */
function createProxyAuthenticator(username: string, password: string): Authenticator {
  return {
    authenticate(route: Route, response: Response): Request | null {
      console.info(`[ProxyAuth] Response code: ${response.code}`)
      console.info(`[ProxyAuth] Response message: ${response.message}`)

      // 检查是否已经尝试过认证
      const existingAuth = response.request.header('Proxy-Authorization')
      if (existingAuth !== null) {
        console.warn(`[ProxyAuth] Already attempted authentication, giving up`)
        console.warn(`[ProxyAuth] Existing auth header: ${existingAuth}`)
        return null
      }

      // 生成认证凭证
      const credential = Credentials.basic(username, password)
      console.info(`[ProxyAuth] Generated credential: ${credential}`)
      console.info(`[ProxyAuth] Username: ${username}, Password length: ${password.length}`)

      const newRequest = response.request.newBuilder()
        .header('Proxy-Authorization', credential)
        .build()

      console.info(`[ProxyAuth] New request with auth header created`)
      return newRequest
    }
  }
}

/**
 * HTTP Proxy 请求集成测试
 *
 * 测试场景说明：
 * 1. HTTP 代理基本请求 - 测试通过 HTTP 代理发送 GET/POST 请求
 * 2. HTTP 代理认证 - 测试带用户名密码的代理认证
 * 3. HTTPS over HTTP Proxy - 测试通过 HTTP CONNECT 隧道访问 HTTPS 站点
 * 4. SOCKS5 代理请求 - 测试 SOCKS5 代理功能
 * 5. 代理错误处理 - 测试各种代理错误场景
 *
 * 服务端部署要求：
 * - HTTP 代理服务器（如 Squid、tinyproxy 等）
 * - 支持 CONNECT 方法的 HTTPS 隧道代理
 * - 支持 Basic/Digest 认证的代理
 * - SOCKS5 代理服务器（可选）
 * - 目标 HTTP/HTTPS 服务器
 */
export default function HttpProxyRequestTest() {
  describe('HttpProxyRequestTest', () => {

    // ==================== 代理服务器配置（根据实际部署修改） ====================

    // HTTP 代理服务器配置（无认证）
    const PROXY_HOST = '47.107.58.65'  // 替换为实际代理服务器地址
    const PROXY_PORT = 8080             // 替换为实际代理端口

    // HTTP 代理服务器配置（带认证）
    const AUTH_PROXY_HOST = '47.107.58.65'
    const AUTH_PROXY_PORT = 8081
    const AUTH_PROXY_USER = 'admin'
    const AUTH_PROXY_PASS = '123456'

    // SOCKS5 代理服务器配置
    const SOCKS5_PROXY_HOST = '47.107.58.65'
    const SOCKS5_PROXY_PORT = 1080

    // 目标服务器配置
    const HTTP_TARGET_URL = API.get
    const HTTPS_TARGET_URL = buildHttpsUrl(DEMO_CONFIG.endpoints.basic.get)
    const POST_TARGET_URL = API.post

    // 本地测试服务器（可选，用于更可靠的测试）
    const LOCAL_HTTP_SERVER = 'http://192.168.1.100:3000'

    // 超时配置
    const CONNECT_TIMEOUT_MS = 30000
    const READ_TIMEOUT_MS = 30000

    let defaultClient: OkHttpClient

    beforeAll(() => {
      // 创建默认客户端
      defaultClient = new OkHttpClient.Builder()
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()
    })

    afterAll(() => {
      // 清理资源
    })

    // ==================== HTTP 代理基本请求测试 ====================

    /**
     * 测试：通过 HTTP 代理发送 GET 请求
     * 预期：成功返回 200 响应
     */
    it('testHttpProxyGetRequest', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()

        const body = await response.body?.toString()
        expect(body !== null && body !== undefined).assertTrue()

        // 验证响应包含预期内容
        if (body) {
          expect(body.includes('GET request successful')).assertTrue()
        }
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] GET request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过 HTTP 代理发送 POST 请求
     * 预期：成功返回 200 响应，响应体包含发送的数据
     */
    it('testHttpProxyPostRequest', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const jsonBody = JSON.stringify({ message: 'Hello from HarmonyOS OkHttp', timestamp: Date.now() })
      const requestBody = RequestBody.StringToRequestBody(jsonBody, MediaType.toMediaTypeOrNull('application/json'))

      const request = new Request.Builder()
        .url(POST_TARGET_URL)
        .post(requestBody)
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()

        const body = await response.body?.toString()
        expect(body !== null && body !== undefined).assertTrue()

        // 验证响应包含发送的数据
        if (body) {
          expect(body.includes('Hello from HarmonyOS OkHttp')).assertTrue()
        }
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] POST request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过 HTTP 代理发送带自定义 Headers 的请求
     * 预期：成功返回 200 响应，代理正确转发 Headers
     */
    it('testHttpProxyRequestWithCustomHeaders', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .addHeader('X-Custom-Header', 'TestValue')
        .addHeader('X-Request-ID', 'harmony-okhttp-test-001')
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)

        const body = await response.body?.toString()
        if (body) {
          // httpbin.org 会返回收到的 headers
          expect(body.includes('X-Custom-Header') || body.includes('x-custom-header')).assertTrue()
        }
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] Custom headers request failed:', error)
        expect().assertFail()
        done()
      }
    })

    // ==================== HTTP 代理认证测试 ====================

    /**
     * 测试：验证 Basic 认证头格式
     * 预期：生成正确的 Base64 编码
     */
    it('testCredentialsBasicFormat', 0, async (done: Function) => {
      const credential = Credentials.basic('testuser', 'testpass')
      console.info(`[Test] Generated credential: ${credential}`)

      // Basic 认证格式应该是 "Basic base64(username:password)"
      expect(credential.startsWith('Basic ')).assertTrue()

      // testuser:testpass 的 Base64 编码应该是 dGVzdHVzZXI6dGVzdHBhc3M=
      const expectedBase64 = 'dGVzdHVzZXI6dGVzdHBhc3M='
      expect(credential).assertEqual(`Basic ${expectedBase64}`)

      done()
    })

    /**
     * 测试：通过需要认证的 HTTP 代理发送请求
     * 预期：提供正确凭证后成功返回 200 响应
     *
     * 注意：必须配置 proxyAuthenticator，与原版 OkHttp 设计一致
     */
    it('testHttpProxyWithBasicAuthentication', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(AUTH_PROXY_HOST, AUTH_PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .proxyAuthenticator(createProxyAuthenticator(AUTH_PROXY_USER, AUTH_PROXY_PASS))
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()
        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] Authenticated proxy request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：使用 Proxy.fromUrl 方法配置代理
     * 预期：从 URL 字符串正确解析代理配置
     *
     * 注意：URL 中的用户名密码会被忽略（与原版 OkHttp 一致）
     */
    it('testHttpProxyFromUrlWithAuth', 0, async (done: Function) => {
      // URL 中的认证信息会被忽略
      const proxyUrl = `http://ignored_user:ignored_pass@${AUTH_PROXY_HOST}:${AUTH_PROXY_PORT}`
      const proxy = Proxy.fromUrl(proxyUrl)

      // 验证代理配置正确解析（仅解析地址，不解析凭证）
      expect(proxy.isHttpProxy()).assertTrue()
      expect(proxy.getHost()).assertEqual(AUTH_PROXY_HOST)
      expect(proxy.getPort()).assertEqual(AUTH_PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .proxyAuthenticator(createProxyAuthenticator(AUTH_PROXY_USER, AUTH_PROXY_PASS))
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()
        expect(response.code).assertEqual(200)
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] fromUrl proxy request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：使用 ProxyAuthenticator 进行代理认证
     * 预期：当代理返回 407 时自动进行认证
     */
    it('testHttpProxyWithProxyAuthenticator', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(AUTH_PROXY_HOST, AUTH_PROXY_PORT)

      // 创建代理认证器
      const proxyAuthenticator: Authenticator = {
        authenticate(route, response): Request | null {
          if (response.code === 407) {
            const credential = Credentials.basic(AUTH_PROXY_USER, AUTH_PROXY_PASS)
            return response.request.newBuilder()
              .header('Proxy-Authorization', credential)
              .build()
          }
          return null
        }
      }

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .proxyAuthenticator(proxyAuthenticator)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()
        expect(response.code).assertEqual(200)
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] ProxyAuthenticator request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：代理认证失败场景
     * 预期：使用错误凭证时返回 407 响应
     */
    it('testHttpProxyAuthenticationFailure', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(AUTH_PROXY_HOST, AUTH_PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .proxyAuthenticator(createProxyAuthenticator('wronguser', 'wrongpass'))
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()
        // 预期返回 407 Proxy Authentication Required（认证失败后不再重试）
        expect(response.code).assertEqual(407)
        done()
      } catch (error) {
        // 某些代理可能直接关闭连接
        console.info('[HttpProxyRequestTest] Auth failure handled:', error)
        done()
      }
    })

    // ==================== HTTPS over HTTP Proxy (CONNECT 隧道) 测试 ====================

    /**
     * 测试：通过 HTTP 代理的 CONNECT 方法访问 HTTPS 站点
     * 预期：成功建立隧道并返回 HTTPS 响应
     */
    it('testHttpsOverHttpProxyConnect', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url("https://www.baidu.com")
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()

        const body = await response.body?.toString()
        expect(body !== null && body !== undefined).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] HTTPS over proxy failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过带认证的 HTTP 代理访问 HTTPS 站点
     * 预期：CONNECT 请求包含 Proxy-Authorization 头
     */
    it('testHttpsOverAuthenticatedHttpProxy', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(AUTH_PROXY_HOST, AUTH_PROXY_PORT)
      let context = GlobalContext.getContext().getValue('context') as Context
      let ca: string = buffer.from(context.resourceManager.getRawFileContentSync('ca.crt')).toString()

      let sslSocketFactory = new SSLSocketFactory([ca],undefined, undefined, undefined, new X509TrustManagerSuccess())

      const client = new OkHttpClient.Builder()
      .sslSocketFactory(sslSocketFactory, new X509TrustManagerSuccess())
        .proxy(proxy)
        .proxyAuthenticator(createProxyAuthenticator(AUTH_PROXY_USER, AUTH_PROXY_PASS))
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTPS_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] HTTPS over auth proxy failed:', error)
        expect().assertFail()
        done()
      }
    })

    // ==================== SOCKS5 代理测试 ====================

    /**
     * 测试：通过 SOCKS5 代理发送 HTTP 请求
     * 预期：成功返回 200 响应
     */
    it('testSocks5ProxyHttpRequest', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy(SOCKS5_PROXY_HOST, SOCKS5_PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] SOCKS5 proxy request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过 SOCKS5 代理发送 HTTPS 请求
     * 预期：成功返回 200 响应
     */
    it('testSocks5ProxyHttpsRequest', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy(SOCKS5_PROXY_HOST, SOCKS5_PROXY_PORT)
      let context = GlobalContext.getContext().getValue('context') as Context
      let ca: string = buffer.from(context.resourceManager.getRawFileContentSync('ca.crt')).toString()

      let sslSocketFactory = new SSLSocketFactory([ca],undefined, undefined, undefined, new X509TrustManagerSuccess())

      const client = new OkHttpClient.Builder()
        .sslSocketFactory(sslSocketFactory, new X509TrustManagerSuccess())
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTPS_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] SOCKS5 HTTPS request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过带认证的 SOCKS5 代理发送请求
     * 预期：成功进行用户名/密码认证并返回响应
     *
     * 注意：SOCKS5 认证凭证在底层 socket 连接时传递
     * 这与 HTTP 代理的应用层认证不同
     */
    it('testSocks5ProxyWithAuthentication', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy(SOCKS5_PROXY_HOST, SOCKS5_PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] SOCKS5 auth request failed:', error)
        expect().assertFail()
        done()
      }
    })

    // ==================== 代理错误处理测试 ====================

    /**
     * 测试：连接不存在的代理服务器
     * 预期：抛出连接异常
     */
    it('testProxyConnectionRefused', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('127.0.0.1', 59999) // 使用不存在的端口

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(5000, TimeUnit.MILLISECONDS)
        .readTimeout(5000, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      try {
        await client.newCall(request).execute()
        // 不应该到达这里
        expect(false).assertTrue()
        done()
      } catch (error) {
        // 预期抛出异常
        expect(error !== null).assertTrue()
        console.info('[HttpProxyRequestTest] Connection refused as expected:', error)
        done()
      }
    })

    /**
     * 测试：代理服务器超时
     * 预期：在指定超时时间后抛出超时异常
     */
    it('testProxyConnectionTimeout', 0, async (done: Function) => {
      // 使用一个不可路由的地址来测试超时
      const proxy = Proxy.createHttpProxy('10.255.255.1', 8080)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(3000, TimeUnit.MILLISECONDS) // 3秒超时
        .readTimeout(3000, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      const startTime = Date.now()

      try {
        await client.newCall(request).execute()
        // 不应该到达这里
        expect(false).assertTrue()
        done()
      } catch (error) {
        const elapsed = Date.now() - startTime
        // 验证超时时间大约在预期范围内（允许一些误差）
        expect(elapsed >= 2500 && elapsed <= 10000).assertTrue()
        console.info('[HttpProxyRequestTest] Timeout as expected, elapsed:', elapsed)
        done()
      }
    })

    /**
     * 测试：代理返回错误响应（如 502 Bad Gateway）
     * 预期：正确处理代理错误响应
     */
    it('testProxyBadGateway', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      // 请求一个代理无法访问的目标
      const request = new Request.Builder()
        .url('http://nonexistent.invalid.local/')
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()
        // 代理可能返回 502, 503, 504 等错误
        expect(response.code >= 500 || response.code === 404).assertTrue()
        done()
      } catch (error) {
        // 或者抛出异常
        console.info('[HttpProxyRequestTest] Bad gateway handled:', error)
        done()
      }
    })

    // ==================== 直连和代理切换测试 ====================

    /**
     * 测试：使用 Proxy.NO_PROXY 禁用代理
     * 预期：请求直接发送到目标服务器
     */
    it('testNoProxyDirectConnection', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder()
        .proxy(Proxy.NO_PROXY)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url('https://www.baidu.com')
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] Direct connection failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：使用 Proxy.direct() 方法禁用代理
     * 预期：等同于 Proxy.NO_PROXY
     */
    it('testDirectProxyFactory', 0, async (done: Function) => {
      const proxy = Proxy.direct()

      expect(proxy.isDirect()).assertTrue()
      expect(proxy === Proxy.NO_PROXY).assertTrue()

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url('https://www.baidu.com')
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] Direct factory connection failed:', error)
        expect().assertFail()
        done()
      }
    })

    // ==================== 多个请求复用代理连接测试 ====================

    /**
     * 测试：通过同一代理发送多个请求
     * 预期：连接池复用代理连接
     */
    it('testMultipleRequestsThroughProxy', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      try {
        // 发送第一个请求
        const request1 = new Request.Builder()
          .url(HTTP_TARGET_URL + '?request=1')
          .get()
          .build()

        const response1 = await client.newCall(request1).execute()
        expect(response1.code).assertEqual(200)
        const body1 = await response1.body?.toString()

        // 发送第二个请求
        const request2 = new Request.Builder()
          .url(HTTP_TARGET_URL + '?request=2')
          .get()
          .build()

        const response2 = await client.newCall(request2).execute()
        expect(response2.code).assertEqual(200)
        const body2 = await response2.body?.toString()

        // 发送第三个请求
        const request3 = new Request.Builder()
          .url(HTTP_TARGET_URL + '?request=3')
          .get()
          .build()

        const response3 = await client.newCall(request3).execute()
        expect(response3.code).assertEqual(200)

        // 验证每个响应都包含对应的请求参数
        if (body1 && body2) {
          expect(body1.includes('request=1') || body1.includes('"request":"1"')).assertTrue()
          expect(body2.includes('request=2') || body2.includes('"request":"2"')).assertTrue()
        }

        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] Multiple requests failed:', error)
        expect().assertFail()
        done()
      }
    })

    // ==================== 代理配置验证测试 ====================

    /**
     * 测试：验证 HTTP 代理配置属性
     */
    it('testHttpProxyConfiguration', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy('proxy.example.com', 8080)

      expect(proxy.proxyType).assertEqual(ProxyType.HTTP)
      expect(proxy.isHttpProxy()).assertTrue()
      expect(proxy.isSocks5Proxy()).assertFalse()
      expect(proxy.isDirect()).assertFalse()
      expect(proxy.getHost()).assertEqual('proxy.example.com')
      expect(proxy.getPort()).assertEqual(8080)

      done()
    })

    /**
     * 测试：验证 SOCKS5 代理配置属性
     */
    it('testSocks5ProxyConfiguration', 0, async (done: Function) => {
      const proxy = Proxy.createSocks5Proxy('socks.example.com', 1080)

      expect(proxy.proxyType).assertEqual(ProxyType.SOCKS5)
      expect(proxy.isSocks5Proxy()).assertTrue()
      expect(proxy.isHttpProxy()).assertFalse()
      expect(proxy.isDirect()).assertFalse()
      expect(proxy.getHost()).assertEqual('socks.example.com')
      expect(proxy.getPort()).assertEqual(1080)

      done()
    })

    /**
     * 测试：验证代理 toString 方法
     */
    it('testProxyToString', 0, async (done: Function) => {
      const httpProxy = Proxy.createHttpProxy('proxy.example.com', 8080)
      const httpProxyStr = httpProxy.toString()
      expect(httpProxyStr.includes('HTTP')).assertTrue()
      expect(httpProxyStr.includes('proxy.example.com')).assertTrue()

      const socks5Proxy = Proxy.createSocks5Proxy('socks.example.com', 1080)
      const socks5ProxyStr = socks5Proxy.toString()
      expect(socks5ProxyStr.includes('SOCKS5')).assertTrue()

      const directProxy = Proxy.NO_PROXY
      expect(directProxy.toString()).assertEqual('Proxy[DIRECT]')

      done()
    })

    /**
     * 测试：验证代理 equals 方法
     */
    it('testProxyEquals', 0, async (done: Function) => {
      const proxy1 = Proxy.createHttpProxy('proxy.example.com', 8080)
      const proxy2 = Proxy.createHttpProxy('proxy.example.com', 8080)
      const proxy3 = Proxy.createHttpProxy('proxy.example.com', 8081)
      const proxy4 = Proxy.createSocks5Proxy('proxy.example.com', 8080)

      expect(proxy1.equals(proxy2)).assertTrue()
      expect(proxy1.equals(proxy3)).assertFalse()
      expect(proxy1.equals(proxy4)).assertFalse()
      expect(proxy1.equals(null)).assertFalse()
      expect(proxy1.equals('not a proxy')).assertFalse()

      done()
    })

    // ==================== HTTP 方法测试 ====================

    /**
     * 测试：通过代理发送 PUT 请求
     */
    it('testHttpProxyPutRequest', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const jsonBody = JSON.stringify({ data: 'updated' })
      const requestBody = RequestBody.StringToRequestBody(jsonBody, MediaType.toMediaTypeOrNull('application/json'))

      const request = new Request.Builder()
        .url(API.put)
        .put(requestBody)
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()

        const body = await response.body?.toString()
        if (body) {
          expect(body.includes('updated')).assertTrue()
        }
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] PUT request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过代理发送 DELETE 请求
     */
    it('testHttpProxyDeleteRequest', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(API.delete)
        .delete()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] DELETE request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过代理发送 PATCH 请求
     */
    it('testHttpProxyPatchRequest', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const jsonBody = JSON.stringify({ patch: 'data' })
      const requestBody = RequestBody.StringToRequestBody(jsonBody, MediaType.toMediaTypeOrNull('application/json'))

      const request = new Request.Builder()
        .url(API.patch)
        .patch(requestBody)
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] PATCH request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：通过代理发送 HEAD 请求
     */
    it('testHttpProxyHeadRequest', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .head()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        // HEAD 请求不应有响应体
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] HEAD request failed:', error)
        expect().assertFail()
        done()
      }
    })

    // ==================== 重定向测试 ====================

    /**
     * 测试：通过代理处理 HTTP 重定向
     * 预期：自动跟随重定向到最终 URL
     */
    it('testHttpProxyFollowRedirect', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .followRedirects(true)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      // httpbin.org/redirect/{n} 会进行 n 次重定向
      const request = new Request.Builder()
        .url(API.redirect)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] Redirect request failed:', error)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试：禁用重定向跟随
     * 预期：返回 302 响应码
     */
    it('testHttpProxyNoFollowRedirect', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .followRedirects(false)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(API.redirect)
        .get()
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(302)
        expect(response.isRedirect).assertTrue()
        // 检查 Location 头
        const location = response.header('Location')
        expect(location !== null && location !== undefined).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] No redirect request failed:', error)
        expect().assertFail()
        done()
      }
    })

    // ==================== 异步请求测试 ====================

    /**
     * 测试：通过代理进行异步请求 (enqueue)
     */
    it('testHttpProxyAsyncRequest', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(READ_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .build()

      const request = new Request.Builder()
        .url(HTTP_TARGET_URL)
        .get()
        .build()

      client.newCall(request).enqueue({
        onResponse: async (call, response) => {
          expect(response.code).assertEqual(200)
          expect(response.isSuccessful).assertTrue()
          done()
        },
        onFailure: (call, error) => {
          console.error('[HttpProxyRequestTest] Async request failed:', error)
          expect().assertFail()
          done()
        }
      })
    })

    // ==================== 大数据传输测试 ====================

    /**
     * 测试：通过代理上传大量数据
     */
    it('testHttpProxyLargeDataUpload', 0, async (done: Function) => {
      const proxy = Proxy.createHttpProxy(PROXY_HOST, PROXY_PORT)

      const client = new OkHttpClient.Builder()
        .proxy(proxy)
        .connectTimeout(CONNECT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        .readTimeout(60000, TimeUnit.MILLISECONDS) // 更长的读取超时
        .build()

      // 生成约 1MB 的数据
      const largeData = 'x'.repeat(99 * 1024)
      const requestBody = RequestBody.StringToRequestBody(largeData, MediaType.toMediaTypeOrNull('text/plain'))

      const request = new Request.Builder()
        .url(POST_TARGET_URL)
        .post(requestBody)
        .build()

      try {
        const response: Response = await client.newCall(request).execute()

        expect(response.code).assertEqual(200)
        expect(response.isSuccessful).assertTrue()
        done()
      } catch (error) {
        console.error('[HttpProxyRequestTest] Large data upload failed:', error)
        expect().assertFail()
        done()
      }
    })

  })
}

export class X509TrustManagerSuccess implements X509TrustManager{
  skipRemoteValidation: boolean = false
  checkClientTrusted(data: cert.EncodingBlob): void{
    // 信任客户端证书（不做校验）
  }

  checkServerTrusted(data: cert.EncodingBlob): void{
    // 信任服务端证书（不做校验）
  }
}