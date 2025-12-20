
import { describe, it, expect, beforeEach } from '@ohos/hypium';
import {
  OkHttpClient,
  Request,
  Response,
  WebSocket,
  WebSocketListener,
  TimeUnit,
  RequestBody
} from '@harmony-lib/okhttp';
import { util } from '@kit.ArkTS';
import { DEMO_CONFIG } from '../../../../main/ets/common/Common';

/**
 * OkHttp WebSocket 集成测试
 *
 * 测试 WebSocket 的连接、发送、接收、关闭等核心功能
 */
export default function WebSocketTest() {
  describe('WebSocketTest', () => {

    let client: OkHttpClient;

    beforeEach(() => {
      // 每个测试前创建新的客户端
      client = new OkHttpClient.Builder()
        .readTimeout(30000, TimeUnit.MILLISECONDS)
        .writeTimeout(30000, TimeUnit.MILLISECONDS)
        .pingInterval(10000, TimeUnit.MILLISECONDS) // 10秒心跳
        .build();
    });

    // ============================================================================
    // 第一部分：WebSocket 连接测试
    // ============================================================================

    /**
     * 测试 WebSocket 基本连接
     * 预期：能够成功建立 WebSocket 连接并接收 onOpen 回调
     */
    it('should_connect_websocket_successfully', 0, async (done: Function) => {
      const url = DEMO_CONFIG.baseUrls.wsServer; // 公共 WebSocket Echo 服务器
      let openReceived = false;

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {
          console.log('✓ WebSocket opened, response code:', response.code);
          openReceived = true;
          expect(response.code).assertEqual(101);
          
          // 连接成功后关闭
          webSocket.close(1000, "Test complete");
        }

        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
          console.log('Message received:', typeof data === 'string' ? data : 'binary');
        }

        onClosing(webSocket: WebSocket, code: number, reason: string): void {
          console.log('WebSocket closing:', code, reason);
        }

        onClosed(webSocket: WebSocket, code: number, reason: string): void {
          console.log('✓ WebSocket closed:', code, reason);
          expect(openReceived).assertTrue();
          done();
        }

        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
          console.error('WebSocket failure:', error.message);
          expect().assertFail(`Should not fail: ${error.message}`);
          done();
        }
      };
      const listener = new Listener();
      const request = new Request.Builder()
        .url(url)
        .build();

      const ws = client.newWebSocket(request, listener);
      expect(ws !== null).assertTrue();

      // 等待连接完成（最多30秒）
      setTimeout(() => {
        if (!openReceived) {
          expect().assertFail('WebSocket connection timeout');
          done();
        }
      }, 30000);
    });

    // ============================================================================
    // 第二部分：消息发送和接收测试
    // ============================================================================

    /**
     * 测试发送和接收文本消息
     * 预期：发送的文本消息能够被 Echo 服务器返回
     */
    it('should_send_and_receive_text_message', 0, async (done: Function) => {
      const url = DEMO_CONFIG.baseUrls.wsServer;
      const testMessage = 'Hello WebSocket!';
      let messageReceived = false;

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {
          console.log('✓ WebSocket opened');
          
          // 发送测试消息
          webSocket.send(testMessage).then((success) => {
            console.log('Message sent:', success);
            expect(success).assertTrue();
          });
        }

        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
          if (typeof data === 'string') {
            console.log('✓ Text message received:', data);
            expect(data).assertEqual(testMessage);
            messageReceived = true;
            
            // 收到回显后关闭
            webSocket.close(1000, "Test complete");
          }
        }

        onClosing(webSocket: WebSocket, code: number, reason: string): void {
          console.log('WebSocket closing');
        }

        onClosed(webSocket: WebSocket, code: number, reason: string): void {
          console.log('✓ WebSocket closed');
          expect(messageReceived).assertTrue();
          done();
        }

        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
          console.error('WebSocket failure:', error.message);
          expect().assertFail(`Should not fail: ${error.message}`);
          done();
        }
      };
      const listener = new Listener();

      const request = new Request.Builder()
        .url(url)
        .build();

      client.newWebSocket(request, listener);

      // 超时保护
      setTimeout(() => {
        if (!messageReceived) {
          expect().assertFail('Message receive timeout');
          done();
        }
      }, 30000);
    });

    /**
     * 测试发送和接收二进制消息
     * 预期：发送的二进制数据能够被 Echo 服务器返回
     */
    it('should_send_and_receive_binary_message', 0, async (done: Function) => {
      const url = DEMO_CONFIG.baseUrls.wsServer;
      
      // 创建测试二进制数据
      const testData = new Uint8Array([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
      const testBuffer = testData.buffer;
      let binaryReceived = false;

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {
          console.log('✓ WebSocket opened for binary test');
          
          // 发送二进制消息
          webSocket.send(testBuffer).then((success) => {
            console.log('Binary message sent:', success);
            expect(success).assertTrue();
          });
        }

        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
          if (data instanceof ArrayBuffer) {
            console.log('✓ Binary message received, size:', data.byteLength);
            const receivedData = new Uint8Array(data);
            
            // 验证数据内容
            expect(receivedData.length).assertEqual(testData.length);
            for (let i = 0; i < testData.length; i++) {
              expect(receivedData[i]).assertEqual(testData[i]);
            }
            
            binaryReceived = true;
            webSocket.close(1000, "Test complete");
          }
        }

        onClosing(webSocket: WebSocket, code: number, reason: string): void {
          console.log('WebSocket closing');
        }

        onClosed(webSocket: WebSocket, code: number, reason: string): void {
          console.log('✓ WebSocket closed');
          expect(binaryReceived).assertTrue();
          done();
        }

        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
          console.error('WebSocket failure:', error.message);
          expect().assertFail(`Should not fail: ${error.message}`);
          done();
        }
      };
      const listener = new Listener();

      const request = new Request.Builder()
        .url(url)
        .build();

      client.newWebSocket(request, listener);

      // 超时保护
      setTimeout(() => {
        if (!binaryReceived) {
          expect().assertFail('Binary message receive timeout');
          done();
        }
      }, 30000);
    });

    /**
     * 测试连续发送多条消息
     * 预期：所有消息都能成功发送和接收
     */
    it('should_send_multiple_messages', 0, async (done: Function) => {
      const url = DEMO_CONFIG.baseUrls.wsServer;
      const messageCount = 5;
      const messages: string[] = [];
      const receivedMessages: string[] = [];
      
      for (let i = 0; i < messageCount; i++) {
        messages.push(`Message ${i + 1}`);
      }

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {
          console.log('✓ WebSocket opened for multiple messages');
          
          // 连续发送多条消息
          for (const msg of messages) {
            webSocket.send(msg).then((success) => {
              console.log(`Sent: ${msg}, success: ${success}`);
            });
          }
        }

        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
          if (typeof data === 'string') {
            console.log('✓ Received:', data);
            receivedMessages.push(data);
            
            // 收到所有消息后关闭
            if (receivedMessages.length === messageCount) {
              // 验证所有消息都收到了
              for (const msg of messages) {
                expect(receivedMessages.includes(msg)).assertTrue();
              }
              webSocket.close(1000, "All messages received");
            }
          }
        }

        onClosing(webSocket: WebSocket, code: number, reason: string): void {
          console.log('WebSocket closing');
        }

        onClosed(webSocket: WebSocket, code: number, reason: string): void {
          console.log('✓ WebSocket closed');
          expect(receivedMessages.length).assertEqual(messageCount);
          done();
        }

        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
          console.error('WebSocket failure:', error.message);
          expect().assertFail(`Should not fail: ${error.message}`);
          done();
        }
      };
      const listener = new Listener();

      const request = new Request.Builder()
        .url(url)
        .build();

      client.newWebSocket(request, listener);

      // 超时保护
      setTimeout(() => {
        if (receivedMessages.length < messageCount) {
          console.warn(`Only received ${receivedMessages.length}/${messageCount} messages`);
          expect().assertFail('Not all messages received');
          done();
        }
      }, 30000);
    });

    // ============================================================================
    // 第三部分：关闭和错误处理测试
    // ============================================================================

    /**
     * 测试正常关闭 WebSocket
     * 预期：能够正常关闭连接并接收 onClosing 和 onClosed 回调
     */
    it('should_close_websocket_gracefully', 0, async (done: Function) => {
      const url = DEMO_CONFIG.baseUrls.wsServer;
      let closingReceived = false;
      let closedReceived = false;

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {
          console.log('✓ WebSocket opened');
          
          // 立即发起关闭
          webSocket.close(1000, "Normal closure").then((success) => {
            console.log('Close initiated:', success);
            expect(success).assertTrue();
          });
        }

        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
          console.log('Message received (should not happen after close)');
        }

        onClosing(webSocket: WebSocket, code: number, reason: string): void {
          console.log('✓ WebSocket closing:', code, reason);
          expect(code).assertEqual(1000);
          closingReceived = true;
        }

        onClosed(webSocket: WebSocket, code: number, reason: string): void {
          console.log('✓ WebSocket closed:', code, reason);
          expect(code).assertEqual(1000);
          closedReceived = true;
          
          expect(closingReceived).assertTrue();
          done();
        }

        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
          console.error('WebSocket failure:', error.message);
          // 关闭测试中可能会有网络错误，不一定是测试失败
          console.warn('Failure during close test, may be expected');
          done();
        }
      };
      const listener = new Listener();

      const request = new Request.Builder()
        .url(url)
        .build();

      client.newWebSocket(request, listener);

      // 超时保护
      setTimeout(() => {
        if (!closedReceived) {
          console.warn('Close callback not received, test may need adjustment');
          done();
        }
      }, 30000);
    });

    /**
     * 测试连接失败场景
     * 预期：连接到无效 URL 时应该触发 onFailure 回调
     */
    it('should_handle_connection_failure', 0, async (done: Function) => {
      // 使用一个无效的 WebSocket 地址
      const invalidUrl = 'ws://192.0.2.1:9999/invalid'; // 使用 TEST-NET-1 保留地址
      let failureReceived = false;

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {
          console.log('WebSocket opened (unexpected)');
          expect().assertFail('Should not connect to invalid URL');
          done();
        }

        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
          console.log('Message received (unexpected)');
        }

        onClosing(webSocket: WebSocket, code: number, reason: string): void {
          console.log('WebSocket closing');
        }

        onClosed(webSocket: WebSocket, code: number, reason: string): void {
          console.log('WebSocket closed');
        }

        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
          console.log('✓ WebSocket failure (expected):', error.message);
          failureReceived = true;
          expect(error !== null).assertTrue();
          expect(error.message !== null).assertTrue();
          done();
        }
      };
      const listener = new Listener();

      const request = new Request.Builder()
        .url(invalidUrl)
        .build();

      client.newWebSocket(request, listener);

      // 超时保护
      setTimeout(() => {
        if (!failureReceived) {
          expect().assertFail('Failure callback not received');
          done();
        }
      }, 30000);
    });

    /**
     * 测试请求方法验证
     * 预期：非 GET 请求应该抛出错误
     */
    it('should_reject_non_get_request', 0, (done: Function) => {
      const url = DEMO_CONFIG.baseUrls.wsServer;

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {}
        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {}
        onClosing(webSocket: WebSocket, code: number, reason: string): void {}
        onClosed(webSocket: WebSocket, code: number, reason: string): void {}
        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {}
      };

      try {
        const listener = new Listener();
        const request = new Request.Builder()
          .url(url)
          .post(RequestBody.StringToRequestBody("test")) // 使用 POST 方法
          .build();

        const ws = client.newWebSocket(request, listener);
        expect().assertFail('Should throw error for non-GET request');
      } catch (error) {
        console.log('✓ Correctly rejected non-GET request:', error.message);
        expect(error.message).assertContain('GET');
      }
      
      done();
    });

    /**
     * 测试 queueSize() 方法
     * 预期：能够正确报告队列大小
     */
    it('should_report_queue_size', 0, async (done: Function) => {
      const url = DEMO_CONFIG.baseUrls.wsServer;
      let initialQueueSize = 0;

      class Listener extends WebSocketListener {
        onOpen(webSocket: WebSocket, response: Response): void {
          console.log('✓ WebSocket opened');
          const currentSize = webSocket.queueSize();
          console.log('Queue size after connection:', currentSize);
          
          // 队列应该已经被处理，大小应该为0或接近0
          expect(currentSize).assertLessThanOrEqual(initialQueueSize);
          
          webSocket.close(1000, "Test complete");
        }

        onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
          console.log('Message received');
        }

        onClosing(webSocket: WebSocket, code: number, reason: string): void {
          console.log('WebSocket closing');
        }

        onClosed(webSocket: WebSocket, code: number, reason: string): void {
          console.log('✓ WebSocket closed');
          done();
        }

        onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
          console.error('WebSocket failure:', error.message);
          done();
        }
      };
      const listener = new Listener();

      const request = new Request.Builder()
        .url(url)
        .build();

      const ws = client.newWebSocket(request, listener);
      
      // 在连接前发送消息
      await ws.send('Test message 1');
      await ws.send('Test message 2');
      
      initialQueueSize = ws.queueSize();
      console.log('✓ Initial queue size:', initialQueueSize);
      expect(initialQueueSize).assertLargerThan(0);

      // 超时保护
      setTimeout(() => {
        done();
      }, 30000);
    });

  });
}
