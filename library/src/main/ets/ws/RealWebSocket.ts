
import { Request } from '../Request';
import { Response } from '../Response';
import { WebSocket } from '../WebSocket';
import { WebSocketListener } from '../WebSocketListener';
import { OkHttpClient } from '../OkHttpClient';
import { WebSocketProtocol } from './WebSocketProtocol';
import { IllegalArgumentException,
  IllegalStateException,
  IOException, ProtocolException, SocketTimeoutException } from '../Error/error';
import { Call } from '../Call';
import { Callback } from '../Callback';
import { util } from '@kit.ArkTS';
import { WebSocketReader, FrameCallback } from './WebSocketReader';
import { WebSocketWriter } from './WebSocketWriter';
import { Streams } from './Streams';
import { WebSocketExtensions } from './WebSocketExtensions';
import cryptoFramework from '@ohos.security.cryptoFramework';
import { EventListenerNONE } from '../EventListener'
import { Protocol } from '../Protocol';
import { RealCall } from '../connection/RealCall';
import { LogUtil } from '../utils/LogUtils';
import { kotlinRequire } from '../utils/Utils';

/**
 * OkHttp WebSocket 实现
 * 完全对标 OkHttp 源码，使用 TCP Socket + WebSocketReader/Writer
 */
export class RealWebSocket implements WebSocket, FrameCallback {
  static readonly DEFAULT_MINIMUM_DEFLATE_SIZE = 1024;
  private static readonly MAX_QUEUE_SIZE = 16 * 1024 * 1024; // 16 MiB
  private static readonly CANCEL_AFTER_CLOSE_MILLIS = 60 * 1000; // 60s

  // 原始请求和监听器
  private readonly originalRequest: Request;
  readonly listener: WebSocketListener;
  
  // 随机数生成器（用于客户端掩码）
  private readonly random: cryptoFramework.Random;
  
  // Ping 配置
  private readonly pingIntervalMillis: number;

  // WebSocket 流和读写器
  private call: Call | null = null;
  private streams: Streams | null = null;
  private reader: WebSocketReader | null = null;
  private writer: WebSocketWriter | null = null;

  // 扩展配置
  extensions: WebSocketExtensions | null = null;

  // 状态标志
  private failed: boolean = false;
  private enqueuedClose: boolean = false;
  
  // 消息队列
  messageAndCloseQueue: Array<Message | Close> = [];
  private queueSizeValue: number = 0;

  // 接收的关闭帧信息
  private receivedCloseCode: number = -1;
  private receivedCloseReason: string = "";

  // Ping/Pong 统计
  private sentPingCount: number = 0;
  private receivedPongCount: number = 0;
  private awaitingPong: boolean = false;
  private writingPing: boolean = false;
  private missedPongCount: number = 0;  // 连续未收到 Pong 的次数

  // Ping 定时器
  private pingIntervalHandle: number | null = null;

  // 写入任务运行状态（防止并发）
  private isWriterRunning: boolean = false;

  static ONLY_HTTP1 = [Protocol.HTTP_1_1]

  constructor(
    originalRequest: Request,
    listener: WebSocketListener,
    random: cryptoFramework.Random,
    pingIntervalMillis: number
  ) {
    // 验证请求方法必须是 GET（对应 Kotlin 的 init 块）
    kotlinRequire(originalRequest.method === 'GET', `Request must be GET: ${originalRequest.method}`)
    this.originalRequest = originalRequest;
    this.listener = listener;
    this.random = random;
    this.pingIntervalMillis = pingIntervalMillis;
  }

  /**
   * 获取原始请求
   */
  request(): Request {
    return this.originalRequest;
  }

  /**
   * 获取待发送消息队列大小（字节）
   */
  queueSize(): number {
    return this.queueSizeValue;
  }

