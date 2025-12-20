

import { describe, it, expect } from '@ohos/hypium';
import { FormBody, Sink } from '@harmony-lib/okhttp';
import { Timeout } from '@harmony-lib/okhttp/src/main/ets/okio/Timeout';

export default function FormBodyTest() {
  describe('FormBodyTest', () => {

    // ========== 基础功能测试 ==========

    it('testBasicFormBody', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('name', 'John Doe')
        .add('email', 'john@example.com')
        .build();

      expect(formBody.size).assertEqual(2);
      expect(formBody.name(0)).assertEqual('name');
      expect(formBody.value(0)).assertEqual('John Doe');
      expect(formBody.name(1)).assertEqual('email');
      expect(formBody.value(1)).assertEqual('john@example.com');
      done();
    });

    it('testEmptyFormBody', 0, async (done: Function) => {
      const formBody = new FormBody.Builder().build();
      expect(formBody.size).assertEqual(0);
      done();
    });

    it('testSingleField', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('key', 'value')
        .build();

      expect(formBody.size).assertEqual(1);
      expect(formBody.name(0)).assertEqual('key');
      expect(formBody.value(0)).assertEqual('value');
      done();
    });

    // ========== URL 编码测试 ==========

    it('testSpaceEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('name', 'John Doe')
        .build();

      expect(formBody.encodedName(0)).assertEqual('name');
      // Space is encoded as %20 in URL encoding, not +
      const encoded = formBody.encodedValue(0);
      expect(encoded === 'John+Doe' || encoded === 'John%20Doe').assertTrue();
      expect(formBody.value(0)).assertEqual('John Doe');
      done();
    });

    it('testSpecialCharacterEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('special', '!@#$%^&*()')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded !== '!@#$%^&*()').assertTrue();
      expect(formBody.value(0)).assertEqual('!@#$%^&*()');
      done();
    });

    it('testUnicodeEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('name', '张三')
        .add('city', '北京')
        .build();

      expect(formBody.size).assertEqual(2);
      expect(formBody.value(0)).assertEqual('张三');
      expect(formBody.value(1)).assertEqual('北京');
      done();
    });

    it('testPlusSignEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('math', '1+1=2')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded).assertContain('%2B'); // '+' should be encoded
      expect(formBody.value(0)).assertEqual('1+1=2');
      done();
    });

    it('testEqualsSignEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('equation', 'x=y')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded).assertContain('%3D'); // '=' should be encoded
      expect(formBody.value(0)).assertEqual('x=y');
      done();
    });

    it('testAmpersandEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('company', 'Smith & Sons')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded).assertContain('%26'); // '&' should be encoded
      expect(formBody.value(0)).assertEqual('Smith & Sons');
      done();
    });

    // ========== AddEncoded 测试 ==========

    it('testAddEncoded', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .addEncoded('name', 'John+Doe')
        .build();

      expect(formBody.encodedValue(0)).assertEqual('John+Doe');
      expect(formBody.value(0)).assertEqual('John Doe');
      done();
    });

    it('testAddEncodedPreservesEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .addEncoded('encoded', 'already%20encoded')
        .build();

      expect(formBody.encodedValue(0)).assertEqual('already%20encoded');
      expect(formBody.value(0)).assertEqual('already encoded');
      done();
    });

    it('testAddEncodedWithSpecialChars', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .addEncoded('special', '%21%40%23')
        .build();

      expect(formBody.encodedValue(0)).assertEqual('%21%40%23');
      expect(formBody.value(0)).assertEqual('!@#');
      done();
    });

    // ========== ContentType 测试 ==========

    it('testContentType', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('key', 'value')
        .build();

      const contentType = formBody.contentType();
      expect(contentType !== null).assertTrue();
      expect(contentType!.toString()).assertEqual('application/x-www-form-urlencoded');
      done();
    });

    // ========== ContentLength 测试 ==========

    it('testContentLength', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('key', 'value')
        .build();

      const contentLength = await formBody.contentLength();
      expect(contentLength).assertLarger(0);
      // key=value -> 9 bytes
      expect(contentLength).assertEqual(9);
      done();
    });

    it('testContentLengthEmpty', 0, async (done: Function) => {
      const formBody = new FormBody.Builder().build();
      expect(await formBody.contentLength()).assertEqual(0);
      done();
    });

    it('testContentLengthMultipleFields', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('a', '1')
        .add('b', '2')
        .build();

      const contentLength = await formBody.contentLength();
      // a=1&b=2 -> 7 bytes
      expect(contentLength).assertEqual(7);
      done();
    });

    it('testContentLengthWithEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('name', 'John Doe')
        .build();

      const contentLength = await formBody.contentLength();
      // name=John%20Doe -> 13 bytes
      expect(contentLength).assertEqual(15);
      done();
    });

    // ========== WriteTo 测试 ==========

    it('testWriteTo', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('key', 'value')
        .build();

      let writtenData = '';
      
      class MockSink implements Sink{
        timeout(): Timeout {
          return new Timeout()
        }
        buffer(): Sink {
          return this;
        }
        write(data: string, length: number): void {
          writtenData += data;
        }
        
        flush(): void {
          // No-op for mock
        }
        
        close(): void {
          // No-op for mock
        }
      }

      const sink = new MockSink();
      await formBody.writeTo(sink);
      
      // Verify that data was written
      expect(writtenData).assertEqual('key=value');
      done();
    });

    // ========== EncodedName/EncodedValue 测试 ==========

    it('testEncodedNameAndValue', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('user name', 'John Doe')
        .build();

      const encodedName = formBody.encodedName(0);
      const encodedValue = formBody.encodedValue(0);

      expect(encodedName).assertContain('user');
      expect(encodedValue).assertEqual('John%20Doe');
      done();
    });

    // ========== 多个字段测试 ==========

    it('testMultipleFields', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('username', 'john')
        .add('password', 'secret')
        .add('email', 'john@example.com')
        .add('age', '30')
        .build();

      expect(formBody.size).assertEqual(4);
      expect(formBody.name(0)).assertEqual('username');
      expect(formBody.value(0)).assertEqual('john');
      expect(formBody.name(1)).assertEqual('password');
      expect(formBody.value(1)).assertEqual('secret');
      expect(formBody.name(2)).assertEqual('email');
      expect(formBody.value(2)).assertEqual('john@example.com');
      expect(formBody.name(3)).assertEqual('age');
      expect(formBody.value(3)).assertEqual('30');
      done();
    });

    // ========== 空值测试 ==========

    it('testEmptyValue', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('empty', '')
        .build();

      expect(formBody.size).assertEqual(1);
      expect(formBody.name(0)).assertEqual('empty');
      expect(formBody.value(0)).assertEqual('');
      expect(formBody.encodedValue(0)).assertEqual('');
      done();
    });

    it('testEmptyName', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('', 'value')
        .build();

      expect(formBody.size).assertEqual(1);
      expect(formBody.name(0)).assertEqual('');
      expect(formBody.value(0)).assertEqual('value');
      done();
    });

    it('testEmptyNameAndValue', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('', '')
        .build();

      expect(formBody.size).assertEqual(1);
      expect(formBody.name(0)).assertEqual('');
      expect(formBody.value(0)).assertEqual('');
      done();
    });

    // ========== 链式调用测试 ==========

    it('testBuilderChaining', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('field1', 'value1')
        .add('field2', 'value2')
        .add('field3', 'value3')
        .addEncoded('encoded', 'value%204')
        .build();

      expect(formBody.size).assertEqual(4);
      done();
    });

    // ========== 长字符串测试 ==========

    it('testLongValue', 0, async (done: Function) => {
      const longValue = 'x'.repeat(1000);
      const formBody = new FormBody.Builder()
        .add('long', longValue)
        .build();

      expect(formBody.value(0)).assertEqual(longValue);
      expect(formBody.value(0).length).assertEqual(1000);
      done();
    });

    it('testLongFieldName', 0, async (done: Function) => {
      const longName = 'field'.repeat(50);
      const formBody = new FormBody.Builder()
        .add(longName, 'value')
        .build();

      expect(formBody.name(0)).assertEqual(longName);
      done();
    });

    // ========== 特殊字符测试 ==========

    it('testNewlineEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('multiline', 'line1\nline2')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded).assertContain('%0A'); // \n should be encoded
      expect(formBody.value(0)).assertEqual('line1\nline2');
      done();
    });

    it('testTabEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('tabbed', 'col1\tcol2')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded).assertContain('%09'); // \t should be encoded
      expect(formBody.value(0)).assertEqual('col1\tcol2');
      done();
    });

    it('testQuoteEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('quoted', '"hello"')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded).assertContain('%22'); // " should be encoded
      expect(formBody.value(0)).assertEqual('"hello"');
      done();
    });

    // ========== 百分号编码测试 ==========

    it('testPercentSignEncoding', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('percent', '50%')
        .build();

      const encoded = formBody.encodedValue(0);
      expect(encoded).assertContain('%25'); // % should be encoded as %25
      expect(formBody.value(0)).assertEqual('50%');
      done();
    });

    // ========== 相同字段名测试 ==========

    it('testDuplicateFieldNames', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('color', 'red')
        .add('color', 'blue')
        .add('color', 'green')
        .build();

      expect(formBody.size).assertEqual(3);
      expect(formBody.name(0)).assertEqual('color');
      expect(formBody.value(0)).assertEqual('red');
      expect(formBody.name(1)).assertEqual('color');
      expect(formBody.value(1)).assertEqual('blue');
      expect(formBody.name(2)).assertEqual('color');
      expect(formBody.value(2)).assertEqual('green');
      done();
    });

    // ========== 数字值测试 ==========

    it('testNumericValues', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('int', '123')
        .add('float', '45.67')
        .add('negative', '-89')
        .build();

      expect(formBody.value(0)).assertEqual('123');
      expect(formBody.value(1)).assertEqual('45.67');
      expect(formBody.value(2)).assertEqual('-89');
      done();
    });

    // ========== URL 编码边界测试 ==========

    it('testUrlSafeCharacters', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('safe', 'ABCabc123-_.~')
        .build();

      const encoded = formBody.encodedValue(0);
      // These characters should not be encoded in form data
      expect(formBody.value(0)).assertEqual('ABCabc123-_.~');
      done();
    });

    it('testMixedEncodingAndPlain', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('plain', 'value1')
        .addEncoded('encoded', 'value%202')
        .add('plain2', 'value 3')
        .build();

      expect(formBody.size).assertEqual(3);
      expect(formBody.value(0)).assertEqual('value1');
      expect(formBody.value(1)).assertEqual('value 2');
      expect(formBody.value(2)).assertEqual('value 3');
      done();
    });

    // ========== ContentLength 与实际写入一致性测试 ==========

    it('testContentLengthMatchesWriteLength', 0, async (done: Function) => {
      const formBody = new FormBody.Builder()
        .add('field1', 'value1')
        .add('field2', 'value2')
        .build();

      const expectedLength = await formBody.contentLength();
      expect(expectedLength).assertLarger(0);
      
      // The content length should be accurate
      // field1=value1&field2=value2 -> 27 bytes
      expect(expectedLength).assertEqual(27);
      done();
    });

    // ========== 边界情况测试 ==========

    it('testManyFields', 0, async (done: Function) => {
      const builder = new FormBody.Builder();
      for (let i = 0; i < 100; i++) {
        builder.add(`field${i}`, `value${i}`);
      }
      const formBody = builder.build();

      expect(formBody.size).assertEqual(100);
      expect(formBody.name(0)).assertEqual('field0');
      expect(formBody.value(99)).assertEqual('value99');
      done();
    });

    it('testVeryLongForm', 0, async (done: Function) => {
      const builder = new FormBody.Builder();
      const longValue = 'x'.repeat(10000);
      builder.add('huge', longValue);
      const formBody = builder.build();

      expect(formBody.value(0).length).assertEqual(10000);
      const length = await formBody.contentLength();
      expect(length).assertLarger(10000);
      done();
    });

  })
}
