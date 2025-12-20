/*
 * ws 单元测试用例
 *
 * 针对 library/src/main/ets/ws 下各模块的基本功能进行单元测试
 * 使用 @ohos/hypium 测试框架
 */
import { describe, it, expect } from '@ohos/hypium';
import { WebSocketProtocol } from '@harmony-lib/okhttp/src/main/ets/ws/WebSocketProtocol';
import { MessageDeflater } from '@harmony-lib/okhttp/src/main/ets/ws/MessageDeflater';
import { MessageInflater } from '@harmony-lib/okhttp/src/main/ets/ws/MessageInflater';
import { util } from '@kit.ArkTS';

// WebSocketProtocol 基本常量测试
export default function WebSocketBasicTest() {
  describe('WebSocketBasicTest', () => {
    it('should_have_correct_opcodes', 0, async (done: Function) => {
      expect(WebSocketProtocol.OPCODE_TEXT).assertEqual(0x1);
      expect(WebSocketProtocol.OPCODE_BINARY).assertEqual(0x2);
      expect(WebSocketProtocol.OPCODE_CONTROL_PING).assertEqual(0x9);
      expect(WebSocketProtocol.OPCODE_CONTROL_PONG).assertEqual(0xa);
      expect(WebSocketProtocol.OPCODE_CONTROL_CLOSE).assertEqual(0x8);
      done()
    });

    it('should_have_correct_close_codes', 0, async (done: Function) => {
      expect(WebSocketProtocol.CLOSE_NORMAL).assertEqual(1000);
      expect(WebSocketProtocol.CLOSE_PROTOCOL_ERROR).assertEqual(1002);
      expect(WebSocketProtocol.CLOSE_MESSAGE_TOO_BIG).assertEqual(1009);
      done()
    });

    it('should_deflate_and_inflate_message_correctly', 0, async (done: Function) => {
      const deflater = new MessageDeflater(true);
      const inflater = new MessageInflater(true);
      const text = 'hello websocket!';
      const encoder = new util.TextEncoder();
      const decoder = new util.TextDecoder();
      const input = encoder.encode(text).buffer;
      const deflated = deflater.deflate(input);
      const inflated = inflater.inflate(deflated);
      const output = decoder.decode(new Uint8Array(inflated));
      expect(output.trim() === text).assertTrue();
      done()
    });

    it('should_throw_if_deflater_closed', 0, async (done: Function) => {
      const deflater = new MessageDeflater(true);
      deflater["closed"] = true;
      const encoder = new util.TextEncoder();
      const input = encoder.encode('test').buffer;
      let threw = false;
      try {
        deflater.deflate(input);
      } catch (e) {
        threw = true;
      }
      expect(threw).assertTrue();
      done()
    });

    it('should_throw_if_inflater_closed', 0, async (done: Function) => {
      const inflater = new MessageInflater(true);
      inflater["closed"] = true;
      const encoder = new util.TextEncoder();
      const input = encoder.encode('test').buffer;
      let threw = false;
      try {
        inflater.inflate(input);
      } catch (e) {
        threw = true;
      }
      expect(threw).assertTrue();
      done()
    });
  });
}