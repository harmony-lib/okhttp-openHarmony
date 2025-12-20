
import { describe, it, expect } from '@ohos/hypium';
import { RequestBody, MediaType } from '@harmony-lib/okhttp';
import { fileIo as fs } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Timeout } from '@harmony-lib/okhttp/src/main/ets/okio/Timeout';

// Mock Sink implementation for testing
class MockSink {
  private writtenData: Uint8Array[] = [];
  private totalBytes: number = 0;

  timeout(){
    return new Timeout()
  }

  async write(data: Uint8Array | string, byteCount?: number): Promise<void> {
    if (typeof data === 'string') {
      const encoder = new util.TextEncoder();
      data = encoder.encodeInto(data);
    }
    this.writtenData.push(data);
    this.totalBytes += data.byteLength;
  }

  buffer() {
    return this;
  }

  flush() {}

  close() {}

  getWrittenData(): Uint8Array {
    const result = new Uint8Array(this.totalBytes);
    let offset = 0;
    for (const chunk of this.writtenData) {
      result.set(chunk, offset);
      offset += chunk.byteLength;
    }
    return result;
  }

  getWrittenString(): string {
    const decoder = new util.TextDecoder('utf-8', { ignoreBOM: true });
    return decoder.decodeWithStream(this.getWrittenData());
  }

  getTotalBytes(): number {
    return this.totalBytes;
  }
}

