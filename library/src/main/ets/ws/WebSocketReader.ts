
import { IOException, ProtocolException } from '../Error/error';
import { WebSocketProtocol } from './WebSocketProtocol';
import { MessageInflater } from './MessageInflater';
import { util } from '@kit.ArkTS';
import { BufferedSource } from '../okio/BufferedSource';

/**
 * WebSocket 帧读取器
 * 
 * 符合 RFC 6455 标准的 WebSocket 帧读取和解析
 * 此类不是线程安全的
 */
export class WebSocketReader {
  private readonly isClient: boolean;
  private readonly source: BufferedSource;
  private readonly frameCallback: FrameCallback;
  private readonly perMessageDeflate: boolean;
  private readonly noContextTakeover: boolean;

  private closed: boolean = false;

  // 当前帧的状态数据
  private opcode: number = 0;
  private frameLength: number = 0;
  private isFinalFrame: boolean = false;
  private isControlFrame: boolean = false;
  private readingCompressedMessage: boolean = false;

  // 缓冲区
  private controlFrameBuffer: Uint8Array = new Uint8Array(0);
  private messageFrameBuffer: Uint8Array = new Uint8Array(0);

  // 懒加载的消息解压缩器
  private messageInflater: MessageInflater | null = null;

  // 掩码（仅服务器需要）
  private readonly maskKey: Uint8Array | null;

  // 读取缓冲区
  private readBuffer: Uint8Array = new Uint8Array(0);
  private readBufferOffset: number = 0;

  constructor(
    isClient: boolean,
    source: BufferedSource,
    frameCallback: FrameCallback,
    perMessageDeflate: boolean,
    noContextTakeover: boolean
  ) {
    this.isClient = isClient;
    this.source = source;
    this.frameCallback = frameCallback;
    this.perMessageDeflate = perMessageDeflate;
    this.noContextTakeover = noContextTakeover;
    this.maskKey = isClient ? null : new Uint8Array(4);
  }

  /**
   * 处理下一个协议帧
   */
  async processNextFrame(): Promise<void> {
    await this.readHeader();
    
    if (this.isControlFrame) {
      await this.readControlFrame();
    } else {
      await this.readMessageFrame();
    }
  }

  /**
   * 读取帧头
   */
  private async readHeader(): Promise<void> {
    if (this.closed) {
      throw new IOException('closed');
    }

    // 读取第一个字节 (FIN, RSV, OPCODE)
    const b0 = await this.readByte();

    this.opcode = b0 & WebSocketProtocol.B0_MASK_OPCODE;
    this.isFinalFrame = (b0 & WebSocketProtocol.B0_FLAG_FIN) !== 0;
    this.isControlFrame = (b0 & WebSocketProtocol.OPCODE_FLAG_CONTROL) !== 0;

    // 控制帧必须是最终帧
    if (this.isControlFrame && !this.isFinalFrame) {
      throw new ProtocolException('Control frames must be final.');
    }

    // 检查 RSV1 标志（压缩）
    const reservedFlag1 = (b0 & WebSocketProtocol.B0_FLAG_RSV1) !== 0;
    if (this.opcode === WebSocketProtocol.OPCODE_TEXT || 
        this.opcode === WebSocketProtocol.OPCODE_BINARY) {
      if (reservedFlag1) {
        if (!this.perMessageDeflate) {
          throw new ProtocolException('Unexpected rsv1 flag');
        }
        this.readingCompressedMessage = true;
      } else {
        this.readingCompressedMessage = false;
      }
    } else {
      if (reservedFlag1) {
        throw new ProtocolException('Unexpected rsv1 flag');
      }
    }

    // 检查 RSV2 和 RSV3 标志（必须为 0）
    const reservedFlag2 = (b0 & WebSocketProtocol.B0_FLAG_RSV2) !== 0;
    if (reservedFlag2) {
      throw new ProtocolException('Unexpected rsv2 flag');
    }

    const reservedFlag3 = (b0 & WebSocketProtocol.B0_FLAG_RSV3) !== 0;
    if (reservedFlag3) {
      throw new ProtocolException('Unexpected rsv3 flag');
    }

    // 读取第二个字节 (MASK, LENGTH)
    const b1 = await this.readByte();

    const isMasked = (b1 & WebSocketProtocol.B1_FLAG_MASK) !== 0;
    
    // 验证掩码：客户端接收的必须不带掩码，服务器接收的必须带掩码
    if (isMasked === this.isClient) {
      throw new ProtocolException(
        this.isClient ?
          'Server-sent frames must not be masked.' :
          'Client-sent frames must be masked.'
      );
    }

    // 获取帧长度
    this.frameLength = b1 & WebSocketProtocol.B1_MASK_LENGTH;
    
    if (this.frameLength === WebSocketProtocol.PAYLOAD_SHORT) {
      // 16位长度
      const high = await this.readByte();
      const low = await this.readByte();
      this.frameLength = (high << 8) | low;
    } else if (this.frameLength === WebSocketProtocol.PAYLOAD_LONG) {
      // 64位长度（JavaScript 最大安全整数）
      const bytes = await this.readBytes(8);
      const view = new DataView(bytes.buffer);
      const high = view.getUint32(0);
      const low = view.getUint32(4);
      
      if (high > 0x1FFFFF) { // 超过 JavaScript 安全整数范围
        throw new ProtocolException(`Frame length too large: ${high}`);
      }
      
      this.frameLength = (high * 0x100000000) + low;
    }

    // 控制帧长度限制
    if (this.isControlFrame && this.frameLength > WebSocketProtocol.PAYLOAD_BYTE_MAX) {
      throw new ProtocolException(
        `Control frame must be less than ${WebSocketProtocol.PAYLOAD_BYTE_MAX}B.`
      );
    }

    // 读取掩码密钥
    if (isMasked && this.maskKey) {
      const mask = await this.readBytes(4);
      this.maskKey.set(mask);
    }
  }

