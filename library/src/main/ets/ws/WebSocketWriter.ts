
import { IOException } from '../Error/error';
import { WebSocketProtocol } from './WebSocketProtocol';
import { MessageDeflater } from './MessageDeflater';
import { util } from '@kit.ArkTS';
import cryptoFramework from '@ohos.security.cryptoFramework';
import { BufferedSink } from '../okio/BufferedSink';

/**
 * WebSocket 帧写入器
 * 
 * 符合 RFC 6455 标准的 WebSocket 帧编码和写入
 * 此类不是线程安全的
 */
export class WebSocketWriter {
  private readonly isClient: boolean;
  private readonly sink: BufferedSink;
  private readonly random: cryptoFramework.Random;

  private writerClosed: boolean = false;

  // 压缩配置
  private readonly perMessageDeflate: boolean;
  private readonly noContextTakeover: boolean;
  private messageDeflater: MessageDeflater | null = null;

  // 活动写入器标记（确保一次只写一条消息）
  private activeWriter: boolean = false;

  // 掩码密钥（客户端需要）
  private readonly maskKey: Uint8Array | null;

  // 写缓冲区
  private writeBuffer: Uint8Array = new Uint8Array(8192);
  private writeBufferOffset: number = 0;

  constructor(
    isClient: boolean,
    sink: BufferedSink,
    random: cryptoFramework.Random,
    perMessageDeflate: boolean,
    noContextTakeover: boolean
  ) {
    this.isClient = isClient;
    this.sink = sink;
    this.random = random;
    this.perMessageDeflate = perMessageDeflate;
    this.noContextTakeover = noContextTakeover;
    this.maskKey = isClient ? new Uint8Array(4) : null;
  }

  /**
   * 写入消息帧（对应 Kotlin 的 writeMessageFrame(formatOpcode: Int, data: ByteString)）
   */
  async writeMessageFrame(formatOpcode: number, data: string | ArrayBuffer): Promise<void> {
    if (this.writerClosed) {
      throw new IOException('closed');
    }

    let payload: Uint8Array;

    if (typeof data === 'string') {
      // 文本消息
      payload = new util.TextEncoder().encodeInto(data);
    } else {
      // 二进制消息
      payload = new Uint8Array(data);
    }

    // 压缩消息（如果启用且消息足够大）
    let deflated = false;
    if (this.perMessageDeflate && 
        payload.length >= MessageDeflater.DEFAULT_MINIMUM_DEFLATE_SIZE) {
      if (!this.messageDeflater) {
        this.messageDeflater = new MessageDeflater(this.noContextTakeover);
      }
      
      // 修复：使用 slice(0) 创建真正的 ArrayBuffer
      const compressed = this.messageDeflater.deflate(payload.buffer.slice(0) as ArrayBuffer);
      payload = new Uint8Array(compressed);
      deflated = true;
    }

    // 写入帧
    await this.writeFrame(formatOpcode, payload, true, deflated);
  }

  /**
   * 写入 Ping 帧
   */
  async writePing(payload: Uint8Array): Promise<void> {
    await this.writeControlFrame(WebSocketProtocol.OPCODE_CONTROL_PING, payload);
  }

  /**
   * 写入 Pong 帧
   */
  async writePong(payload: Uint8Array): Promise<void> {
    await this.writeControlFrame(WebSocketProtocol.OPCODE_CONTROL_PONG, payload);
  }

