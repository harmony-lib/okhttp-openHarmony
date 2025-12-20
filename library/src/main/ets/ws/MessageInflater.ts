

import { IOException } from '../Error/error';
import { inflateSync } from 'fflate';

/**
 * WebSocket 消息解压缩器
 * 
 * 使用 DEFLATE 算法解压缩 WebSocket 消息负载
 * 符合 RFC 7692 (Compression Extensions for WebSocket)
 */
export class MessageInflater {
  private readonly noContextTakeover: boolean;
  private closed: boolean = false;

  // RFC 7692 要求的尾部字节
  private static readonly TAIL_BYTES = new Uint8Array([0x00, 0x00, 0xff, 0xff]);

  constructor(noContextTakeover: boolean) {
    this.noContextTakeover = noContextTakeover;
  }

  /**
   * 解压缩消息
   * 
   * @param data 压缩的消息数据
   * @returns 解压缩后的原始数据
   */
  inflate(data: ArrayBuffer): ArrayBuffer {
    if (this.closed) {
      throw new IOException('Inflater closed');
    }

    // RFC 7692 要求：在解压前添加 0x00 0x00 0xff 0xff 尾部
    // 这 4 个字节是 DEFLATE 流的终止标记
    const compressed = new Uint8Array(data);
    const withTail = new Uint8Array(compressed.length + 4);
    withTail.set(compressed);
    withTail.set(MessageInflater.TAIL_BYTES, compressed.length);

    try {
      // 使用 fflate 的 inflateSync 进行解压缩
      const decompressed = inflateSync(withTail);
      
      // 如果启用了 noContextTakeover，每次解压后都会重置上下文
      // fflate 的 inflateSync 默认就是无状态的，所以不需要额外操作
      
      return decompressed.buffer;
    } catch (e) {
      throw new IOException(`Failed to decompress message: ${e}`);
    }
  }

  /**
   * 关闭解压缩器并释放资源
   */
  close(): void {
    if (this.closed) {
      return;
    }

    this.closed = true;
    // fflate 是同步无状态的，不需要显式释放资源
  }
}
