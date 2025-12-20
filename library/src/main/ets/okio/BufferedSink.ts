
import { buffer, util } from "@kit.ArkTS";
import { socket } from "@kit.NetworkKit";
import { BusinessError } from "@kit.BasicServicesKit";
import { Sink } from "./Sink";
import { IOException, SocketTimeoutException, createSocketException, isBusinessError } from "../Error/error";
import { LogUtil } from "../utils/LogUtils";
import { Timeout } from "./Timeout";

// import { Sink } from "./Sink";

/**
 * 基于 ArrayBuffer 的缓冲写入流
 */
export class BufferedSink implements Sink{
  private buf: ArrayBuffer;
  private view: Uint8Array;
  private pos: number = 0;
  rawSocket: socket.TCPSocket = null;
  sslSocket: socket.TLSSocket = null;
  // private isClosed: boolean = false;
  
  /** 超时管理对象 */
  private _timeout: Timeout = new Timeout();

  /**
   * 构造函数
   * @param socket - 已连接的 Socket 实例
   * @param capacity - 缓冲区大小（字节），默认 8192
   */
  constructor(rawSocket?: socket.TCPSocket, sslSocket?: socket.TLSSocket, capacity: number = 8192) {
    this.rawSocket = rawSocket
    this.sslSocket = sslSocket
    this.buf = new ArrayBuffer(capacity);
    this.view = new Uint8Array(this.buf);
  }

  buffer(): Sink {
    return this;
  }

  /**
   * 将数据写入缓冲区
   * @param data Uint8Array 或 string
   * @throws 如果数据超出缓冲区剩余空间或超时
   */
  async write(data: Uint8Array | string, byteCount?: number) {
    // 检查超时
    this._timeout.throwIfReached();
    
    // if (this.isClosed) {
    //   throw new Error('BufferedSocketSink is closed');
    // }

    // 转换为 Uint8Array
    let chunk: Uint8Array;
    if (typeof data === 'string') {
      chunk = new util.TextEncoder().encodeInto(data);
    } else {
      chunk = data;
    }
    let offset = 0; // 当前 chunk 的读取偏移

    while (offset < chunk.length) {
      // 每次循环检查超时
      this._timeout.throwIfReached();
      
      const available = this.capacity - this.pos; // 剩余空间
      const toWrite = Math.min(available, chunk.length - offset); // 本次能写多少

      if (toWrite === 0) {
        // 缓冲区已满，必须 flush
        await this.flush();
        // flush 后 pos 已重置为 0，available 自动变大
        continue;
      }

      // 写入最多 toWrite 字节
      this.view.set(chunk.subarray(offset, offset + toWrite), this.pos);
      this.pos += toWrite;
      offset += toWrite;

      // 可选：如果缓冲区满了，立即 flush（避免下次还要判断）
      if (this.isFull) {
        await this.flush();
      }
    }
  }

  /**
   * 扩容缓冲区，确保至少能容纳 newLength 字节
   * 策略：新容量 = max(当前容量 * 2, newLength)
   * @param newLength 所需最小长度
   */
  private expandBuffer(newLength: number): void {
    // 计算新容量：至少翻倍，或满足需求
    let newCapacity = this.buf.byteLength > 0 ? this.buf.byteLength : 8192; // 初始容量
    while (newCapacity < newLength) {
      newCapacity *= 2;
    }

    // 创建新缓冲区
    const newBuf = new ArrayBuffer(newCapacity);
    const newView = new Uint8Array(newBuf);

    // 复制旧数据
    if (this.pos > 0) {
      newView.set(this.view.subarray(0, this.pos), 0);
    }

    // 切换到新缓冲区
    this.buf = newBuf;
    this.view = newView;

    // 可选：打印日志（调试用）
    // console.log(`Buffer expanded: ${this.buf.byteLength} -> ${newCapacity}`);
  }