  /**
   * 写入关闭帧
   */
  async writeClose(code: number, reason: string | null): Promise<void> {
    let payload = new Uint8Array(0);

    if (code !== 0) {
      // 验证关闭码
      const codeError = WebSocketProtocol.closeCodeExceptionMessage(code);
      if (codeError) {
        throw new IOException(codeError);
      }

      // 编码关闭帧负载：2字节状态码 + UTF-8原因
      const reasonBytes = reason ? new util.TextEncoder().encodeInto(reason) : new Uint8Array(0);
      payload = new Uint8Array(2 + reasonBytes.length);
      
      // 写入关闭码（大端序）
      const view = new DataView(payload.buffer);
      view.setUint16(0, code, false);
      
      // 写入原因
      if (reasonBytes.length > 0) {
        payload.set(reasonBytes, 2);
      }
    }

    try {
      await this.writeControlFrame(WebSocketProtocol.OPCODE_CONTROL_CLOSE, payload);
    } finally {
      this.writerClosed = true;
    }
  }

  /**
   * 写入控制帧
   */
  private async writeControlFrame(opcode: number, payload: Uint8Array): Promise<void> {
    if (this.writerClosed) {
      throw new IOException('closed');
    }

    // 控制帧长度限制
    if (payload.length > WebSocketProtocol.PAYLOAD_BYTE_MAX) {
      throw new IOException(
        `Control frame payload must be less than ${WebSocketProtocol.PAYLOAD_BYTE_MAX}B.`
      );
    }

    await this.writeFrame(opcode, payload, true, false);
  }

  /**
   * 写入 WebSocket 帧
   * 
   * @param opcode 操作码
   * @param payload 负载数据
   * @param isFinalFrame 是否最终帧
   * @param compressed 是否压缩
   */
  private async writeFrame(
    opcode: number,
    payload: Uint8Array,
    isFinalFrame: boolean,
    compressed: boolean
  ): Promise<void> {
    // 移除 activeWriter 检查
    // RealWebSocket 的队列机制和 isWriterRunning 标志已经保证了顺序执行
    // 不需要在这里再次检查，否则会导致快速连续调用 send() 和 close() 时冲突
    
    this.activeWriter = true;

    try {
      // 重置写缓冲区
      this.writeBufferOffset = 0;

      // 第一个字节：FIN, RSV, OPCODE
      let b0 = opcode;
      if (isFinalFrame) {
        b0 |= WebSocketProtocol.B0_FLAG_FIN;
      }
      if (compressed) {
        b0 |= WebSocketProtocol.B0_FLAG_RSV1;
      }
      this.writeByte(b0);

      // 第二个字节：MASK, LENGTH
      const length = payload.length;
      let b1 = 0;
      
      if (this.isClient) {
        b1 |= WebSocketProtocol.B1_FLAG_MASK;
      }

      if (length <= WebSocketProtocol.PAYLOAD_BYTE_MAX) {
        // 7位长度
        b1 |= length;
        this.writeByte(b1);
      } else if (length <= 0xFFFF) {
        // 16位长度
        b1 |= WebSocketProtocol.PAYLOAD_SHORT;
        this.writeByte(b1);
        this.writeByte((length >> 8) & 0xFF);
        this.writeByte(length & 0xFF);
      } else {
        // 64位长度
        b1 |= WebSocketProtocol.PAYLOAD_LONG;
        this.writeByte(b1);
        
        // JavaScript 安全整数最大 2^53-1，分成高低32位
        const high = Math.floor(length / 0x100000000);
        const low = length & 0xFFFFFFFF;
        
        this.writeByte((high >> 24) & 0xFF);
        this.writeByte((high >> 16) & 0xFF);
        this.writeByte((high >> 8) & 0xFF);
        this.writeByte(high & 0xFF);
        this.writeByte((low >> 24) & 0xFF);
        this.writeByte((low >> 16) & 0xFF);
        this.writeByte((low >> 8) & 0xFF);
        this.writeByte(low & 0xFF);
      }

      // 写入掩码密钥和负载
      if (this.isClient && this.maskKey) {
        // 生成随机掩码密钥
        await this.generateMaskKey();
        this.writeBytes(this.maskKey);

        // 掩码处理负载并写入
        const maskedPayload = new Uint8Array(payload);
        WebSocketProtocol.toggleMask(maskedPayload, this.maskKey);
        this.writeBytes(maskedPayload);
      } else {
        // 服务器发送不带掩码
        this.writeBytes(payload);
      }

      // 刷新缓冲区
      await this.flush();

    } finally {
      this.activeWriter = false;
    }
  }

