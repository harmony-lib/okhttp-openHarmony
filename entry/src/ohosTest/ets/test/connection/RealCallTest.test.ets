
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import { List } from '@kit.ArkTS'
import {
  RealCall,
  OkHttpClient,
  Request,
  Response,
  RealConnectionPool,
  TaskRunner,
  TimeUnit,
  RealConnection,
  Route,
  Address,
  DnsSystem,
  ConnectionSpec,
  ProxySelector,
  Proxy,
  SocketAddress,
  Exchange,
} from '@harmony-lib/okhttp'
import { SocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketFactory'
import { EventListener, EventListenerNONE } from '@harmony-lib/okhttp/src/main/ets/EventListener'
import { ExchangeFinder } from '@harmony-lib/okhttp/src/main/ets/connection/ExchangeFinder'
import { AuthenticatorNONE } from '@harmony-lib/okhttp'
import { socket } from '@kit.NetworkKit'

export default function RealCallTest() {
  describe('RealCallTest', () => {
    let client: OkHttpClient
    let request: Request

    beforeEach(() => {
      client = new OkHttpClient.Builder().build()
      request = new Request.Builder()
        .url('http://example.com')
        .build()
    })

    /**
     * 测试 RealCall 构造函数
     */
    it('testRealCallConstruction', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      expect(call.client).assertEqual(client)
      expect(call.originalRequest).assertEqual(request)
      expect(call.forWebSocket).assertFalse()
      done()
    })

    /**
     * 测试 RealCall forWebSocket 为 true
     */
    it('testRealCallForWebSocket', 0, async (done: Function) => {
      const call = new RealCall(client, request, true)

      expect(call.forWebSocket).assertTrue()
      done()
    })

    /**
     * 测试 request 方法返回原始请求
     */
    it('testRequestReturnsOriginalRequest', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      expect(call.request()).assertEqual(request)
      done()
    })

    /**
     * 测试 clone 方法创建新的 RealCall
     */
    it('testCloneCreatesNewCall', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)
      const clonedCall = call.clone()

      expect(clonedCall instanceof RealCall).assertTrue()
      expect(clonedCall).not().assertEqual(call)
      expect(clonedCall.client).assertEqual(call.client)
      expect(clonedCall.originalRequest).assertEqual(call.originalRequest)
      expect(clonedCall.forWebSocket).assertEqual(call.forWebSocket)
      done()
    })

    /**
     * 测试初始状态 isCanceled 为 false
     */
    it('testInitialIsCanceledIsFalse', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      expect(call.isCanceled()).assertFalse()
      done()
    })

    /**
     * 测试 cancel 方法设置 canceled 状态
     */
    it('testCancelSetsState', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      await call.cancel()

      expect(call.isCanceled()).assertTrue()
      done()
    })

    /**
     * 测试多次调用 cancel 不会产生问题
     */
    it('testMultipleCancelCalls', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      await call.cancel()
      await call.cancel()
      await call.cancel()

      expect(call.isCanceled()).assertTrue()
      done()
    })

    /**
     * 测试初始状态 isExecuted 为 false
     */
    it('testInitialIsExecutedIsFalse', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      expect(call.isExecuted()).assertFalse()
      done()
    })

    /**
     * 测试不能执行两次
     */
    it('testCannotExecuteTwice', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      // 第一次执行会设置 executed 状态，但可能会因为网络失败
      // 所以我们只测试状态变化
      try {
        // 模拟第一次执行后的状态
        call['executed'] = true

        // 第二次执行应该抛出异常
        await call.execute()
        expect(false).assertTrue() // 不应该到达这里
      } catch (e) {
        expect(e.message).assertContain('Already Executed')
      }
      done()
    })

    /**
     * 测试 redactedUrl 返回编辑后的 URL
     */
    it('testRedactedUrl', 0, async (done: Function) => {
      const sensitiveRequest = new Request.Builder()
        .url('http://user:password@example.com/path?query=value')
        .build()
      const call = new RealCall(client, sensitiveRequest, false)

      const redacted = call.redactedUrl()
      // redactedUrl 应该隐藏敏感信息
      expect(typeof redacted).assertEqual('string')
      done()
    })

    /**
     * 测试 connectionPool 正确初始化
     */
    it('testConnectionPoolInitialized', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      expect(call.connectionPool instanceof RealConnectionPool).assertTrue()
      expect(call.connectionPool).assertEqual(client.connectionPool.delegate)
      done()
    })

    /**
     * 测试 eventListener 正确初始化
     */
    it('testEventListenerInitialized', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      expect(call.eventListener).not().assertUndefined()
      done()
    })

    /**
     * 测试初始 connection 为 null
     */
    it('testInitialConnectionIsNull', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      expect(call.connection).assertNull()
      done()
    })

    /**
     * 测试 acquireConnectionNoEvents 设置连接
     */
    it('testAcquireConnectionNoEvents', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)

      const address = new Address(
        'example.com',
        80,
        DnsSystem.SYSTEM,
        SocketFactory.getDefault(),
        null,
        null,
        null,
        AuthenticatorNONE,
        null,
        [],
        [ConnectionSpec.CLEARTEXT],
        ProxySelector.getDefault()
      )
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      const connection = new RealConnection(pool, route)
      connection.calls = new List<RealCall>()

      call.acquireConnectionNoEvents(connection)

      expect(call.connection).assertEqual(connection)
      expect(connection.calls.length).assertEqual(1)
      done()
    })

    /**
     * 测试 timeout 方法返回 Timeout 对象
     */
    it('testTimeoutReturnsTimeoutObject', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)

      const timeout = call.timeout()

      expect(timeout).not().assertNull()
      expect(timeout).not().assertUndefined()
      done()
    })

    /**
     * 测试 Timeout 初始设置
     */
    it('testTimeoutInitialSettings', 0, async (done: Function) => {
      const customClient = new OkHttpClient.Builder()
        .callTimeout(5000, TimeUnit.MILLISECONDS)
        .build()
      const call = new RealCall(customClient, request, false)

      const timeout = call.timeout()
      expect(timeout.timeoutMillis()).assertEqual(5000)
      done()
    })

    /**
     * 测试使用 HTTPS URL
     */
    it('testRealCallWithHttpsUrl', 0, async (done: Function) => {
      const httpsRequest = new Request.Builder()
        .url('https://example.com')
        .build()
      const call = new RealCall(client, httpsRequest, false)

      expect(call.originalRequest.url.isHttps).assertTrue()
      done()
    })

    /**
     * 测试使用自定义端口
     */
    it('testRealCallWithCustomPort', 0, async (done: Function) => {
      const customPortRequest = new Request.Builder()
        .url('http://example.com:8080')
        .build()
      const call = new RealCall(client, customPortRequest, false)

      expect(call.originalRequest.url.port).assertEqual(8080)
      done()
    })

    /**
     * 测试 releaseConnectionNoEvents 释放连接
     */
    it('testReleaseConnectionNoEvents', 0, async (done: Function) => {
      const call = new RealCall(client, request, false)
      const pool = new RealConnectionPool(TaskRunner.INSTANCE, 5, 5, TimeUnit.MINUTES)

      const address = new Address(
        'example.com',
        80,
        DnsSystem.SYSTEM,
        SocketFactory.getDefault(),
        null,
        null,
        null,
        AuthenticatorNONE,
        null,
        [],
        [ConnectionSpec.CLEARTEXT],
        ProxySelector.getDefault()
      )
      const route = new Route(address, Proxy.NO_PROXY, new SocketAddress('192.168.1.1', 80))
      const connection = new RealConnection(pool, route)
      connection.calls = new List<RealCall>()

      // 先获取连接
      call.acquireConnectionNoEvents(connection)
      expect(call.connection).assertEqual(connection)

      // 释放连接
      const socket: socket.TCPSocket | socket.TLSSocket | null = call.releaseConnectionNoEvents()

      expect(call.connection).assertNull()
      expect(connection.calls.length).assertEqual(0)
      done()
    })

  })
}