  /**
   * 读取控制帧
   */
  private async readControlFrame(): Promise<void> {
    this.controlFrameBuffer = new Uint8Array(0);

    if (this.frameLength > 0) {
      this.controlFrameBuffer = await this.readBytes(this.frameLength);

      // 解除掩码（如果是服务器）
      if (!this.isClient && this.maskKey) {
        WebSocketProtocol.toggleMask(this.controlFrameBuffer, this.maskKey);
      }
    }

    switch (this.opcode) {
      case WebSocketProtocol.OPCODE_CONTROL_PING:
        this.frameCallback.onReadPing(this.controlFrameBuffer);
        break;

      case WebSocketProtocol.OPCODE_CONTROL_PONG:
        this.frameCallback.onReadPong(this.controlFrameBuffer);
        break;

      case WebSocketProtocol.OPCODE_CONTROL_CLOSE:
        let code = WebSocketProtocol.CLOSE_NO_STATUS_CODE;
        let reason = '';

        const bufferSize = this.controlFrameBuffer.length;
        if (bufferSize === 1) {
          throw new ProtocolException('Malformed close payload length of 1.');
        } else if (bufferSize > 0) {
          // 读取关闭码（2字节）
          const view = new DataView(this.controlFrameBuffer.buffer);
          code = view.getUint16(0);
          
          // 读取关闭原因（UTF-8字符串）
          if (bufferSize > 2) {
            const reasonBytes = this.controlFrameBuffer.slice(2);
            reason = new util.TextDecoder().decodeWithStream(reasonBytes);
          }

          // 验证关闭码
          const codeError = WebSocketProtocol.closeCodeExceptionMessage(code);
          if (codeError) {
            throw new ProtocolException(codeError);
          }
        }

        await this.frameCallback.onReadClose(code, reason);
        this.closed = true;
        break;

      default:
        throw new ProtocolException(`Unknown control opcode: 0x${this.opcode.toString(16)}`);
    }
  }

  /**
   * 读取消息帧
   */
  private async readMessageFrame(): Promise<void> {
    if (this.opcode !== WebSocketProtocol.OPCODE_TEXT && 
        this.opcode !== WebSocketProtocol.OPCODE_BINARY) {
      throw new ProtocolException(`Unknown opcode: 0x${this.opcode.toString(16)}`);
    }

    await this.readMessage();

    // 解压缩消息（如果启用）
    if (this.readingCompressedMessage) {
      if (!this.messageInflater) {
        this.messageInflater = new MessageInflater(this.noContextTakeover);
      }

      // 修复：使用 slice(0) 创建真正的 ArrayBuffer
      const bufferCopy = this.messageFrameBuffer.buffer.slice(0) as ArrayBuffer;
      const decompressed = this.messageInflater.inflate(bufferCopy);
      this.messageFrameBuffer = new Uint8Array(decompressed);
    }

    // 回调通知
    if (this.opcode === WebSocketProtocol.OPCODE_TEXT) {
      const text = new util.TextDecoder().decodeWithStream(this.messageFrameBuffer);
      this.frameCallback.onReadMessage(text);
    } else {
      // 修复：使用 slice(0) 创建真正的 ArrayBuffer
      this.frameCallback.onReadMessage(this.messageFrameBuffer.buffer.slice(0) as ArrayBuffer);
    }
  }