  /**
   * 生成随机掩码密钥
   */
  private async generateMaskKey(): Promise<void> {
    if (!this.maskKey) {
      return;
    }

    try {
      // 使用 HarmonyOS cryptoFramework 生成安全随机数
      const randomBytes = await this.random.generateRandom(4);
      this.maskKey.set(new Uint8Array(randomBytes.data.buffer));
    } catch (e) {
      // 降级到 Math.random（不够安全但可用）
      for (let i = 0; i < 4; i++) {
        this.maskKey[i] = Math.floor(Math.random() * 256);
      }
    }
  }

  /**
   * 写入单个字节到缓冲区
   */
  private writeByte(byte: number): void {
    this.ensureCapacity(1);
    this.writeBuffer[this.writeBufferOffset++] = byte & 0xFF;
  }

  /**
   * 写入字节数组到缓冲区
   */
  private writeBytes(bytes: Uint8Array): void {
    this.ensureCapacity(bytes.length);
    this.writeBuffer.set(bytes, this.writeBufferOffset);
    this.writeBufferOffset += bytes.length;
  }

  /**
   * 确保缓冲区容量
   */
  private ensureCapacity(needed: number): void {
    const available = this.writeBuffer.length - this.writeBufferOffset;
    
    if (available < needed) {
      // 扩展缓冲区
      const newSize = Math.max(
        this.writeBuffer.length * 2,
        this.writeBufferOffset + needed
      );
      
      const newBuffer = new Uint8Array(newSize);
      newBuffer.set(this.writeBuffer);
      this.writeBuffer = newBuffer;
    }
  }

  /**
   * 刷新缓冲区到输出流
   */
  private async flush(): Promise<void> {
    if (this.writeBufferOffset > 0) {
      const data = this.writeBuffer.slice(0, this.writeBufferOffset);
      await this.sink.write(data);
      this.writeBufferOffset = 0;
    }
    // 🔥 关键修复：必须调用 sink.flush() 才能真正发送到 socket
    await this.sink.flush();
  }

  /**
   * 获取可写流（用于流式传输大消息）
   * 返回用于写入帧负载的流
   */
  newMessageSink(formatOpcode: number, contentLength: number): MessageSink {
    if (this.activeWriter) {
      throw new IOException('Another message writer is active. Did you call close()?');
    }
    this.activeWriter = true;

    return new MessageSink(this, formatOpcode, contentLength);
  }

  /**
   * 关闭写入器
   */
  close(): void {
    if (this.messageDeflater) {
      this.messageDeflater.close();
    }
    this.writerClosed = true;
  }
}

/**
 * 消息流式写入器
 * 用于流式传输大消息
 */
export class MessageSink {
  private readonly writer: WebSocketWriter;
  private readonly formatOpcode: number;
  private contentLength: number;
  private closed: boolean = false;

  constructor(writer: WebSocketWriter, formatOpcode: number, contentLength: number) {
    this.writer = writer;
    this.formatOpcode = formatOpcode;
    this.contentLength = contentLength;
  }

  /**
   * 写入数据到消息流
   */
  async write(data: Uint8Array): Promise<void> {
    if (this.closed) {
      throw new IOException('closed');
    }

    if (data.length > this.contentLength) {
      throw new IOException('Data exceeds content length');
    }

    // TODO: 实现流式写入逻辑
    // 这里需要将数据分片并写入多个帧
    this.contentLength -= data.length;
  }

  /**
   * 关闭消息流
   */
  async close(): Promise<void> {
    if (!this.closed) {
      this.closed = true;
      // @ts-ignore - 访问私有属性
      this.writer.activeWriter = false;
    }
  }
}