  /**
   * 连接 WebSocket（通过 HTTP Upgrade）
   */
  connect(client: OkHttpClient): void {
    // 验证请求中不能包含 Sec-WebSocket-Extensions 头（应由实现自动添加）
    if (this.originalRequest.header('Sec-WebSocket-Extensions') !== null) {
      this.failWebSocket(new ProtocolException(
        "Request header not permitted: 'Sec-WebSocket-Extensions'"
      ));
      return;
    }
    // 生成 WebSocket 握手密钥（16字节随机数 Base64 编码）
    const keyBytes = this.random.generateRandomSync(16).data;
    const webSocketKey = new util.Base64Helper().encodeToStringSync(keyBytes);

    let webSocketClient = client.newBuilder()
      .eventListener(EventListenerNONE)
      .protocols(RealWebSocket.ONLY_HTTP1)
      .build()

    let request = this.originalRequest.newBuilder()
      .header("Upgrade", "websocket")
      .header("Connection", "Upgrade")
      .header("Sec-WebSocket-Key", webSocketKey)
      .header("Sec-WebSocket-Version", "13")
      .header("Sec-WebSocket-Extensions", "permessage-deflate")
      .build()

    this.call = new RealCall(webSocketClient, request, true)
    this.call!!.enqueue(new WebSocketCallback(this, webSocketKey))
  }

  /**
   * 检查 WebSocket 握手响应是否成功
   */
  async checkUpgradeSuccess(response: Response, webSocketKey: string): Promise<void> {
    if (response.code !== 101) {
      throw new ProtocolException(`Expected HTTP 101 response but was '${response.code} ${response.message}'`);
    }

    const headerConnection = response.header('Connection');
    if (!headerConnection || headerConnection.toLowerCase() !== 'upgrade') {
      throw new ProtocolException(`Expected 'Connection' header value 'Upgrade' but was '${headerConnection}'`);
    }

    const headerUpgrade = response.header('Upgrade');
    if (!headerUpgrade || headerUpgrade.toLowerCase() !== 'websocket') {
      throw new ProtocolException(`Expected 'Upgrade' header value 'websocket' but was '${headerUpgrade}'`);
    }

    const headerAccept = response.header('Sec-WebSocket-Accept');
    const acceptExpected = await WebSocketProtocol.acceptHeader(webSocketKey);
    if (acceptExpected !== headerAccept) {
      throw new ProtocolException(`Expected 'Sec-WebSocket-Accept' header value '${acceptExpected}' but was '${headerAccept}'`);
    }
  }

  /**
   * 初始化 WebSocket（握手成功后调用）
   */
  initReaderAndWriter(
    streams: Streams,
    extensions: WebSocketExtensions
  ): void {
    this.streams = streams;
    this.extensions = extensions;

    // 创建 Reader 和 Writer
    this.reader = new WebSocketReader(
      true, // 客户端
      streams.source,
      this, // FrameCallback
      extensions.perMessageDeflate,
      extensions.noContextTakeover(true) // 客户端
    );

    this.writer = new WebSocketWriter(
      true, // 客户端
      streams.sink,
      this.random,
      extensions.perMessageDeflate,
      extensions.noContextTakeover(false) // 服务器
    );

    // 启动 Ping 定时器
    this.schedulePing();

    // 如果有排队的消息，立即发送
    if (this.messageAndCloseQueue.length > 0) {
      this.runWriter();
    }
  }

  /**
   * WebSocket 读取循环
   */
  async loopReader(): Promise<void> {
    while (this.receivedCloseCode === -1) {
      try {
        await this.reader!.processNextFrame();
      } catch (e) {
        this.failWebSocket(e as Error);
        break;
      }
    }
  }

  /**
   * 发送文本消息
   */
  async send(data: string): Promise<boolean>;
  /**
   * 发送二进制消息
   */
  async send(data: ArrayBuffer): Promise<boolean>;
  async send(data: string | ArrayBuffer): Promise<boolean> {
    const formatOpcode = typeof data === 'string' ? 
      WebSocketProtocol.OPCODE_TEXT : 
      WebSocketProtocol.OPCODE_BINARY;
    
    return this.sendInternal(data, formatOpcode);
  }

  /**
   * 内部发送方法（对应 Kotlin 的 private send）
   */
  private sendInternal(data: string | ArrayBuffer, formatOpcode: number): boolean {
    // synchronized 块
    if (this.failed || this.enqueuedClose) {
      return false;
    }

    // 计算数据大小
    const dataSize = typeof data === 'string' ? 
      new util.TextEncoder().encodeInto(data).length : 
      data.byteLength;

    // 检查队列大小
    if (this.queueSizeValue + dataSize > RealWebSocket.MAX_QUEUE_SIZE) {
      this.close(WebSocketProtocol.CLOSE_CLIENT_GOING_AWAY, null);
      return false;
    }

    // 加入队列
    this.queueSizeValue += dataSize;
    this.messageAndCloseQueue.push(new Message(formatOpcode, data));
    this.runWriter();
    return true;
  }

