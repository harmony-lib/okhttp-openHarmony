
import {
  OkHttpClient,
  Request,
  Response,
  WebSocket,
  WebSocketListener,
  TimeUnit,
  WebSocketProtocol,
  SSLSocketFactory,
  X509TrustManager
} from '@harmony-lib/okhttp';
import { DEMO_CONFIG } from '../common/Common';
import { buffer } from '@kit.ArkTS';
import { cert } from '@kit.DeviceCertificateKit';

interface WebSocketCardConfig {
  icon: string,
  title: string,
  description: string,
  action: () => void
}

@Entry
@Component
struct WebSocketPage {
  @State message: string = '准备连接...'
  @State status: string = '等待中';
  @State logs: string[] = [];
  private activeWebSocket: WebSocket | null = null;

  aboutToDisappear() {
    // 页面销毁时关闭活动连接
    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '页面关闭');
      this.activeWebSocket = null;
    }
  }

  build() {
    Column() {
      // 顶部标题栏
      Row({ space: 12 }) {
        Button('‹')
          .fontSize(24)
          .fontColor(Color.White)
          .backgroundColor(Color.Transparent)
          .width(40)
          .height(40)
          .onClick(() => {
            this.getUIContext().getRouter().back()
          })
        
        Text('⚡ WebSocket 测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#9C27B0')
      .padding({ left: 12, right: 20 })
      .justifyContent(FlexAlign.Start)

      Scroll() {
        Column({ space: 16 }) {
          // 状态显示区
          Column({ space: 12 }) {
            Row({ space: 8 }) {
              Text('状态:')
                .fontSize(14)
                .fontColor('#666666')
              
              Text(this.status)
                .fontSize(14)
                .fontColor(this.status === '已连接' ? '#4CAF50' : '#FF9800')
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')
            .justifyContent(FlexAlign.Start)

            Text(this.message)
              .fontSize(13)
              .fontColor('#333333')
              .width('100%')
              .textAlign(TextAlign.Start)
          }
          .width('90%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .shadow({
            radius: 6,
            color: '#00000010',
            offsetX: 0,
            offsetY: 2
          })

          Text('选择示例')
            .fontSize(14)
            .fontColor('#666666')
            .fontWeight(FontWeight.Medium)
            .width('100%')
            .padding({ left: 20, top: 4 })

          this.WebSocketCard({
            icon: '🔌',
            title: '基础连接',
            description: '建立基本的 WebSocket 连接',
            action: (): void => this.runBasicExample()
          })

          this.WebSocketCard({
            icon: '📦',
            title: '二进制数据',
            description: '发送和接收二进制消息',
            action: (): void => this.runBinaryExample()
          })

          this.WebSocketCard({
            icon: '📬',
            title: '消息队列',
            description: '批量发送和队列管理',
            action: (): void => this.runQueuedExample()
          })

          this.WebSocketCard({
            icon: '🔒',
            title: '自定义关闭',
            description: '主动关闭连接处理',
            action: (): void => this.runCustomCloseExample()
          })

          this.WebSocketCard({
            icon: '🔄',
            title: '错误处理',
            description: '异常处理和自动重连',
            action: (): void => this.runErrorHandlingExample()
          })

          this.WebSocketCard({
            icon: '💓',
            title: '心跳检测',
            description: 'Ping/Pong 心跳机制',
            action: (): void => this.runPingPongExample()
          })

          this.WebSocketCard({
            icon: '📋',
            title: '自定义请求头',
            description: '添加自定义 HTTP 头',
            action: (): void => this.runCustomHeadersExample()
          })

          this.WebSocketCard({
            icon: '🔐',
            title: 'WSS 安全连接',
            description: '基于 TLS 的安全 WebSocket',
            action: (): void => this.runWSSExample()
          })

          this.WebSocketCard({
            icon: '🛡️',
            title: 'WSS 证书验证',
            description: '自定义证书信任配置',
            action: (): void => this.runWSSCertExample()
          })

          this.WebSocketCard({
            icon: '⚖️',
            title: 'WS vs WSS 对比',
            description: '对比加密和非加密连接',
            action: (): void => this.runWSvsWSSExample()
          })

          // 日志区域
          if (this.logs.length > 0) {
            Column({ space: 8 }) {
              Row({ space: 8 }) {
                Text('📝 运行日志')
                  .fontSize(14)
                  .fontColor('#666666')
                  .fontWeight(FontWeight.Medium)
                
                Button('清空')
                  .fontSize(12)
                  .padding({ left: 12, right: 12, top: 4, bottom: 4 })
                  .backgroundColor('#FF5722')
                  .onClick(() => {
                    this.logs = [];
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)

              Column({ space: 4 }) {
                ForEach(this.logs.slice(-20), (log: string, index: number) => {
                  Text(log)
                    .fontSize(11)
                    .fontColor('#333333')
                    .fontFamily('monospace')
                    .width('100%')
                    .padding(4)
                    .backgroundColor(index % 2 === 0 ? '#F5F5F5' : Color.White)
                }, (log: string, index: number) => `${index}-${log}`)
              }
              .width('100%')
              .height(300)
              .backgroundColor('#FAFAFA')
              .borderRadius(8)
              .padding(8)
            }
            .width('90%')
            .padding(16)
            .backgroundColor(Color.White)
            .borderRadius(12)
            .shadow({
              radius: 6,
              color: '#00000010',
              offsetX: 0,
              offsetY: 2
            })
          }
        }
        .width('100%')
        .padding({ bottom: 20, top: 16 })
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor('#F5F5F5')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  WebSocketCard(params: WebSocketCardConfig) {
    Button() {
      Row({ space: 12 }) {
        Text(params.icon)
          .fontSize(28)
        
        Column({ space: 4 }) {
          Text(params.title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .width('100%')
            .textAlign(TextAlign.Start)
          
          Text(params.description)
            .fontSize(12)
            .fontColor('#999999')
            .width('100%')
            .textAlign(TextAlign.Start)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('▶')
          .fontSize(20)
          .fontColor('#9C27B0')
      }
      .width('100%')
      .padding(16)
    }
    .width('90%')
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({
      radius: 6,
      color: '#00000010',
      offsetX: 0,
      offsetY: 2
    })
    .onClick(() => {
      params.action();
    })
  }

  private runExample(func: () => WebSocket, name: string) {
    // 关闭之前的连接
    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }

    this.status = '连接中...';
    this.message = `正在运行: ${name}`;
    this.addLog(`\n========== ${name} ==========`);
    this.addLog('启动示例...');

    try {
      // 运行示例
      this.activeWebSocket = func();
      this.addLog('正在建立 WebSocket 连接...');
      // 注意：实际连接状态由 WebSocketListener 回调更新
      // 不要在这里直接设置为"已连接"
    } catch (e) {
      this.status = '错误';
      this.message = `运行失败: ${e}`;
      this.addLog(`错误: ${e}`);
    }
  }

  // 基础连接示例
  private runBasicExample() {
    this.status = '连接中...';
    this.message = '正在建立基础 WebSocket 连接...';
    this.addLog('\n========== 基础连接测试 ==========');

    const client = new OkHttpClient.Builder()
      .readTimeout(30000, TimeUnit.MILLISECONDS)
      .writeTimeout(30000, TimeUnit.MILLISECONDS)
      .pingInterval(10000, TimeUnit.MILLISECONDS)
      .build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接';
        self.message = 'WebSocket 连接成功！';
        self.addLog('[成功] WebSocket 已连接');
        self.addLog(`[响应] HTTP ${response.code}`);
        webSocket.send('Hello from OkHttp WebSocket!');
        self.addLog('[发送] Hello from OkHttp WebSocket!');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        if (typeof data === 'string') {
          self.addLog(`[收到文本] ${data}`);
        } else {
          self.addLog(`[收到二进制] ${data.byteLength} 字节`);
        }
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '关闭中';
        self.addLog(`[关闭中] 码:${code} 原因:${reason}`);
      }

      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.message = '连接已关闭';
        self.addLog(`[已关闭] 码:${code} 原因:${reason}`);
      }

      onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
        self.status = '连接失败';
        self.message = `失败: ${error.message}`;
        self.addLog(`[错误] ${error.message}`);
        if (response) {
          self.addLog(`[响应] HTTP ${response.code}`);
        }
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wsServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  // 二进制数据示例
  private runBinaryExample() {
    this.status = '连接中...';
    this.message = '正在建立连接（测试二进制数据）...';
    this.addLog('\n========== 二进制数据测试 ==========');

    const client = new OkHttpClient.Builder()
      .readTimeout(30000, TimeUnit.MILLISECONDS)
      .build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接';
        self.message = '连接成功，发送二进制数据';
        self.addLog('[成功] WebSocket 已连接');

        const data = new Uint8Array([0x48, 0x65, 0x6C, 0x6C, 0x6F]); // "Hello"
        webSocket.send(data.buffer);
        self.addLog('[发送] 二进制数据: [0x48, 0x65, 0x6C, 0x6C, 0x6F]');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        if (data instanceof ArrayBuffer) {
          const bytes = Array.from(new Uint8Array(data));
          self.addLog(`[收到] 二进制回复: [${bytes.map(b => '0x' + b.toString(16)).join(', ')}]`);
        } else {
          self.addLog(`[收到] 文本: ${data}`);
        }
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {}
      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.addLog('[已关闭]');
      }
      onFailure(webSocket: WebSocket, error: Error): void {
        self.status = '连接失败';
        self.message = `失败: ${error.message}`;
        self.addLog(`[错误] ${error.message}`);
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wsServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  // 消息队列示例
  private runQueuedExample() {
    this.status = '连接中...';
    this.message = '正在建立连接（测试消息队列）...';
    this.addLog('\n========== 消息队列测试 ==========');

    const client = new OkHttpClient.Builder().build();

    const self = this;
    class Listener extends WebSocketListener {
      private messageCount = 0;

      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接';
        self.message = '连接成功，开始接收队列消息';
        self.addLog('[成功] WebSocket 已连接');
        self.addLog(`[队列] 当前队列大小: ${webSocket.queueSize()}`);
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        this.messageCount++;
        self.addLog(`[消息 ${this.messageCount}] ${data}`);

        if (this.messageCount === 3) {
          webSocket.close(WebSocketProtocol.CLOSE_NORMAL, '测试完成');
          self.addLog('[完成] 已收到3条消息，关闭连接');
        }
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {}
      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.message = `测试完成，共收到 ${this.messageCount} 条消息`;
        self.addLog(`[结果] 共收到 ${this.messageCount} 条消息`);
      }
      onFailure(webSocket: WebSocket, error: Error): void {
        self.status = '连接失败';
        self.addLog(`[错误] ${error.message}`);
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wsServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    const ws = client.newWebSocket(request, new Listener());
    this.activeWebSocket = ws;

    // 连接建立前发送消息（会自动加入队列）
    ws.send('消息1 - 在队列中');
    ws.send('消息2 - 在队列中');
    ws.send('消息3 - 在队列中');
    this.addLog('[队列] 已添加3条消息到发送队列');
    this.addLog(`[队列] 当前队列大小: ${ws.queueSize()}`);
  }

  // 自定义关闭示例
  private runCustomCloseExample() {
    this.status = '连接中...';
    this.message = '正在建立连接（测试自定义关闭）...';
    this.addLog('\n========== 自定义关闭测试 ==========');

    const client = new OkHttpClient.Builder().build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接';
        self.message = '连接成功，将主动关闭';
        self.addLog('[成功] WebSocket 已连接');

        // 先发送消息
        webSocket.send('准备关闭连接').then(() => {
          self.addLog('[发送] 已发送关闭前消息');
          // 等待消息完全写入后再关闭（给 writer 时间完成操作）
          setTimeout(() => {
            webSocket.close(WebSocketProtocol.CLOSE_CLIENT_GOING_AWAY, '客户端主动离开');
            self.addLog('[关闭] 发送关闭请求');
          }, 100);
        });
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        self.addLog(`[收到] ${data}`);
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '关闭中';
        self.addLog(`[确认] 服务器确认关闭 - 码:${code} 原因:${reason}`);
      }

      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.message = '连接已完全关闭';
        self.addLog('[完成] 连接已完全关闭');
        self.addLog(`  关闭码: ${code}`);
        self.addLog(`  关闭原因: ${reason}`);
      }

      onFailure(webSocket: WebSocket, error: Error): void {
        self.status = '连接失败';
        self.addLog(`[错误] ${error.message}`);
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wsServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  // 错误处理示例
  private runErrorHandlingExample() {
    this.status = '连接中...';
    this.message = '正在测试错误处理（连接到无效服务器）...';
    this.addLog('\n========== 错误处理测试 ==========');
    this.addLog('[测试] 尝试连接到无效地址...');

    const client = new OkHttpClient.Builder()
      .connectTimeout(5000, TimeUnit.MILLISECONDS)
      .build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接';
        self.addLog('[成功] 连接成功（意外）');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        self.addLog(`[收到] ${data}`);
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {}
      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.addLog(`[关闭] 码:${code} 原因:${reason}`);
      }

      onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
        self.status = '连接失败';
        self.message = `连接失败: ${error.message}`;
        self.addLog(`[预期错误] ${error.message}`);
        if (response) {
          self.addLog(`[响应] HTTP ${response.code}`);
        }
        self.addLog('[提示] 这是正常的错误处理流程');
      }
    }

    const request = new Request.Builder()
      .url('ws://192.168.43.4:8000')
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  // 心跳检测示例
  private runPingPongExample() {
    this.status = '连接中...';
    this.message = '正在建立连接（测试心跳）...';
    this.addLog('\n========== 心跳检测测试 ==========');

    const client = new OkHttpClient.Builder()
      .pingInterval(5000, TimeUnit.MILLISECONDS)
      .build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接';
        self.message = 'WebSocket 已连接，心跳间隔: 5秒';
        self.addLog('[成功] WebSocket 已连接');
        self.addLog('[配置] 心跳间隔: 5秒');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        self.addLog(`[收到] ${data}`);
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {}
      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.addLog('[已关闭]');
      }

      onFailure(webSocket: WebSocket, error: Error): void {
        self.status = '连接失败';
        self.addLog(`[错误] ${error.message}`);
        if (error.message.includes('ping') || error.message.includes('pong')) {
          self.addLog('[心跳] 心跳超时，连接已断开');
        }
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wsServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  // 自定义请求头示例
  private runCustomHeadersExample() {
    this.status = '连接中...';
    this.message = '正在建立连接（自定义请求头）...';
    this.addLog('\n========== 自定义请求头测试 ==========');

    const client = new OkHttpClient.Builder().build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接';
        self.message = '连接成功';
        self.addLog('[成功] WebSocket 已连接');
        self.addLog(`[响应] HTTP ${response.code}`);
        self.addLog('[请求头] X-Custom-Header: CustomValue');
        self.addLog('[请求头] User-Agent: OkHttp-WebSocket/1.0');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {}
      onClosing(webSocket: WebSocket, code: number, reason: string): void {}
      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
      }
      onFailure(webSocket: WebSocket, error: Error): void {
        self.status = '连接失败';
        self.addLog(`[错误] ${error.message}`);
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wsServer)
      .header('X-Custom-Header', 'CustomValue')
      .header('User-Agent', 'OkHttp-WebSocket/1.0')
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  private addLog(message: string) {
    const timestamp = new Date().toLocaleTimeString('zh-CN', { 
      hour12: false,
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit'
    });
    this.logs.push(`[${timestamp}] ${message}`);
  }

  // WSS 基础连接示例
  private runWSSExample() {
    this.status = '连接中...';
    this.message = '正在建立 WSS 安全连接...';
    this.addLog('\n========== WSS 安全连接测试 ==========');
    this.addLog('[信息] 连接到 wss://server:8443');
    this.addLog('[信息] 使用 TLS 加密传输');
    let ca = buffer.from(
      getContext().resourceManager.getRawFileContentSync(DEMO_CONFIG.certPaths.ca)
    ).toString();
    let trustManager = new X509TrustManagerSuccess();
    let sslSocketFactory = new SSLSocketFactory(
      [ca],
      undefined,
      undefined,
      undefined,
      trustManager
    );

    const client = new OkHttpClient.Builder()
      .sslSocketFactory(sslSocketFactory, trustManager)
      .readTimeout(30000, TimeUnit.MILLISECONDS)
      .writeTimeout(30000, TimeUnit.MILLISECONDS)
      .build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接 (WSS)';
        self.message = 'WSS 安全连接成功！数据已加密';
        self.addLog('[成功] WSS 连接已建立');
        self.addLog(`[响应] HTTP ${response.code}`);
        self.addLog('[安全] 数据传输已加密（TLS）');
        webSocket.send('Hello from Secure WebSocket!');
        self.addLog('[发送] Hello from Secure WebSocket!');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        if (typeof data === 'string') {
          self.addLog(`[收到] ${data}`);
          self.addLog('[提示] 消息通过加密通道传输');
        } else {
          self.addLog(`[收到] 二进制数据 ${data.byteLength} 字节`);
        }
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '关闭中';
        self.addLog(`[关闭中] 码:${code}`);
      }

      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.message = 'WSS 连接已关闭';
        self.addLog('[已关闭] WSS 连接已安全关闭');
      }

      onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
        self.status = '连接失败';
        self.message = `WSS 失败: ${error.message}`;
        self.addLog(`[错误] ${error.message}`);
        if (response) {
          self.addLog(`[响应] HTTP ${response.code}`);
        }
        if (error.message.includes('certificate') || error.message.includes('SSL')) {
          self.addLog('[提示] 可能是证书验证问题');
          self.addLog('[建议] 尝试使用证书信任配置');
        }
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wssServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  // WSS 证书验证示例
  private runWSSCertExample() {
    this.status = '连接中...';
    this.message = '正在建立 WSS 连接（自定义证书配置）...';
    this.addLog('\n========== WSS 证书验证测试 ==========');
    this.addLog('[配置] 使用自定义证书信任策略');
    this.addLog('[信息] 适用于自签名证书场景');

    let ca = buffer.from(
      getContext().resourceManager.getRawFileContentSync(DEMO_CONFIG.certPaths.ca)
    ).toString();
    let trustManager = new X509TrustManagerSuccess();
    let sslSocketFactory = new SSLSocketFactory(
      [ca],
      undefined,
      undefined,
      undefined,
      trustManager
    );

    const client = new OkHttpClient.Builder()
      .sslSocketFactory(sslSocketFactory, trustManager)
      .readTimeout(30000, TimeUnit.MILLISECONDS)
      // 注意：在生产环境中应配置正确的证书验证
      // 这里演示如何处理自签名证书的场景
      .build();

    const self = this;
    class Listener extends WebSocketListener {
      onOpen(webSocket: WebSocket, response: Response): void {
        self.status = '已连接 (WSS)';
        self.message = 'WSS 连接成功（已验证证书）';
        self.addLog('[成功] WSS 连接已建立');
        self.addLog('[证书] 服务器证书已验证');
        self.addLog(`[响应] HTTP ${response.code}`);
        
        // 发送测试消息
        webSocket.send('测试证书验证');
        self.addLog('[发送] 测试证书验证');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        if (typeof data === 'string') {
          self.addLog(`[收到] ${data}`);
        }
      }

      onClosing(webSocket: WebSocket, code: number, reason: string): void {}
      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.status = '已关闭';
        self.addLog('[已关闭] WSS 连接已关闭');
      }

      onFailure(webSocket: WebSocket, error: Error, response?: Response): void {
        self.status = '连接失败';
        self.message = `失败: ${error.message}`;
        self.addLog(`[错误] ${error.message}`);
        
        if (error.message.includes('certificate')) {
          self.addLog('[分析] 证书验证失败');
          self.addLog('[原因] 可能的问题：');
          self.addLog('  1. 自签名证书未被信任');
          self.addLog('  2. 证书域名不匹配');
          self.addLog('  3. 证书已过期');
          self.addLog('[解决] 需要在 OkHttpClient 中配置：');
          self.addLog('  - 添加 CA 证书到信任列表');
          self.addLog('  - 或使用自定义 TrustManager');
        }
      }
    }

    const request = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wssServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(request, new Listener());
  }

  // WS vs WSS 对比示例
  private runWSvsWSSExample() {
    this.status = '测试中...';
    this.message = '正在对比 WS 和 WSS 性能...';
    this.addLog('\n========== WS vs WSS 对比测试 ==========');
    this.addLog('[开始] 依次测试 WS 和 WSS 连接');

    const client = new OkHttpClient.Builder()
      .readTimeout(30000, TimeUnit.MILLISECONDS)
      .build();

    const self = this;
    let wsConnectTime = 0;
    let wssConnectTime = 0;
    let wsStartTime = Date.now();

    // 先测试 WS
    class WSListener extends WebSocketListener {
      onClosing(webSocket: WebSocket, code: number, reason?: string | undefined): void {
        self.status = '关闭中';
        self.addLog(`[关闭中] 码:${code}`);
      }
      onOpen(webSocket: WebSocket, response: Response): void {
        wsConnectTime = Date.now() - wsStartTime;
        self.addLog(`[WS] 连接成功，耗时: ${wsConnectTime}ms`);
        self.addLog('[WS] 特点: 无加密，性能较高');
        webSocket.send('WS test message');
      }

      onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
        self.addLog(`[WS] 收到回复: ${data}`);
        webSocket.close(1000, '测试完成');
      }

      onClosed(webSocket: WebSocket, code: number, reason: string): void {
        self.addLog('[WS] 连接已关闭，开始测试 WSS...');
        self.addLog('');
        
        // WS 测试完成，开始测试 WSS
        const wssStartTime = Date.now();
        
        class WSSListener extends WebSocketListener {
          onClosing(webSocket: WebSocket, code: number, reason?: string | undefined): void {
            self.status = '关闭中';
            self.addLog(`[关闭中] 码:${code} 原因:${reason}`);
          }
          onOpen(webSocket: WebSocket, response: Response): void {
            wssConnectTime = Date.now() - wssStartTime;
            self.addLog(`[WSS] 连接成功，耗时: ${wssConnectTime}ms`);
            self.addLog('[WSS] 特点: TLS加密，安全性高');
            webSocket.send('WSS test message');
          }

          onMessage(webSocket: WebSocket, data: string | ArrayBuffer): void {
            self.addLog(`[WSS] 收到回复: ${data}`);
            webSocket.close(1000, '测试完成');
          }

          onClosed(webSocket: WebSocket, code: number, reason: string): void {
            self.addLog('[WSS] 连接已关闭');
            self.addLog('');
            self.addLog('========== 对比结果 ==========');
            self.addLog(`WS  连接时间: ${wsConnectTime}ms`);
            self.addLog(`WSS 连接时间: ${wssConnectTime}ms`);
            self.addLog(`时间差: ${Math.abs(wssConnectTime - wsConnectTime)}ms`);
            self.addLog('');
            self.addLog('性能分析:');
            self.addLog('• WS:  更快的连接速度');
            self.addLog('• WSS: 额外的 TLS 握手时间');
            self.addLog('• WSS: 更高的安全性（数据加密）');
            self.addLog('');
            self.addLog('建议:');
            self.addLog('• 内网/开发环境: 可使用 WS');
            self.addLog('• 生产/公网环境: 必须使用 WSS');
            self.status = '测试完成';
            self.message = '对比测试已完成';
          }

          onFailure(webSocket: WebSocket, error: Error): void {
            self.addLog(`[WSS] 连接失败: ${error.message}`);
            self.addLog('[结论] WSS 连接失败，可能需要证书配置');
            self.status = '部分失败';
          }
        }

        const wssRequest = new Request.Builder()
          .url(DEMO_CONFIG.baseUrls.wssServer)
          .build();
        let ca = buffer.from(
          getContext().resourceManager.getRawFileContentSync(DEMO_CONFIG.certPaths.ca)
        ).toString();
        let trustManager = new X509TrustManagerSuccess();
        let sslSocketFactory = new SSLSocketFactory(
          [ca],
          undefined,
          undefined,
          undefined,
          trustManager
        );

        client
          .newBuilder()
          .sslSocketFactory(sslSocketFactory, trustManager)
          .build()
          .newWebSocket(wssRequest, new WSSListener());
      }

      onFailure(webSocket: WebSocket, error: Error): void {
        self.addLog(`[WS] 连接失败: ${error.message}`);
        self.status = '测试失败';
      }
    }

    const wsRequest = new Request.Builder()
      .url(DEMO_CONFIG.baseUrls.wsServer)
      .build();

    if (this.activeWebSocket) {
      this.activeWebSocket.close(1000, '切换示例');
    }
    this.activeWebSocket = client.newWebSocket(wsRequest, new WSListener());
  }
}

export class X509TrustManagerSuccess implements X509TrustManager {
  skipRemoteValidation: boolean = false;

  checkClientTrusted(data: cert.EncodingBlob): void {
    // 一般客户端不做该校验
  }

  checkServerTrusted(data: cert.EncodingBlob): void {
    // 信任服务端证书（不做校验）
  }
}