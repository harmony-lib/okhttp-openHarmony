
import { describe, it, expect } from '@ohos/hypium';
import { Headers } from '@harmony-lib/okhttp';

export default function HeadersTest() {
  describe('HeadersTest', () => {
    
    // ========== 基础功能测试 ==========
    
    it('testHeadersOf', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Content-Type', 'application/json',
        'User-Agent', 'MyApp/1.0'
      );
      expect(headers.size).assertEqual(2);
      expect(headers.get('Content-Type')).assertEqual('application/json');
      expect(headers.get('User-Agent')).assertEqual('MyApp/1.0');
      done();
    });

    it('testHeadersOfOddArguments', 0, async (done: Function) => {
      try {
        Headers.headersOf('Content-Type', 'application/json', 'Invalid');
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('alternating');
      }
      done();
    });

    it('testHeadersOfNullValue', 0, async (done: Function) => {
      try {
        Headers.headersOf('Content-Type', null);
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('cannot be null');
      }
      done();
    });

    it('testFromMap', 0, async (done: Function) => {
      const map = new Map<string, string>();
      map.set('Content-Type', 'text/html');
      map.set('Cache-Control', 'no-cache');
      
      const headers = Headers.fromMap(map);
      expect(headers.size).assertEqual(2);
      expect(headers.get('Content-Type')).assertEqual('text/html');
      expect(headers.get('Cache-Control')).assertEqual('no-cache');
      done();
    });

    it('testFromObject', 0, async (done: Function) => {
      const headers = Headers.fromObject({
        'Content-Type': 'application/xml',
        'Accept': 'text/plain'
      });
      expect(headers.size).assertEqual(2);
      expect(headers.get('Content-Type')).assertEqual('application/xml');
      expect(headers.get('Accept')).assertEqual('text/plain');
      done();
    });

    // ========== Builder 测试 ==========

    it('testBuilderAdd', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .add('Accept', 'text/html')
        .build();
      
      expect(headers.size).assertEqual(2);
      expect(headers.get('Content-Type')).assertEqual('application/json');
      expect(headers.get('Accept')).assertEqual('text/html');
      done();
    });

    it('testBuilderSet', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Content-Type', 'text/plain')
        .set('Content-Type', 'application/json')
        .build();
      
      expect(headers.size).assertEqual(1);
      expect(headers.get('Content-Type')).assertEqual('application/json');
      done();
    });

    it('testBuilderRemoveAll', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Cache-Control', 'no-cache')
        .add('Cache-Control', 'no-store')
        .add('Content-Type', 'text/html')
        .removeAll('Cache-Control')
        .build();
      
      expect(headers.size).assertEqual(1);
      expect(headers.get('Cache-Control')).assertNull();
      expect(headers.get('Content-Type')).assertEqual('text/html');
      done();
    });

    it('testBuilderAddWithLine', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .addWithLine('Content-Type: application/json')
        .addWithLine('Accept: text/html')
        .build();
      
      expect(headers.size).assertEqual(2);
      expect(headers.get('Content-Type')).assertEqual('application/json');
      expect(headers.get('Accept')).assertEqual('text/html');
      done();
    });

    it('testBuilderAddWithLineInvalid', 0, async (done: Function) => {
      try {
        new Headers.Builder().addWithLine('Invalid header without colon');
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('Unexpected header');
      }
      done();
    });

    it('testBuilderAddUnsafeNonAscii', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .addUnsafeNonAscii('X-Custom', 'value with 中文')
        .build();
      
      expect(headers.get('X-Custom')).assertEqual('value with 中文');
      done();
    });

    it('testBuilderAddAll', 0, async (done: Function) => {
      const headers1 = Headers.headersOf('Content-Type', 'text/html');
      const headers2 = new Headers.Builder()
        .add('Accept', 'application/json')
        .addAll(headers1)
        .build();
      
      expect(headers2.size).assertEqual(2);
      expect(headers2.get('Accept')).assertEqual('application/json');
      expect(headers2.get('Content-Type')).assertEqual('text/html');
      done();
    });

    it('testBuilderAddWithDate', 0, async (done: Function) => {
      const date = new Date('2024-01-01T00:00:00Z');
      const headers = new Headers.Builder()
        .addWithDate('Last-Modified', date)
        .build();
      
      expect(headers.get('Last-Modified')).assertContain('2024');
      done();
    });

    it('testBuilderGet', 0, async (done: Function) => {
      const builder = new Headers.Builder()
        .add('Content-Type', 'application/json');
      
      expect(builder.get('Content-Type')).assertEqual('application/json');
      expect(builder.get('Non-Existent')).assertNull();
      done();
    });

    // ========== Get/Values 测试 ==========

    it('testGetCaseInsensitive', 0, async (done: Function) => {
      const headers = Headers.headersOf('Content-Type', 'application/json');
      expect(headers.get('content-type')).assertEqual('application/json');
      expect(headers.get('CONTENT-TYPE')).assertEqual('application/json');
      expect(headers.get('Content-Type')).assertEqual('application/json');
      done();
    });

    it('testGetLastValue', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Set-Cookie', 'cookie1=value1')
        .add('Set-Cookie', 'cookie2=value2')
        .build();
      
      expect(headers.get('Set-Cookie')).assertEqual('cookie2=value2');
      done();
    });

    it('testGetNonExistent', 0, async (done: Function) => {
      const headers = Headers.headersOf('Content-Type', 'text/html');
      expect(headers.get('Non-Existent')).assertNull();
      done();
    });

    it('testValues', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Accept', 'text/html')
        .add('Accept', 'application/json')
        .add('Accept', 'text/plain')
        .build();
      
      const values = headers.values('Accept');
      expect(values.length).assertEqual(3);
      expect(values[0]).assertEqual('text/html');
      expect(values[1]).assertEqual('application/json');
      expect(values[2]).assertEqual('text/plain');
      done();
    });

    it('testValuesEmpty', 0, async (done: Function) => {
      const headers = Headers.headersOf('Content-Type', 'text/html');
      const values = headers.values('Non-Existent');
      expect(values.length).assertEqual(0);
      done();
    });

    // ========== Names 测试 ==========

    it('testNames', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Content-Type', 'text/html',
        'Accept', 'application/json',
        'User-Agent', 'MyApp/1.0'
      );
      
      const names = headers.names();
      expect(names.size).assertEqual(3);
      expect(names.has('Content-Type')).assertTrue();
      expect(names.has('Accept')).assertTrue();
      expect(names.has('User-Agent')).assertTrue();
      done();
    });

    it('testNamesDuplicates', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Set-Cookie', 'cookie1')
        .add('Set-Cookie', 'cookie2')
        .add('Content-Type', 'text/html')
        .build();
      
      const names = headers.names();
      expect(names.size).assertEqual(2); // Set-Cookie appears only once
      done();
    });

    it('testNamesCaseInsensitive', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Content-Type', 'text/html')
        .add('content-type', 'application/json')
        .build();
      
      const names = headers.names();
      expect(names.size).assertEqual(1); // Should deduplicate by case-insensitive
      done();
    });

    // ========== Size/Name/Value 索引访问测试 ==========

    it('testSize', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Content-Type', 'text/html',
        'Accept', 'application/json'
      );
      expect(headers.size).assertEqual(2);
      done();
    });

    it('testSizeEmpty', 0, async (done: Function) => {
      const headers = new Headers.Builder().build();
      expect(headers.size).assertEqual(0);
      done();
    });

    it('testNameAndValue', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Content-Type', 'text/html',
        'Accept', 'application/json'
      );
      
      expect(headers.name(0)).assertEqual('Content-Type');
      expect(headers.value(0)).assertEqual('text/html');
      expect(headers.name(1)).assertEqual('Accept');
      expect(headers.value(1)).assertEqual('application/json');
      done();
    });

    // ========== Date 相关测试 ==========

    it('testGetDate', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Date', 'Wed, 21 Oct 2015 07:28:00 GMT'
      );
      
      const date = headers.getDate('Date');
      expect(date !== null).assertTrue();
      done();
    });

    it('testGetDateInvalid', 0, async (done: Function) => {
      const headers = Headers.headersOf('Date', 'invalid date');
      const date = headers.getDate('Date');
      expect(date).assertNull();
      done();
    });

    it('testGetDateNonExistent', 0, async (done: Function) => {
      const headers = Headers.headersOf('Content-Type', 'text/html');
      const date = headers.getDate('Date');
      expect(date).assertNull();
      done();
    });

    it('testGetInstant', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Last-Modified', 'Mon, 01 Jan 2024 00:00:00 GMT'
      );
      
      const instant = headers.getInstant('Last-Modified');
      expect(instant !== null).assertTrue();
      done();
    });

    // ========== ByteCount 测试 ==========

    it('testByteCount', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Content-Type', 'text/html',
        'Accept', 'application/json'
      );
      
      const byteCount = headers.byteCount();
      // Each header: name + ": " + value + "\r\n"
      // Content-Type: text/html -> 12 + 2 + 9 + 2 = 25
      // Accept: application/json -> 6 + 2 + 16 + 2 = 26
      expect(byteCount).assertEqual(51);
      done();
    });

    it('testByteCountEmpty', 0, async (done: Function) => {
      const headers = new Headers.Builder().build();
      expect(headers.byteCount()).assertEqual(0);
      done();
    });

    // ========== ToMultimap 测试 ==========

    it('testToMultimap', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Set-Cookie', 'cookie1=value1')
        .add('Set-Cookie', 'cookie2=value2')
        .add('Content-Type', 'text/html')
        .build();
      
      const map = headers.toMultimap();
      expect(map.size).assertEqual(2);
      
      const cookies = map.get('set-cookie');
      expect(cookies !== null).assertTrue();
      expect(cookies!.length).assertEqual(2);
      expect(cookies![0]).assertEqual('cookie1=value1');
      expect(cookies![1]).assertEqual('cookie2=value2');
      
      const contentType = map.get('content-type');
      expect(contentType !== null).assertTrue();
      expect(contentType!.length).assertEqual(1);
      expect(contentType![0]).assertEqual('text/html');
      done();
    });

    // ========== ToString 测试（含敏感信息脱敏）==========

    it('testToString', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Content-Type', 'text/html',
        'User-Agent', 'MyApp/1.0'
      );
      
      const str = headers.toString();
      expect(str).assertContain('Content-Type: text/html');
      expect(str).assertContain('User-Agent: MyApp/1.0');
      done();
    });

    it('testToStringRedactsSensitiveHeaders', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Authorization', 'Bearer secret-token',
        'Cookie', 'session=abc123',
        'Proxy-Authorization', 'Basic credentials',
        'Set-Cookie', 'sessionid=xyz789',
        'Content-Type', 'text/html'
      );
      
      const str = headers.toString();
      
      // Sensitive headers should be redacted
      expect(str).assertContain('Authorization: ██');
      expect(str).assertContain('Cookie: ██');
      expect(str).assertContain('Proxy-Authorization: ██');
      expect(str).assertContain('Set-Cookie: ██');
      
      // Non-sensitive headers should be visible
      expect(str).assertContain('Content-Type: text/html');
      
      // Sensitive values should NOT appear
      expect(!str.includes('secret-token')).assertTrue();
      expect(!str.includes('abc123')).assertTrue();
      expect(!str.includes('credentials')).assertTrue();
      expect(!str.includes('xyz789')).assertTrue();
      done();
    });

    // ========== Equals 测试 ==========

    it('testEquals', 0, async (done: Function) => {
      const headers1 = Headers.headersOf('Content-Type', 'text/html');
      const headers2 = Headers.headersOf('Content-Type', 'text/html');
      expect(headers1.equals(headers2)).assertTrue();
      done();
    });

    it('testNotEquals', 0, async (done: Function) => {
      const headers1 = Headers.headersOf('Content-Type', 'text/html');
      const headers2 = Headers.headersOf('Content-Type', 'application/json');
      expect(headers1.equals(headers2)).assertFalse();
      done();
    });

    it('testEqualsDifferentOrder', 0, async (done: Function) => {
      const headers1 = Headers.headersOf(
        'Content-Type', 'text/html',
        'Accept', 'application/json'
      );
      const headers2 = Headers.headersOf(
        'Accept', 'application/json',
        'Content-Type', 'text/html'
      );
      // Order matters in equals
      expect(headers1.equals(headers2)).assertFalse();
      done();
    });

    // ========== NewBuilder 测试 ==========

    it('testNewBuilder', 0, async (done: Function) => {
      const original = Headers.headersOf('Content-Type', 'text/html');
      const modified = original.newBuilder()
        .add('Accept', 'application/json')
        .build();
      
      expect(original.size).assertEqual(1);
      expect(modified.size).assertEqual(2);
      expect(modified.get('Content-Type')).assertEqual('text/html');
      expect(modified.get('Accept')).assertEqual('application/json');
      done();
    });

    // ========== 迭代器测试 ==========

    it('testIterator', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Content-Type', 'text/html',
        'Accept', 'application/json'
      );
      
      const entries: Array<[string, string]> = [];
      for (const entry of headers) {
        entries.push(entry);
      }
      
      expect(entries.length).assertEqual(2);
      expect(entries[0][0]).assertEqual('Content-Type');
      expect(entries[0][1]).assertEqual('text/html');
      expect(entries[1][0]).assertEqual('Accept');
      expect(entries[1][1]).assertEqual('application/json');
      done();
    });

    // ========== 验证测试 ==========

    it('testCheckNameEmpty', 0, async (done: Function) => {
      try {
        new Headers.Builder().add('', 'value');
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('empty');
      }
      done();
    });

    it('testCheckNameInvalidChar', 0, async (done: Function) => {
      try {
        new Headers.Builder().add('Content Type', 'text/html'); // Space is invalid
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('Unexpected char');
      }
      done();
    });

    it('testCheckNameControlChar', 0, async (done: Function) => {
      try {
        new Headers.Builder().add('Content\u0000Type', 'text/html');
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('Unexpected char');
      }
      done();
    });

    it('testCheckValueInvalidChar', 0, async (done: Function) => {
      try {
        new Headers.Builder().add('Content-Type', 'text/html\u0000');
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('Unexpected char');
      }
      done();
    });

    it('testCheckValueTabAllowed', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('X-Custom', 'value\twith\ttabs')
        .build();
      expect(headers.get('X-Custom')).assertEqual('value\twith\ttabs');
      done();
    });

    it('testCheckValueSensitiveHeaderRedacted', 0, async (done: Function) => {
      try {
        new Headers.Builder().add('Authorization', 'Bearer\u0000token');
        expect(false).assertTrue();
      } catch (e) {
        const msg = (e as Error).message;
        expect(msg).assertContain('Unexpected char');
        // Should NOT contain the actual token value
        expect(!msg.includes('Bearer')).assertTrue();
      }
      done();
    });

    // ========== Lenient 模式测试 ==========

    it('testAddLenientWithLineEmptyName', 0, async (done: Function) => {
      const builder = new Headers.Builder();
      builder.addLenientWithLine(':value');
      const headers = builder.build();
      
      expect(headers.size).assertEqual(1);
      expect(headers.name(0)).assertEqual('');
      expect(headers.value(0)).assertEqual('value');
      done();
    });

    it('testAddLenientWithLineNoColon', 0, async (done: Function) => {
      const builder = new Headers.Builder();
      builder.addLenientWithLine('invalid-header-line');
      const headers = builder.build();
      
      expect(headers.size).assertEqual(1);
      expect(headers.name(0)).assertEqual('');
      expect(headers.value(0)).assertEqual('invalid-header-line');
      done();
    });

    // ========== 边界情况测试 ==========

    it('testWhitespaceInValues', 0, async (done: Function) => {
      const headers = Headers.headersOf('Content-Type', '  text/html  ');
      expect(headers.get('Content-Type')).assertEqual('text/html'); // Should be trimmed
      done();
    });

    it('testMultipleColonsInLine', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .addWithLine('X-Custom: value:with:colons')
        .build();
      expect(headers.get('X-Custom')).assertEqual('value:with:colons');
      done();
    });

    it('testEmptyValue', 0, async (done: Function) => {
      const headers = Headers.headersOf('X-Empty', '');
      expect(headers.get('X-Empty')).assertEqual('');
      done();
    });

    it('testVeryLongHeaderValue', 0, async (done: Function) => {
      const longValue = 'x'.repeat(8000);
      const headers = Headers.headersOf('X-Long', longValue);
      expect(headers.get('X-Long')).assertEqual(longValue);
      done();
    });

    it('testManyHeaders', 0, async (done: Function) => {
      const builder = new Headers.Builder();
      for (let i = 0; i < 100; i++) {
        builder.add(`X-Header-${i}`, `value-${i}`);
      }
      const headers = builder.build();
      
      expect(headers.size).assertEqual(100);
      expect(headers.get('X-Header-0')).assertEqual('value-0');
      expect(headers.get('X-Header-99')).assertEqual('value-99');
      done();
    });

  })
}
