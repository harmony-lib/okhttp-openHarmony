
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { IllegalArgumentException } from '../Error/error';

/**
 * WebSocket 协议常量定义
 * 参考: RFC 6455 - The WebSocket Protocol
 */
export class WebSocketProtocol {
  // WebSocket 操作码 (Opcodes)
  static readonly OPCODE_CONTINUATION = 0x0;
  static readonly OPCODE_TEXT = 0x1;
  static readonly OPCODE_BINARY = 0x2;
  static readonly OPCODE_CONTROL_PING = 0x9;
  static readonly OPCODE_CONTROL_PONG = 0xa;
  static readonly OPCODE_CONTROL_CLOSE = 0x8;

  // WebSocket 帧标志位
  static readonly B0_FLAG_FIN = 0b10000000;
  static readonly B0_FLAG_RSV1 = 0b01000000;
  static readonly B0_FLAG_RSV2 = 0b00100000;
  static readonly B0_FLAG_RSV3 = 0b00010000;
  static readonly B0_MASK_OPCODE = 0b00001111;
  static readonly B1_FLAG_MASK = 0b10000000;
  static readonly B1_MASK_LENGTH = 0b01111111;

  // Payload 长度常量
  static readonly PAYLOAD_BYTE_MAX = 125; // 最大单字节长度
  static readonly PAYLOAD_SHORT = 126; // 使用2字节表示长度
  static readonly PAYLOAD_SHORT_MAX = 0xffff; // 2字节最大值 (65535)
  static readonly PAYLOAD_LONG = 127; // 使用8字节表示长度

  // WebSocket 关闭码 (Close Codes)
  // 参考: https://tools.ietf.org/html/rfc6455#section-7.4.1
  static readonly CLOSE_NORMAL = 1000; // 正常关闭
  static readonly CLOSE_CLIENT_GOING_AWAY = 1001; // 客户端关闭/终端离开
  static readonly CLOSE_PROTOCOL_ERROR = 1002; // 协议错误
  static readonly CLOSE_UNSUPPORTED = 1003; // 接收到不支持的数据类型
  static readonly CLOSE_NO_STATUS_CODE = 1005; // 保留，表示没有收到关闭码
  static readonly CLOSE_ABNORMAL = 1006; // 保留，异常关闭
  static readonly CLOSE_NOT_CONSISTENT = 1007; // 数据类型不一致
  static readonly CLOSE_POLICY_VIOLATION = 1008; // 违反策略
  static readonly CLOSE_MESSAGE_TOO_BIG = 1009; // 消息过大
  static readonly CLOSE_SERVER_ERROR = 1011; // 服务器错误

  // 关闭原因最大长度 (字节): PAYLOAD_BYTE_MAX - 2
  static readonly CLOSE_MESSAGE_MAX = WebSocketProtocol.PAYLOAD_BYTE_MAX - 2;

  // WebSocket 握手魔法字符串
  static readonly ACCEPT_MAGIC = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";

  /**
   * 验证关闭码是否有效
   * @param code 关闭码
   * @throws Error 如果关闭码无效
   */
  static validateCloseCode(code: number): void {
    if (code < 1000 || code >= 5000) {
      throw new IllegalArgumentException(
        `Invalid close code: ${code}. Close codes must be in range [1000, 5000)`
      );
    }
    // 保留的关闭码，不能使用 (与 Kotlin 版本一致: 1004..1006 和 1015..2999)
    if ((code >= 1004 && code <= 1006) || (code >= 1015 && code <= 2999)) {
      throw new IllegalArgumentException(
        `Invalid close code: ${code}. This code is reserved and cannot be used`
      );
    }
  }

  /**
   * 将关闭码转换为字符串描述
   */
  static closeCodeToString(code: number): string {
    switch (code) {
      case this.CLOSE_NORMAL:
        return "NORMAL";
      case this.CLOSE_CLIENT_GOING_AWAY:
        return "CLIENT_GOING_AWAY";
      case this.CLOSE_PROTOCOL_ERROR:
        return "PROTOCOL_ERROR";
      case this.CLOSE_UNSUPPORTED:
        return "UNSUPPORTED";
      case this.CLOSE_NO_STATUS_CODE:
        return "NO_STATUS_CODE";
      case this.CLOSE_ABNORMAL:
        return "ABNORMAL";
      case this.CLOSE_NOT_CONSISTENT:
        return "NOT_CONSISTENT";
      case this.CLOSE_POLICY_VIOLATION:
        return "POLICY_VIOLATION";
      case this.CLOSE_MESSAGE_TOO_BIG:
        return "MESSAGE_TOO_BIG";
      case this.CLOSE_SERVER_ERROR:
        return "SERVER_ERROR";
      default:
        return `UNKNOWN(${code})`;
    }
  }

  /**
   * 返回关闭码的异常消息（如果无效）
   */
  static closeCodeExceptionMessage(code: number): string | null {
    if (code < 1000 || code >= 5000) {
      return `Invalid close code: ${code}`;
    }
    // 保留的关闭码范围
    if ((code >= 1004 && code <= 1006) || (code >= 1015 && code <= 2999)) {
      return `Invalid close code: ${code} (reserved)`;
    }
    return null;
  }

  /**
   * 对数据进行 XOR 掩码操作（用于客户端发送帧）
   * @param data 要掩码的数据
   * @param key 掩码密钥（4字节）
   * @param offset 数据偏移量
   * @param length 掩码长度
   */
  static toggleMask(data: Uint8Array, key: Uint8Array, offset: number = 0, length?: number): void {
    const actualLength = length !== undefined ? length : data.length - offset;
    for (let i = 0; i < actualLength; i++) {
      data[offset + i] ^= key[i % 4];
    }
  }

  /**
   * 生成 WebSocket 握手响应的 Accept 头值
   * 用于验证服务器响应是否正确
   * 
   * 算法: Base64(SHA-1(key + ACCEPT_MAGIC))
   * @param key 客户端发送的 Sec-WebSocket-Key 值
   * @returns Sec-WebSocket-Accept 的期望值
   */
  static async acceptHeader(key: string): Promise<string> {

    
    // 拼接 key 和魔法字符串
    const combined = key + WebSocketProtocol.ACCEPT_MAGIC;
    
    // 计算 SHA-1 哈希
    const md = cryptoFramework.createMd('SHA1')
    md.updateSync({ data: new util.TextEncoder().encodeInto(combined)});
    const digest = md.digestSync();
    
    // Base64 编码
    return new util.Base64Helper().encodeToStringSync(digest.data);
  }

  /**
   * 操作码标志位
   */
  static readonly OPCODE_FLAG_CONTROL = 0x8;
}