  /**
   * 将缓冲区中所有数据通过 Socket 发送
   * 发送后清空缓冲区（重置 pos）
   */
  async flush() {
    // 检查超时
    this._timeout.throwIfReached();
    
    if (this.pos === 0) { // this.isClosed ||
      return;
    }
    
    const offset = this.pos;
    
    try {
      // 使用 Timeout 提供的超时包装器执行发送操作
      await this.withTimeout(async () => {
        if (this.rawSocket === null || this.rawSocket === undefined) {
          LogUtil.log("Http Request: " + buffer.from(this.buf.slice(0, this.pos)).toString())
          await this.sslSocket.send(this.buf.slice(0, offset))
        } else {
          LogUtil.log("Http Request: " + buffer.from(this.buf.slice(0, this.pos)).toString())
          await this.rawSocket.send({data: this.buf.slice(0, offset)})
        }
      });
      
      this.pos = 0;
    } catch (e) {
      // 将错误转换为 IOException 以便重试机制能正确处理
      LogUtil.error("BufferedSink.flush error:" + JSON.stringify(e))
      
      // 如果已经是我们的异常类型，直接抛出
      if (e instanceof IOException || e instanceof SocketTimeoutException) {
        throw e
      }
      
      // 处理鸿蒙 Socket 错误
      if (isBusinessError(e)) {
        const businessError = e as BusinessError;
        // 使用统一的错误转换函数
        const socketType = (this.rawSocket === null) ? 'TLS' : 'TCP';
        throw createSocketException(businessError, socketType);
      }
      
      // 其他错误类型
      const errorMessage = ((e as any) instanceof Error) ? (e as Error).message : String(e);
      throw new IOException(`Failed to send data: ${errorMessage}`);
    }
  }

  /**
   * 关闭 Sink，禁止进一步写入
   * 自动调用 flush()
   */
  async close() {
    // if (this.isClosed) {
    //   return;
    // }
    // this.isClosed = true;
    await this.flush(); // 确保最后的数据被发送
  }

  /**
   * 获取当前缓冲区使用量
   */
  get usedSize(): number {
    return this.pos;
  }

  /**
   * 获取缓冲区总容量
   */
  get capacity(): number {
    return this.view.byteLength;
  }

  /**
   * 是否已满
   */
  get isFull(): boolean {
    return this.pos >= this.capacity;
  }

  /**
   * 是否为空
   */
  get isEmpty(): boolean {
    return this.pos === 0;
  }

  /**
   * 获取超时对象
   */
  timeout(): Timeout {
    return this._timeout;
  }

  /**
   * 使用超时包装器执行异步操作
   * @param operation 要执行的异步操作
   * @returns 操作结果
   * @throws SocketTimeoutException 如果操作超时
   */
  private async withTimeout<T>(operation: () => Promise<T>): Promise<T> {
    // 如果设置了超时但还没有 deadline，自动进入超时状态
    // 这样可以正确追踪累积时间
    if (this._timeout.hasTimeout() && !this._timeout.hasDeadline()) {
      this._timeout.deadline(this._timeout.timeoutMillis());
    }
    
    // 先检查是否已经超时
    this._timeout.throwIfReached();
    
    // 获取剩余超时时间（考虑 deadline 和 timeout）
    const remainingMs = this._timeout.getWaitTimeoutMillis();
    
    if (remainingMs === 0) {
      // 无超时限制，直接执行
      return await operation();
    }

    // 🔥 改进方案：使用 Promise.race 而非手动管理 timeoutId
    // 这样可以避免 timeoutId 未初始化的问题
    let timeoutId: number | undefined;
    let isOperationComplete = false;

    try {
      const operationPromise = operation().then(result => {
        isOperationComplete = true;
        return result;
      });
      
      const timeoutPromise = new Promise<never>((_, reject) => {
        timeoutId = setTimeout(() => {
          if (!isOperationComplete) {
            reject(new SocketTimeoutException(`Write timeout: operation exceeded ${remainingMs}ms`));
          }
        }, remainingMs);
      });

      // 竞速：要么操作完成，要么超时
      return await Promise.race([operationPromise, timeoutPromise]);
    } finally {
      // 清理超时定时器
      if (timeoutId !== undefined) {
        clearTimeout(timeoutId);
      }
    }
  }
}

