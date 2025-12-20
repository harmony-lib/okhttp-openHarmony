
import { IOException } from '../Error/error';
import { deflateSync } from 'fflate';

/**
 * WebSocket 消息压缩器
 * 
 * 使用 DEFLATE 算法压缩 WebSocket 消息负载
 * 符合 RFC 7692 (Compression Extensions for WebSocket)
 */
export class MessageDeflater {
  /**
   * 默认最小压缩大小（字节）
   * 小于此大小的消息不会压缩，因为压缩可能会增加大小
   */
  static readonly DEFAULT_MINIMUM_DEFLATE_SIZE = 1024;

  private readonly noContextTakeover: boolean;
  private closed: boolean = false;

  constructor(noContextTakeover: boolean) {
    this.noContextTakeover = noContextTakeover;
  }

  /**
   * 压缩消息
   * 
   * @param data 原始消息数据
   * @returns 压缩后的数据（不包含尾部的 0x00 0x00 0xff 0xff）
   */
  deflate(data: ArrayBuffer): ArrayBuffer {
    if (this.closed) {
      throw new IOException('Deflater closed');
    }

    // 使用 fflate 的 deflateSync 进行压缩
    // level 6 是默认压缩级别（平衡速度和压缩率）
    const input = new Uint8Array(data);
    const compressed = deflateSync(input, { level: 6 });

    // RFC 7692 要求：移除 DEFLATE 块尾部的 0x00 0x00 0xff 0xff
    // 这 4 个字节是 DEFLATE 流的终止标记，WebSocket 不需要它们
    let output = compressed;
    const len = compressed.length;
    
    if (len >= 4 &&
        compressed[len - 4] === 0x00 &&
        compressed[len - 3] === 0x00 &&
        compressed[len - 2] === 0xff &&
        compressed[len - 1] === 0xff) {
      // 移除尾部 4 字节
      output = compressed.slice(0, len - 4);
    }

    // 如果启用了 noContextTakeover，每次压缩后都会重置上下文
    // fflate 的 deflateSync 默认就是无状态的，所以不需要额外操作
    
    return output.buffer;
  }

  /**
   * 关闭压缩器并释放资源
   */
  close(): void {
    if (this.closed) {
      return;
    }

    this.closed = true;
    // fflate 是同步无状态的，不需要显式释放资源
  }
}