  /**
   * 读取完整的消息（可能跨多个帧）
   */
  private async readMessage(): Promise<void> {
    this.messageFrameBuffer = new Uint8Array(0);

    while (true) {
      if (this.closed) {
        throw new IOException('closed');
      }

      if (this.frameLength > 0) {
        const frameData = await this.readBytes(this.frameLength);

        // 解除掩码（如果是服务器）
        if (!this.isClient && this.maskKey) {
          WebSocketProtocol.toggleMask(frameData, this.maskKey);
        }

        // 追加到消息缓冲区
        this.messageFrameBuffer = this.concatenateBuffers(
          this.messageFrameBuffer,
          frameData
        );
      }

      if (this.isFinalFrame) {
        break; // 消息完成
      }

      // 读取继续帧
      await this.readUntilNonControlFrame();

      if (this.opcode !== WebSocketProtocol.OPCODE_CONTINUATION) {
        throw new ProtocolException(
          `Expected continuation opcode. Got: 0x${this.opcode.toString(16)}`
        );
      }
    }
  }

  /**
   * 读取帧头并处理控制帧，直到遇到非控制帧
   */
  private async readUntilNonControlFrame(): Promise<void> {
    while (!this.closed) {
      await this.readHeader();
      
      if (!this.isControlFrame) {
        break;
      }
      
      await this.readControlFrame();
    }
  }

  /**
   * 从流中读取一个字节
   */
  private async readByte(): Promise<number> {
    if (this.readBufferOffset >= this.readBuffer.length) {
      // 缓冲区已空，从 source 读取更多数据
      // 关键修复：只请求 1 个字节，让 BufferedSource 返回可用数据
      const buffer = new Uint8Array(8192); // 缓冲区大小可以是8192
      const bytesRead = await this.source.read(buffer, 1); // 但只请求1字节
      
      if (bytesRead === -1) {
        throw new IOException('Unexpected end of stream');
      }

      // 调整缓冲区大小为实际读取的字节数
      this.readBuffer = buffer.slice(0, bytesRead);
      this.readBufferOffset = 0;
    }

    return this.readBuffer[this.readBufferOffset++];
  }

  /**
   * 从流中读取指定字节数
   */
  private async readBytes(length: number): Promise<Uint8Array> {
    const result = new Uint8Array(length);
    let offset = 0;

    while (offset < length) {
      // 从缓冲区复制可用数据
      const available = this.readBuffer.length - this.readBufferOffset;
      const needed = length - offset;
      const toCopy = Math.min(available, needed);

      if (toCopy > 0) {
        result.set(
          this.readBuffer.subarray(
            this.readBufferOffset,
            this.readBufferOffset + toCopy
          ),
          offset
        );
        this.readBufferOffset += toCopy;
        offset += toCopy;
      }

      // 如果还需要更多数据
      if (offset < length) {
        const remaining = length - offset;
        // 关键修复：只请求实际需要的字节数，让 BufferedSource 尽快返回
        const buffer = new Uint8Array(Math.max(remaining, 8192));
        const bytesRead = await this.source.read(buffer, remaining); // 请求 remaining 而不是 bufferSize
        
        if (bytesRead === -1) {
          throw new IOException('Unexpected end of stream');
        }
        
        // 调整缓冲区大小为实际读取的字节数
        this.readBuffer = buffer.slice(0, bytesRead);
        this.readBufferOffset = 0;
      }
    }

    return result;
  }

  /**
   * 连接两个 Uint8Array
   */
  private concatenateBuffers(a: Uint8Array, b: Uint8Array): Uint8Array {
    const result = new Uint8Array(a.length + b.length);
    result.set(a, 0);
    result.set(b, a.length);
    return result;
  }

  /**
   * 关闭读取器
   */
  close(): void {
    if (this.messageInflater) {
      this.messageInflater.close();
    }
    this.closed = true;
  }
}

/**
 * WebSocket 帧回调接口
 */
export interface FrameCallback {
  /**
   * 接收到文本消息
   */
  onReadMessage(text: string): void;

  /**
   * 接收到二进制消息
   */
  onReadMessage(bytes: ArrayBuffer): void;

  /**
   * 接收到 Ping 帧
   */
  onReadPing(payload: Uint8Array): void;

  /**
   * 接收到 Pong 帧
   */
  onReadPong(payload: Uint8Array): void;

  /**
   * 接收到关闭帧
   */
  onReadClose(code: number, reason: string): Promise<void>;
}