  /**
   * 发送 Pong（对应 Kotlin 的 pong 方法）
   */
  pong(payload: ArrayBuffer): boolean {
    // synchronized 块
    if (this.failed || (this.enqueuedClose && this.messageAndCloseQueue.length === 0)) {
      return false;
    }

    // pongQueue.add(payload)
    // runWriter()
    // 注意：当前实现在 onReadPing 中直接发送 Pong，这里保持空实现
    return true;
  }

  /**
   * 关闭 WebSocket
   */
  async close(code: number, reason?: string): Promise<boolean> {
    return this.closeInternal(code, reason || "", RealWebSocket.CANCEL_AFTER_CLOSE_MILLIS);
  }

  /**
   * 内部关闭方法
   */
  private async closeInternal(
    code: number,
    reason: string,
    cancelAfterCloseMillis: number
  ): Promise<boolean> {
    // 验证关闭码
    try {
      WebSocketProtocol.validateCloseCode(code);
    } catch (e) {
      throw new IllegalArgumentException(`Invalid close code: ${code}`);
    }

    // 验证关闭原因长度
    const reasonBytes = new util.TextEncoder().encodeInto(reason);
    if (reasonBytes.length > WebSocketProtocol.CLOSE_MESSAGE_MAX) {
      throw new IllegalArgumentException(`Close reason too long: ${reasonBytes.length}`);
    }

    if (this.failed || this.enqueuedClose) {
      return false;
    }

    // 标记正在关闭
    this.enqueuedClose = true;

    // 加入关闭消息到队列
    this.messageAndCloseQueue.push(new Close(code, reason, cancelAfterCloseMillis));

    // 调度写入任务（非阻塞）
    this.runWriter();
    return true;
  }

  /**
   * 取消连接
   */
  cancel(): void {
    if (this.call) {
      this.call.cancel();
    }
  }

  /**
   * 调度写入任务（对应 Kotlin 的 runWriter）
   */
  private runWriter(): void {
    // 如果写入任务已在运行，跳过（避免并发冲突）
    if (this.isWriterRunning) {
      return;
    }
    
    // 如果有待发送的消息，启动写入任务
    if (this.messageAndCloseQueue.length > 0) {
      this.executeWriterTask();
    }
  }

  /**
   * 执行写入任务（对应 Kotlin 的 WriterTask.runOnce）
   */
  private async executeWriterTask(): Promise<void> {
    // 设置运行状态
    this.isWriterRunning = true;
    
    try {
      while (await this.writeOneFrame()) {
        // 继续写入
      }
    } catch (e) {
      this.failWebSocket(e as Error);
    } finally {
      // 清除运行状态
      this.isWriterRunning = false;
      
      // 如果队列中还有消息，继续处理
      if (this.messageAndCloseQueue.length > 0 && !this.failed) {
        this.runWriter();
      }
    }
  }

  /**
   * 写入单个帧（对应 Kotlin 的 writeOneFrame）
   */
  private async writeOneFrame(): Promise<boolean> {
    let writer: WebSocketWriter | null = null;
    let messageOrClose: Message | Close | null = null;
    let receivedCloseCode = -1;
    let receivedCloseReason = '';
    let streamsToClose: Streams | null = null;
    let readerToClose: WebSocketReader | null = null;
    let writerToClose: WebSocketWriter | null = null;

    // synchronized 块
    if (this.failed) {
      return false;
    }

    writer = this.writer;
    messageOrClose = this.messageAndCloseQueue.shift() || null;
    
    if (messageOrClose instanceof Close) {
      receivedCloseCode = this.receivedCloseCode;
      receivedCloseReason = this.receivedCloseReason;
      if (receivedCloseCode !== -1) {
        streamsToClose = this.streams;
        this.streams = null;
        readerToClose = this.reader;
        this.reader = null;
        writerToClose = this.writer;
        this.writer = null;
        // taskQueue.shutdown()
        if (this.pingIntervalHandle) {
          clearInterval(this.pingIntervalHandle);
          this.pingIntervalHandle = null;
        }
      } else {
        // 调度取消任务
        const cancelAfterCloseMillis = messageOrClose.cancelAfterCloseMillis;
        setTimeout(() => {
          this.cancel();
        }, cancelAfterCloseMillis);
      }
    } else if (messageOrClose === null) {
      return false; // 队列为空
    }

    try {
      if (messageOrClose instanceof Message) {
        await writer!.writeMessageFrame(
          messageOrClose.formatOpcode,
          messageOrClose.data
        );
        this.queueSizeValue -= (typeof messageOrClose.data === 'string' ? 
          new util.TextEncoder().encodeInto(messageOrClose.data).length : 
          messageOrClose.data.byteLength);
      } else if (messageOrClose instanceof Close) {
        await writer!.writeClose(messageOrClose.code, messageOrClose.reason);

        if (streamsToClose !== null) {
          this.listener.onClosed(this, receivedCloseCode, receivedCloseReason);
        }
      }

      return true;
    } finally {
      if (streamsToClose) await streamsToClose.close();
      readerToClose?.close();
      writerToClose?.close();
    }
  }

