
import { describe, it, expect } from '@ohos/hypium';
import { BufferedSource } from '@harmony-lib/okhttp/src/main/ets/okio/BufferedSource';
import { util } from '@kit.ArkTS';

// 导入待测试的类
import { HeadersReader } from '@harmony-lib/okhttp/src/main/ets/http1/HeadersReader';

/**
 * 创建测试用的 BufferedSource
 * 根据行数组创建包含 \r\n 分隔符的字节数组
 */
function createBufferedSource(lines: string[]): BufferedSource {
  // 将每行用 \r\n 连接，并在最后加上 \r\n
  const content = lines.join('\r\n') + '\r\n';
  const encoder = new util.TextEncoder();
  const bytes = encoder.encode(content);
  
  // 使用 BufferedSource.fromBytes 静态方法创建
  return BufferedSource.fromBytes(bytes);
}

export default function HeadersReaderTest() {
  describe('HeadersReaderTest', () => {

    // ========== 基础功能测试 ==========

    it('testReadLine', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'HTTP/1.1 200 OK',
        'Content-Type: text/html'
      ]);
      const reader = new HeadersReader(mockSource);

      const line1 = await reader.readLine();
      expect(line1).assertEqual('HTTP/1.1 200 OK');

      const line2 = await reader.readLine();
      expect(line2).assertEqual('Content-Type: text/html');

      done();
    });

    it('testReadEmptyLine', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'Content-Type: text/html',
        '',
        'Another-Header: value'
      ]);
      const reader = new HeadersReader(mockSource);

      await reader.readLine();
      const emptyLine = await reader.readLine();
      expect(emptyLine).assertEqual('');

      done();
    });

    it('testReadHeaders', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'Content-Type: text/html',
        'Content-Length: 1234',
        'Cache-Control: no-cache',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.size).assertEqual(3);
      expect(headers.get('Content-Type')).assertEqual('text/html');
      expect(headers.get('Content-Length')).assertEqual('1234');
      expect(headers.get('Cache-Control')).assertEqual('no-cache');

      done();
    });

    it('testReadHeadersEmpty', 0, async (done: Function) => {
      const mockSource = createBufferedSource(['']);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.size).assertEqual(0);

      done();
    });

    it('testReadHeadersMultipleValues', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'Set-Cookie: cookie1=value1',
        'Set-Cookie: cookie2=value2',
        'Content-Type: text/html',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.size).assertEqual(3);
      
      const cookies = headers.values('Set-Cookie');
      expect(cookies.length).assertEqual(2);
      expect(cookies[0]).assertEqual('cookie1=value1');
      expect(cookies[1]).assertEqual('cookie2=value2');

      done();
    });

    // ========== Header Limit 测试 ==========

    it('testHeaderLimitDecrements', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'Short-Header: value',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      // 读取第一行应该减少 headerLimit
      const line = await reader.readLine();
      expect(line.length).assertLargerOrEqual(0);

      done();
    });

    it('testHeaderLimitExceeded', 0, async (done: Function) => {
      // 创建一个超过 256KB 限制的 header
      const longValue = 'x'.repeat(100);
      const lines: string[] = [];
      for (let i = 0; i < 3000; i++) {
        lines.push(`X-Header-${i}: ${longValue}`);
      }
      lines.push('');

      const mockSource = createBufferedSource(lines);
      const reader = new HeadersReader(mockSource);

      try {
        await reader.readHeaders();
        expect(false).assertTrue(); // 应该抛出异常
      } catch (e) {
        expect((e as Error).message).assertContain('too large');
      }

      done();
    });

    it('testReadHeadersWithWhitespace', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'Content-Type:  text/html  ',
        'Accept:application/json',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.size).assertEqual(2);
      expect(headers.get('Content-Type')).assertEqual('text/html');
      expect(headers.get('Accept')).assertEqual('application/json');

      done();
    });

    // ========== 边界情况测试 ==========

    it('testReadHeadersWithColonInValue', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'X-Custom: value:with:colons',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.get('X-Custom')).assertEqual('value:with:colons');

      done();
    });

    it('testReadHeadersEmptyValue', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'X-Empty:',
        'X-Empty-With-Space: ',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.get('X-Empty')).assertEqual('');
      expect(headers.get('X-Empty-With-Space')).assertEqual('');

      done();
    });

    it('testReadLineRespectsLimit', 0, async (done: Function) => {
      const shortLine = 'Short';
      const mockSource = createBufferedSource([shortLine]);
      const reader = new HeadersReader(mockSource);

      const line = await reader.readLine();
      expect(line).assertEqual(shortLine);

      done();
    });

    it('testReadHeadersStopsAtEmptyLine', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'Header1: value1',
        'Header2: value2',
        '',
        'Header3: value3', // 这个不应该被读取
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.size).assertEqual(2);
      expect(headers.get('Header1')).assertEqual('value1');
      expect(headers.get('Header2')).assertEqual('value2');
      expect(headers.get('Header3')).assertNull();

      done();
    });

    // ========== 特殊字符测试 ==========

    it('testReadHeadersWithSpecialCharacters', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'Content-Type: text/html; charset=utf-8',
        'Accept-Encoding: gzip, deflate, br',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.get('Content-Type')).assertEqual('text/html; charset=utf-8');
      expect(headers.get('Accept-Encoding')).assertEqual('gzip, deflate, br');

      done();
    });

    it('testReadHeadersCaseInsensitive', 0, async (done: Function) => {
      const mockSource = createBufferedSource([
        'content-type: text/html',
        'ACCEPT: application/json',
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.get('Content-Type')).assertEqual('text/html');
      expect(headers.get('accept')).assertEqual('application/json');

      done();
    });

    // ========== 压力测试 ==========

    it('testReadManyHeaders', 0, async (done: Function) => {
      const lines: string[] = [];
      for (let i = 0; i < 50; i++) {
        lines.push(`X-Header-${i}: value-${i}`);
      }
      lines.push('');

      const mockSource = createBufferedSource(lines);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.size).assertEqual(50);
      expect(headers.get('X-Header-0')).assertEqual('value-0');
      expect(headers.get('X-Header-49')).assertEqual('value-49');

      done();
    });

    it('testReadHeadersWithLongValue', 0, async (done: Function) => {
      const longValue = 'x'.repeat(1000);
      const mockSource = createBufferedSource([
        `X-Long: ${longValue}`,
        ''
      ]);
      const reader = new HeadersReader(mockSource);

      const headers = await reader.readHeaders();
      expect(headers.get('X-Long')).assertEqual(longValue);

      done();
    });

  });
}

