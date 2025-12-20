
import { Headers } from '../Headers';
import { IOException } from '../Error/error';

/**
 * WebSocket 扩展协议解析
 * 
 * 解析 Sec-WebSocket-Extensions 响应头，支持 permessage-deflate 扩展
 * 参考: RFC 7692 - Compression Extensions for WebSocket
 */
export class WebSocketExtensions {
  /** 是否启用 permessage-deflate 扩展 */
  readonly perMessageDeflate: boolean;

  /** 客户端最大窗口位数 (8-15)，仅支持 15 */
  readonly clientMaxWindowBits: number | null;

  /** 客户端不保留上下文 */
  readonly clientNoContextTakeover: boolean;

  /** 服务器最大窗口位数 (8-15) */
  readonly serverMaxWindowBits: number | null;

  /** 服务器不保留上下文 */
  readonly serverNoContextTakeover: boolean;

  /** 是否包含未知的扩展或参数 */
  readonly unknownValues: boolean;

  constructor(
    perMessageDeflate: boolean = false,
    clientMaxWindowBits: number | null = null,
    clientNoContextTakeover: boolean = false,
    serverMaxWindowBits: number | null = null,
    serverNoContextTakeover: boolean = false,
    unknownValues: boolean = false
  ) {
    this.perMessageDeflate = perMessageDeflate;
    this.clientMaxWindowBits = clientMaxWindowBits;
    this.clientNoContextTakeover = clientNoContextTakeover;
    this.serverMaxWindowBits = serverMaxWindowBits;
    this.serverNoContextTakeover = serverNoContextTakeover;
    this.unknownValues = unknownValues;
  }

  /**
   * 获取是否需要在每条消息后重置压缩上下文
   * @param clientOriginated 是否由客户端发起
   */
  noContextTakeover(clientOriginated: boolean): boolean {
    return clientOriginated ? 
      this.clientNoContextTakeover : 
      this.serverNoContextTakeover;
  }

  /**
   * 从响应头解析 WebSocket 扩展
   * @param responseHeaders 响应头
   * @returns WebSocketExtensions 实例
   */
  static parse(responseHeaders: Headers): WebSocketExtensions {
    let compressionEnabled = false;
    let clientMaxWindowBits: number | null = null;
    let clientNoContextTakeover = false;
    let serverMaxWindowBits: number | null = null;
    let serverNoContextTakeover = false;
    let unexpectedValues = false;

    const HEADER_WEB_SOCKET_EXTENSION = 'Sec-WebSocket-Extensions';

    // 解析每个扩展头
    for (let i = 0; i < responseHeaders.size; i++) {
      const headerName = responseHeaders.name(i);
      if (headerName.toLowerCase() !== HEADER_WEB_SOCKET_EXTENSION.toLowerCase()) {
        continue;
      }

      const header = responseHeaders.value(i);
      let pos = 0;

      // 解析每个扩展
      while (pos < header.length) {
        const extensionEnd = this.delimiterOffset(header, ',', pos);
        const extensionTokenEnd = this.delimiterOffset(header, ';', pos, extensionEnd);
        const extensionToken = header.substring(pos, extensionTokenEnd).trim();
        pos = extensionTokenEnd + 1;

        if (extensionToken.toLowerCase() === 'permessage-deflate') {
          if (compressionEnabled) {
            unexpectedValues = true; // 重复的扩展
          }
          compressionEnabled = true;

          // 解析 permessage-deflate 参数
          while (pos < extensionEnd) {
            const parameterEnd = this.delimiterOffset(header, ';', pos, extensionEnd);
            const equals = this.delimiterOffset(header, '=', pos, parameterEnd);
            const name = header.substring(pos, equals).trim();
            const value = equals < parameterEnd ?
              header.substring(equals + 1, parameterEnd).trim().replace(/^"|"$/g, '') :
              null;
            pos = parameterEnd + 1;

            const nameLower = name.toLowerCase();
            if (nameLower === 'client_max_window_bits') {
              if (clientMaxWindowBits !== null) {
                unexpectedValues = true; // 重复的参数
              }
              clientMaxWindowBits = value ? parseInt(value, 10) : null;
              if (clientMaxWindowBits === null || isNaN(clientMaxWindowBits)) {
                unexpectedValues = true; // 不是有效的整数
              }
            } else if (nameLower === 'client_no_context_takeover') {
              if (clientNoContextTakeover) {
                unexpectedValues = true; // 重复的参数
              }
              if (value !== null) {
                unexpectedValues = true; // 不期望的值
              }
              clientNoContextTakeover = true;
            } else if (nameLower === 'server_max_window_bits') {
              if (serverMaxWindowBits !== null) {
                unexpectedValues = true; // 重复的参数
              }
              serverMaxWindowBits = value ? parseInt(value, 10) : null;
              if (serverMaxWindowBits === null || isNaN(serverMaxWindowBits)) {
                unexpectedValues = true; // 不是有效的整数
              }
            } else if (nameLower === 'server_no_context_takeover') {
              if (serverNoContextTakeover) {
                unexpectedValues = true; // 重复的参数
              }
              if (value !== null) {
                unexpectedValues = true; // 不期望的值
              }
              serverNoContextTakeover = true;
            } else {
              unexpectedValues = true; // 未知参数
            }
          }
        } else {
          unexpectedValues = true; // 未知扩展
        }

        pos = extensionEnd + 1;
      }
    }

    return new WebSocketExtensions(
      compressionEnabled,
      clientMaxWindowBits,
      clientNoContextTakeover,
      serverMaxWindowBits,
      serverNoContextTakeover,
      unexpectedValues
    );
  }

  /**
   * 查找分隔符位置
   */
  private static delimiterOffset(
    str: string,
    delimiter: string,
    start: number,
    end?: number
  ): number {
    const actualEnd = end !== undefined ? end : str.length;
    for (let i = start; i < actualEnd; i++) {
      if (str[i] === delimiter) {
        return i;
      }
    }
    return actualEnd;
  }

  /**
   * 验证扩展配置是否有效
   */
  isValid(): boolean {
    // 如果有未知值，返回无效
    if (this.unknownValues) {
      return false;
    }

    // 如果服务器返回了 client_max_window_bits 值，无效
    if (this.clientMaxWindowBits !== null) {
      return false;
    }

    // 如果服务器返回的 server_max_window_bits 不在 8-15 范围内，无效
    if (this.serverMaxWindowBits !== null &&
        (this.serverMaxWindowBits < 8 || this.serverMaxWindowBits > 15)) {
      return false;
    }

    return true;
  }

  /**
   * 转换为字符串表示
   */
  toString(): string {
    const parts: string[] = [];
    
    if (this.perMessageDeflate) {
      parts.push('permessage-deflate');
      
      if (this.clientMaxWindowBits !== null) {
        parts.push(`client_max_window_bits=${this.clientMaxWindowBits}`);
      }
      if (this.clientNoContextTakeover) {
        parts.push('client_no_context_takeover');
      }
      if (this.serverMaxWindowBits !== null) {
        parts.push(`server_max_window_bits=${this.serverMaxWindowBits}`);
      }
      if (this.serverNoContextTakeover) {
        parts.push('server_no_context_takeover');
      }
    }
    
    if (this.unknownValues) {
      parts.push('[unknown values]');
    }
    
    return parts.join('; ');
  }
}