  /**
   * 调度 Ping
   */
  private schedulePing(): void {
    if (this.pingIntervalMillis <= 0) return;
    this.pingIntervalHandle = setInterval(() => {
      // 防止并发执行（如果上一次还没完成）
      if (!this.writingPing) {
        // 不要阻塞定时器，让 writePing 异步执行
        this.writePing().catch(e => {
          LogUtil.error(`[WebSocket] Ping 定时器捕获错误:` + JSON.stringify(e));
        });
      } else {
        LogUtil.warn(`[WebSocket] 跳过本次 Ping（上一次还在执行中）`);
      }
    }, this.pingIntervalMillis);
  }

  /**
   * 发送 Ping
   */
  private async writePing(): Promise<void> {
    if (this.failed || !this.writer || this.writingPing) return;

    // 检查是否有未响应的 Pong（容忍6次=30秒，适应HarmonyOS socket.send()阻塞）
    if (this.awaitingPong) {
      this.missedPongCount++;
      // HarmonyOS socket.send() 会阻塞6-20秒，增加容忍度到6次（30秒）
      if (this.missedPongCount >= 6) {
        this.failWebSocket(new SocketTimeoutException(
          `Pong timeout after ${this.sentPingCount} pings`
        ));
        return;
      }
    }

    this.writingPing = true;
    try {
      // 先发送 Ping，成功后再更新状态（防止异步时序问题）
      await this.writer.writePing(new Uint8Array(0));
      this.sentPingCount++;
      this.awaitingPong = true;
    } catch (e) {
      this.failWebSocket(e as Error);
    } finally {
      this.writingPing = false;
    }
  }

  /**
   * WebSocket 失败处理
   */
  async failWebSocket(error: Error, response?: Response): Promise<void> {
    if (this.failed) return;

    this.failed = true;

    // 停止 Ping 定时器
    if (this.pingIntervalHandle) {
      clearInterval(this.pingIntervalHandle);
      this.pingIntervalHandle = null;
    }

    // 重置心跳状态
    this.awaitingPong = false;
    this.writingPing = false;
    this.missedPongCount = 0;

    // 关闭流
    if (this.streams) {
      await this.streams.close();
      this.streams = null;
    }

    // 关闭读写器
    if (this.reader) {
      this.reader.close();
      this.reader = null;
    }

    if (this.writer) {
      this.writer.close();
      this.writer = null;
    }

    // 通知监听器
    this.listener.onFailure(this, error, response);
  }

  // ========== FrameCallback 实现 ==========

  onReadMessage(data: string | ArrayBuffer): void {
    this.listener.onMessage(this, data);
  }

  onReadPing(payload: Uint8Array): void {
    // 收到 Ping，发送 Pong
    if (!this.failed && this.writer) {
      this.writer.writePong(payload).catch(e => {
        this.failWebSocket(e as Error);
      });
    }
  }

  onReadPong(payload: Uint8Array): void {
    // 收到 Pong，重置等待状态
    this.receivedPongCount++;
    this.awaitingPong = false;
    this.missedPongCount = 0;  // 重置连续未响应计数
  }