export default function RequestBodyTest() {
  describe('RequestBodyTest', () => {

    // ==================== StringToRequestBody Tests ====================
    
    it('should_create_request_body_from_string_without_content_type', 0, async (done: Function) => {
      const testString = 'Hello, World!';
      const requestBody = RequestBody.StringToRequestBody(testString);
      
      expect(requestBody instanceof RequestBody).assertTrue();
      expect(requestBody.contentType()).assertEqual(null);
      expect(requestBody.contentLength()).assertEqual(13); // "Hello, World!" is 13 bytes in UTF-8
      
      done();
    });

    it('should_create_request_body_from_string_with_content_type', 0, async (done: Function) => {
      const testString = 'Hello, World!';
      const contentType = MediaType.toMediaType('text/plain');
      const requestBody = RequestBody.StringToRequestBody(testString, contentType);
      
      expect(requestBody.contentType()?.toString()).assertContain('text/plain');
      expect(requestBody.contentType()?.toString()).assertContain('charset=utf-8');
      
      done();
    });

    it('should_write_string_content_to_sink', 0, async (done: Function) => {
      const testString = 'Test Content';
      const requestBody = RequestBody.StringToRequestBody(testString);
      const mockSink = new MockSink();
      
      await requestBody.writeTo(mockSink);
      
      const writtenString = mockSink.getWrittenString();
      expect(writtenString).assertEqual(testString);
      
      done();
    });

    it('should_handle_empty_string', 0, async (done: Function) => {
      const requestBody = RequestBody.StringToRequestBody('');
      
      expect(requestBody.contentLength()).assertEqual(0);
      
      const mockSink = new MockSink();
      await requestBody.writeTo(mockSink);
      expect(mockSink.getTotalBytes()).assertEqual(0);
      
      done();
    });

    it('should_handle_unicode_characters', 0, async (done: Function) => {
      const testString = '你好，世界！🌍';
      const requestBody = RequestBody.StringToRequestBody(testString);
      
      expect(requestBody.contentLength()).assertLarger(0);
      
      const mockSink = new MockSink();
      await requestBody.writeTo(mockSink);
      const writtenString = mockSink.getWrittenString();
      expect(writtenString).assertEqual(testString);
      
      done();
    });

    it('should_handle_multiline_string', 0, async (done: Function) => {
      const testString = 'Line 1\nLine 2\nLine 3';
      const requestBody = RequestBody.StringToRequestBody(testString);
      
      const mockSink = new MockSink();
      await requestBody.writeTo(mockSink);
      const writtenString = mockSink.getWrittenString();
      expect(writtenString).assertEqual(testString);
      
      done();
    });

    it('should_handle_content_type_with_existing_charset', 0, async (done: Function) => {
      const testString = 'Hello';
      const contentType = MediaType.toMediaType('text/plain; charset=utf-8');
      const requestBody = RequestBody.StringToRequestBody(testString, contentType);
      
      expect(requestBody.contentType()?.charset()?.name()).assertEqual('utf-8');
      
      done();
    });

    // ==================== BytesToRequestBody Tests ====================

    it('should_create_request_body_from_bytes', 0, async (done: Function) => {
      const testBytes = new Uint8Array([72, 101, 108, 108, 111]); // "Hello"
      const requestBody = RequestBody.BytesToRequestBody(testBytes);
      
      expect(requestBody instanceof RequestBody).assertTrue();
      expect(requestBody.contentType()).assertEqual(null);
      expect(requestBody.contentLength()).assertEqual(5);
      
      done();
    });

    it('should_create_request_body_from_bytes_with_content_type', 0, async (done: Function) => {
      const testBytes = new Uint8Array([1, 2, 3, 4]);
      const contentType = MediaType.toMediaType('application/octet-stream');
      const requestBody = RequestBody.BytesToRequestBody(testBytes, contentType);
      
      expect(requestBody.contentType()).assertEqual(contentType);
      expect(requestBody.contentLength()).assertEqual(4);
      
      done();
    });

    it('should_write_bytes_to_sink', 0, async (done: Function) => {
      const testBytes = new Uint8Array([72, 101, 108, 108, 111]); // "Hello"
      const requestBody = RequestBody.BytesToRequestBody(testBytes);
      const mockSink = new MockSink();
      
      await requestBody.writeTo(mockSink);
      
      const writtenData = mockSink.getWrittenData();
      expect(writtenData.length).assertEqual(testBytes.length);
      for (let i = 0; i < testBytes.length; i++) {
        expect(writtenData[i]).assertEqual(testBytes[i]);
      }
      
      done();
    });

    it('should_handle_empty_byte_array', 0, async (done: Function) => {
      const testBytes = new Uint8Array([]);
      const requestBody = RequestBody.BytesToRequestBody(testBytes);
      
      expect(requestBody.contentLength()).assertEqual(0);
      
      const mockSink = new MockSink();
      await requestBody.writeTo(mockSink);
      expect(mockSink.getTotalBytes()).assertEqual(0);
      
      done();
    });

    it('should_handle_large_byte_array', 0, async (done: Function) => {
      const size = 10000;
      const testBytes = new Uint8Array(size);
      for (let i = 0; i < size; i++) {
        testBytes[i] = i % 256;
      }
      
      const requestBody = RequestBody.BytesToRequestBody(testBytes);
      expect(requestBody.contentLength()).assertEqual(size);
      
      const mockSink = new MockSink();
      await requestBody.writeTo(mockSink);
      expect(mockSink.getTotalBytes()).assertEqual(size);
      
      done();
    });

    it('should_use_offset_and_byte_count_parameters', 0, async (done: Function) => {
      const testBytes = new Uint8Array([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
      const offset = 2;
      const byteCount = 5;
      
      const requestBody = RequestBody.BytesToRequestBody(testBytes, null, offset, byteCount);
      expect(requestBody.contentLength()).assertEqual(byteCount);
      
      done();
    });

    it('should_handle_json_content_type', 0, async (done: Function) => {
      const jsonString = '{"name":"test","value":123}';
      const encoder = new util.TextEncoder();
      const testBytes = encoder.encodeInto(jsonString);
      const contentType = MediaType.toMediaType('application/json; charset=utf-8');
      
      const requestBody = RequestBody.BytesToRequestBody(testBytes, contentType);
      
      expect(requestBody.contentType()?.type).assertEqual('application');
      expect(requestBody.contentType()?.subtype).assertEqual('json');
      
      done();
    });

    // ==================== FileAsRequestBody Tests ====================

    it('should_create_request_body_from_file', 0, async (done: Function) => {
      // Create a temporary file
      const tempFilePath = '/data/storage/el2/base/haps/entry/temp/test_file.txt';
      const testContent = 'File content for testing';
      
      try {
        // Write test content to file
        const file = fs.openSync(tempFilePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file.fd, testContent);
        fs.closeSync(file.fd);
        
        // Create RequestBody from file
        const fileForRead = fs.openSync(tempFilePath, fs.OpenMode.READ_ONLY);
        const requestBody = RequestBody.FileAsRequestBody(fileForRead);
        
        expect(requestBody).assertInstanceOf(RequestBody);
        expect(requestBody.contentType()).assertEqual(null);
        expect(requestBody.contentLength()).assertEqual(testContent.length);
        
        fs.closeSync(fileForRead.fd);
        fs.unlinkSync(tempFilePath);
      } catch (error) {
        console.error('File operation error:', error);
      }
      
      done();
    });

    it('should_create_request_body_from_file_with_content_type', 0, async (done: Function) => {
      const tempFilePath = '/data/storage/el2/base/haps/entry/temp/test_file2.txt';
      const testContent = 'Test content';
      const contentType = MediaType.toMediaType('text/plain');
      
      try {
        const file = fs.openSync(tempFilePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file.fd, testContent);
        fs.closeSync(file.fd);
        
        const fileForRead = fs.openSync(tempFilePath, fs.OpenMode.READ_ONLY);
        const requestBody = RequestBody.FileAsRequestBody(fileForRead, contentType);
        
        expect(requestBody.contentType()).assertEqual(contentType);
        
        fs.closeSync(fileForRead.fd);
        fs.unlinkSync(tempFilePath);
      } catch (error) {
        console.error('File operation error:', error);
      }
      
      done();
    });

    it('should_write_file_content_to_sink', 0, async (done: Function) => {
      const tempFilePath = '/data/storage/el2/base/haps/entry/temp/test_file3.txt';
      const testContent = 'File content to write';
      
      try {
        const file = fs.openSync(tempFilePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file.fd, testContent);
        fs.closeSync(file.fd);
        
        const fileForRead = fs.openSync(tempFilePath, fs.OpenMode.READ_ONLY);
        const requestBody = RequestBody.FileAsRequestBody(fileForRead);
        const mockSink = new MockSink();
        
        await requestBody.writeTo(mockSink);
        
        const writtenString = mockSink.getWrittenString();
        expect(writtenString).assertEqual(testContent);
        
        fs.closeSync(fileForRead.fd);
        fs.unlinkSync(tempFilePath);
      } catch (error) {
        console.error('File operation error:', error);
      }
      
      done();
    });

    it('should_handle_large_file', 0, async (done: Function) => {
      const tempFilePath = '/data/storage/el2/base/haps/entry/temp/test_large_file.txt';
      const chunkSize = 1000;
      const chunks = 20;
      const testContent = 'X'.repeat(chunkSize * chunks); // 20KB file
      
      try {
        const file = fs.openSync(tempFilePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file.fd, testContent);
        fs.closeSync(file.fd);
        
        const fileForRead = fs.openSync(tempFilePath, fs.OpenMode.READ_ONLY);
        const requestBody = RequestBody.FileAsRequestBody(fileForRead);
        
        expect(requestBody.contentLength()).assertEqual(testContent.length);
        
        const mockSink = new MockSink();
        await requestBody.writeTo(mockSink);
        expect(mockSink.getTotalBytes()).assertEqual(testContent.length);
        
        fs.closeSync(fileForRead.fd);
        fs.unlinkSync(tempFilePath);
      } catch (error) {
        console.error('File operation error:', error);
      }
      
      done();
    });

    it('should_handle_empty_file', 0, async (done: Function) => {
      const tempFilePath = '/data/storage/el2/base/haps/entry/temp/test_empty_file.txt';
      
      try {
        const file = fs.openSync(tempFilePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.closeSync(file.fd);
        
        const fileForRead = fs.openSync(tempFilePath, fs.OpenMode.READ_ONLY);
        const requestBody = RequestBody.FileAsRequestBody(fileForRead);
        
        expect(requestBody.contentLength()).assertEqual(0);
        
        const mockSink = new MockSink();
        await requestBody.writeTo(mockSink);
        expect(mockSink.getTotalBytes()).assertEqual(0);
        
        fs.closeSync(fileForRead.fd);
        fs.unlinkSync(tempFilePath);
      } catch (error) {
        console.error('File operation error:', error);
      }
      
      done();
    });

    // ==================== Abstract Methods Tests ====================

    it('should_return_false_for_isDuplex_by_default', 0, async (done: Function) => {
      const requestBody = RequestBody.StringToRequestBody('test');
      expect(requestBody.isDuplex()).assertFalse();
      done();
    });

    it('should_return_false_for_isOneShot_by_default', 0, async (done: Function) => {
      const requestBody = RequestBody.StringToRequestBody('test');
      expect(requestBody.isOneShot()).assertFalse();
      done();
    });

    // ==================== MediaType Integration Tests ====================

    it('should_work_with_various_media_types', 0, async (done: Function) => {
      const testCases = [
        'text/plain',
        'application/json',
        'application/xml',
        'text/html',
        'application/octet-stream',
        'image/png',
        'video/mp4'
      ];
      
      for (const mediaTypeStr of testCases) {
        const mediaType = MediaType.toMediaType(mediaTypeStr);
        const requestBody = RequestBody.StringToRequestBody('test', mediaType);
        expect(requestBody.contentType() !== null).assertTrue();
      }
      
      done();
    });

    it('should_preserve_media_type_parameters', 0, async (done: Function) => {
      const mediaType = MediaType.toMediaType('application/json; charset=utf-8; boundary=----Boundary');
      const requestBody = RequestBody.StringToRequestBody('{"test": true}', mediaType);
      
      const resultType = requestBody.contentType();
      expect(resultType !== null).assertTrue();
      expect(resultType?.toString()).assertContain('charset=utf-8');
      
      done();
    });

    // ==================== Edge Cases and Error Handling ====================

    it('should_handle_null_content_type_gracefully', 0, async (done: Function) => {
      const requestBody = RequestBody.StringToRequestBody('test', null);
      expect(requestBody.contentType()).assertEqual(null);
      done();
    });

    it('should_handle_undefined_content_type_gracefully', 0, async (done: Function) => {
      const requestBody = RequestBody.StringToRequestBody('test', undefined);
      expect(requestBody.contentType()).assertEqual(null);
      done();
    });

    it('should_handle_special_characters_in_string', 0, async (done: Function) => {
      const specialString = '!@#$%^&*()_+-={}[]|\\:";\'<>?,./~`';
      const requestBody = RequestBody.StringToRequestBody(specialString);
      
      const mockSink = new MockSink();
      await requestBody.writeTo(mockSink);
      const writtenString = mockSink.getWrittenString();
      expect(writtenString).assertEqual(specialString);
      
      done();
    });

    // ==================== Performance Tests ====================

    it('should_efficiently_handle_multiple_writes', 0, async (done: Function) => {
      const testString = 'Test data';
      const requestBody = RequestBody.StringToRequestBody(testString);
      
      // Write to sink multiple times (simulating retries)
      for (let i = 0; i < 3; i++) {
        const mockSink = new MockSink();
        await requestBody.writeTo(mockSink);
        expect(mockSink.getWrittenString()).assertEqual(testString);
      }
      
      done();
    });

    // ==================== Integration Tests ====================

    it('should_work_in_complete_http_request_scenario', 0, async (done: Function) => {
      const jsonData = JSON.stringify({
        username: 'testuser',
        email: 'test@example.com',
        age: 25
      });
      
      const contentType = MediaType.toMediaType('application/json; charset=utf-8');
      const requestBody = RequestBody.StringToRequestBody(jsonData, contentType);
      
      // Verify all properties
      expect(requestBody.contentType()?.type).assertEqual('application');
      expect(requestBody.contentType()?.subtype).assertEqual('json');
      expect(requestBody.contentLength()).assertEqual(jsonData.length);
      expect(requestBody.isDuplex()).assertFalse();
      expect(requestBody.isOneShot()).assertFalse();
      
      // Verify content can be written
      const mockSink = new MockSink();
      await requestBody.writeTo(mockSink);
      const writtenString = mockSink.getWrittenString();
      expect(writtenString).assertEqual(jsonData);
      
      done();
    });

    it('should_correctly_calculate_byte_length_for_various_encodings', 0, async (done: Function) => {
      // ASCII characters (1 byte each)
      const ascii = 'Hello';
      const asciiBody = RequestBody.StringToRequestBody(ascii);
      expect(asciiBody.contentLength()).assertEqual(5);
      
      // Chinese characters (typically 3 bytes each in UTF-8)
      const chinese = '你好';
      const chineseBody = RequestBody.StringToRequestBody(chinese);
      expect(chineseBody.contentLength()).assertEqual(6); // 2 chars × 3 bytes
      
      // Emoji (typically 4 bytes in UTF-8)
      const emoji = '😀';
      const emojiBody = RequestBody.StringToRequestBody(emoji);
      expect(emojiBody.contentLength()).assertLarger(0);
      
      done();
    });

  });
}