  async onReadClose(code: number, reason: string): Promise<void> {
    if (code === -1) {
      throw new IllegalArgumentException('code == -1');
    }

    let toClose: Streams | null = null;
    let readerToClose: WebSocketReader | null = null;
    let writerToClose: WebSocketWriter | null = null;

    // synchronized 块
    if (this.receivedCloseCode !== -1) {
      throw new IllegalStateException('already closed');
    }
    this.receivedCloseCode = code;
    this.receivedCloseReason = reason;
    if (this.enqueuedClose && this.messageAndCloseQueue.length === 0) {
      toClose = this.streams;
      this.streams = null;
      readerToClose = this.reader;
      this.reader = null;
      writerToClose = this.writer;
      this.writer = null;
      // taskQueue.shutdown() - 停止 Ping 定时器
      if (this.pingIntervalHandle) {
        clearInterval(this.pingIntervalHandle);
        this.pingIntervalHandle = null;
      }
    }

    try {
      this.listener.onClosing(this, code, reason);

      if (toClose !== null) {
        this.listener.onClosed(this, code, reason);
      }
    } finally {
      if (toClose) await toClose.close();
      readerToClose?.close();
      writerToClose?.close();
    }
  }

  // ========== Ping 统计 ==========

  getSentPingCount(): number {
    return this.sentPingCount;
  }

  getReceivedPingCount(): number {
    // 在当前实现中，我们不单独统计收到的 Ping
    return 0;
  }

  getReceivedPongCount(): number {
    return this.receivedPongCount;
  }
}

/**
 * WebSocket 握手回调
 */
class WebSocketCallback implements Callback {
  private readonly webSocket: RealWebSocket;
  private readonly webSocketKey: string;

  constructor(webSocket: RealWebSocket, webSocketKey: string) {
    this.webSocket = webSocket;
    this.webSocketKey = webSocketKey;
  }

  onFailure(call: Call, error: Error): void {
    this.webSocket.failWebSocket(error);
  }

  async onResponse(call: Call, response: Response): Promise<void> {
    const exchange = response.exchange;
    let streams: Streams | null = null;

    try {
      // 验证握手响应
      await this.webSocket.checkUpgradeSuccess(response, this.webSocketKey);
      // 通过 newWebSocketStreams 获取流（阻止连接被回收）
      streams = await exchange.newWebSocketStreams();
    } catch (e) {
      exchange?.webSocketUpgradeFailed()
      // 握手失败，清理资源
      await this.webSocket.failWebSocket(e as Error, response);
      response.body?.close();
      return;
    }

    // 解析扩展头
    const extensions = WebSocketExtensions.parse(response.headers);
    this.webSocket.extensions = extensions;

    // 如果扩展无效，发起优雅关闭
    if (!extensions.isValid()) {
      // 清空消息队列，不传输任何消息
      this.webSocket.messageAndCloseQueue = [];
      await this.webSocket.close(1010, 'unexpected Sec-WebSocket-Extensions in response header');
      return;
    }

    // 初始化 Reader 和 Writer
    const streamsWrapper = new Streams(streams.source, streams.sink);
    this.webSocket.initReaderAndWriter(streamsWrapper, extensions);

    // 通知监听器连接已打开
    this.webSocket.listener.onOpen(this.webSocket, response);
    
    // 启动读取循环（对应 Kotlin 的 loopReader 调用）
    // 注意：此处不需要 await，因为 loopReader 是一个长期运行的循环
    // 在 Kotlin 中也是异步执行，不阻塞 onResponse 返回
    this.webSocket.loopReader().catch(async (e: Error) => {
      await this.webSocket.failWebSocket(e);
    });
  }
}

/**
 * 消息类（对应 Kotlin 的 Message）
 */
class Message {
  readonly formatOpcode: number;
  readonly data: string | ArrayBuffer;

  constructor(formatOpcode: number, data: string | ArrayBuffer) {
    this.formatOpcode = formatOpcode;
    this.data = data;
  }
}

/**
 * 关闭类
 */
class Close {
  readonly code: number;
  readonly reason: string;
  readonly cancelAfterCloseMillis: number;

  constructor(code: number, reason: string, cancelAfterCloseMillis: number) {
    this.code = code;
    this.reason = reason;
    this.cancelAfterCloseMillis = cancelAfterCloseMillis;
  }
}
