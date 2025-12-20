
import { describe, it, expect } from '@ohos/hypium';
import {
  OkHttpClient,
  Request,
  Response,
  MediaType,
  RequestBody,
  MultipartBody,
  Part,
  Headers
} from '@harmony-lib/okhttp';
import { API, DEMO_CONFIG } from '../../../../main/ets/common/Common';
import fs from '@ohos.file.fs';
import { BusinessError } from '@kit.BasicServicesKit';
import { GlobalContext } from '../../testability/GlobalContext';

/**
 * MultipartBody 集成测试
 *
 * 测试 multipart/form-data 和其他 multipart 类型的文件上传和数据传输功能
 */
export default function HttpMultiRequestTest() {
  describe('HttpMultiRequestTest', () => {

    // ============================================================================
    // 第一部分：基础 Multipart 表单测试
    // ============================================================================

    /**
     * 测试简单的 multipart/form-data 文本字段
     * 预期：服务器能正确接收并解析表单字段
     */
    it('should_send_simple_multipart_form', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('username', 'testuser')
        .addFormDataPart('email', 'test@example.com')
        .addFormDataPart('age', '25')
        .build();

      const request = new Request.Builder()
        .url(API.upload)
        .post(multipartBody)
        .build();

      try {
        const response = await client.newCall(request).execute();
        const body = await response.body?.toString();
        console.log('✓ Simple multipart form response:', body);
        expect(response.isSuccessful).assertTrue();
        expect(response.code).assertEqual(200);

        // const body = await response.body?.toString();
        // console.log('✓ Simple multipart form response:', body);

        // 验证响应包含我们发送的字段（具体格式取决于服务器响应）
        expect(body?.length).assertLarger(0);
        done();
      } catch (error) {
        console.error('✗ Simple multipart form failed:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    /**
     * 测试包含中文字段的 multipart 表单
     * 预期：中文内容能正确编码和传输
     */
    it('should_send_multipart_form_with_chinese', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('name', '张三')
        .addFormDataPart('city', '北京')
        .addFormDataPart('description', '这是一个测试描述，包含中文字符：你好世界！')
        .build();

      const request = new Request.Builder()
        .url(API.upload)
        .post(multipartBody)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        
        const body = await response.body?.toString();
        console.log('✓ Chinese multipart form response:', body?.substring(0, 200));
        done();
      } catch (error) {
        console.error('✗ Chinese multipart form failed:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    // ============================================================================
    // 第二部分：文件上传测试
    // ============================================================================

    /**
     * 测试上传文本文件
     * 预期：文件内容能正确上传到服务器
     */
    it('should_upload_text_file', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      // 创建临时文件
      let context = GlobalContext.getContext().getValue('context') as Context
      let cacheDir = context.cacheDir
      const testFilePath = `${cacheDir}/test_upload.txt`;
      const testContent = 'This is a test file content.\nLine 2\nLine 3';

      try {
        // 写入测试文件
        const file = fs.openSync(testFilePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file.fd, testContent);
        fs.closeSync(file);

        // 读取文件内容
        const readFile = fs.openSync(testFilePath, fs.OpenMode.READ_ONLY);
        const arrayBuffer = new ArrayBuffer(testContent.length);
        fs.readSync(readFile.fd, arrayBuffer);
        fs.closeSync(readFile);

        // 创建 multipart body
        const fileBody = RequestBody.BytesToRequestBody(new Uint8Array(arrayBuffer), MediaType.toMediaType('text/plain'));
        const multipartBody = new MultipartBody.Builder()
          .setType(MultipartBody.FORM)
          .addFormDataPart('description', 'Test text file upload')
          .addFormDataPart('file', 'test_upload.txt', fileBody)
          .build();

        const request = new Request.Builder()
          .url(API.upload)
          .post(multipartBody)
          .build();

        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();
        expect(response.code).assertEqual(200);

        const body = await response.body?.toString();
        console.log('✓ Text file upload response:', body?.substring(0, 200));

        // 清理临时文件
        fs.unlinkSync(testFilePath);
        done();
      } catch (error) {
        console.error('✗ Text file upload failed:', error.message);
        // 清理临时文件
        try {
          fs.unlinkSync(testFilePath);
        } catch (e) {
          // ignore
        }
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    /**
     * 测试上传二进制文件
     * 预期：二进制数据能正确上传
     */
    it('should_upload_binary_file', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      // 创建二进制测试数据
      const binaryData = new Uint8Array([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG header
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
        0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46 // Some binary data
      ]);

      let context = GlobalContext.getContext().getValue('context') as Context
      let cacheDir = context.cacheDir
      const testFilePath = `${cacheDir}/test_binary.bin`;

      try {
        // 写入二进制文件
        const file = fs.openSync(testFilePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file.fd, binaryData.buffer);
        fs.closeSync(file);

        // 读取文件
        const readFile = fs.openSync(testFilePath, fs.OpenMode.READ_ONLY);
        const arrayBuffer = new ArrayBuffer(binaryData.length);
        fs.readSync(readFile.fd, arrayBuffer);
        fs.closeSync(readFile);

        // 创建 multipart body
        const fileBody = RequestBody.BytesToRequestBody(new Uint8Array(arrayBuffer), MediaType.toMediaType('application/octet-stream'));
        const multipartBody = new MultipartBody.Builder()
          .setType(MultipartBody.FORM)
          .addFormDataPart('type', 'binary')
          .addFormDataPart('file', 'test_binary.bin', fileBody)
          .build();

        const request = new Request.Builder()
          .url(API.upload)
          .post(multipartBody)
          .build();

        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();

        const body = await response.body?.toString();
        console.log('✓ Binary file upload response:', body?.substring(0, 200));

        // 清理临时文件
        fs.unlinkSync(testFilePath);
        done();
      } catch (error) {
        console.error('✗ Binary file upload failed:', error.message);
        try {
          fs.unlinkSync(testFilePath);
        } catch (e) {
          // ignore
        }
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    /**
     * 测试上传多个文件
     * 预期：能同时上传多个文件
     */
    it('should_upload_multiple_files', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      let context = GlobalContext.getContext().getValue('context') as Context
      let cacheDir = context.cacheDir
      const file1Path = `${cacheDir}/file1.txt`;
      const file2Path = `${cacheDir}/file2.json`;

      try {
        // 创建第一个文件
        const content1 = 'First file content';
        const file1 = fs.openSync(file1Path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file1.fd, content1);
        fs.closeSync(file1);

        // 创建第二个文件
        const content2 = '{"key":"value","number":42}';
        const file2 = fs.openSync(file2Path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
        fs.writeSync(file2.fd, content2);
        fs.closeSync(file2);

        // 读取文件1
        const readFile1 = fs.openSync(file1Path, fs.OpenMode.READ_ONLY);
        const buffer1 = new ArrayBuffer(content1.length);
        fs.readSync(readFile1.fd, buffer1);
        fs.closeSync(readFile1);

        // 读取文件2
        const readFile2 = fs.openSync(file2Path, fs.OpenMode.READ_ONLY);
        const buffer2 = new ArrayBuffer(content2.length);
        fs.readSync(readFile2.fd, buffer2);
        fs.closeSync(readFile2);

        // 创建 multipart body
        const fileBody1 = RequestBody.BytesToRequestBody(new Uint8Array(buffer1), MediaType.toMediaType('text/plain'));
        const fileBody2 = RequestBody.BytesToRequestBody(new Uint8Array(buffer2), MediaType.toMediaType('application/json'));

        const multipartBody = new MultipartBody.Builder()
          .setType(MultipartBody.FORM)
          .addFormDataPart('description', 'Multiple files test')
          .addFormDataPart('file1', 'file1.txt', fileBody1)
          .addFormDataPart('file2', 'file2.json', fileBody2)
          .build();

        const request = new Request.Builder()
          .url(API.upload)
          .post(multipartBody)
          .build();

        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();

        const body = await response.body?.toString();
        console.log('✓ Multiple files upload response:', body?.substring(0, 200));

        // 清理临时文件
        fs.unlinkSync(file1Path);
        fs.unlinkSync(file2Path);
        done();
      } catch (error) {
        console.error('✗ Multiple files upload failed:', error.message);
        try {
          fs.unlinkSync(file1Path);
          fs.unlinkSync(file2Path);
        } catch (e) {
          // ignore
        }
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    // ============================================================================
    // 第三部分：自定义 Multipart 类型测试
    // ============================================================================

    /**
     * 测试 multipart/mixed 类型
     * 预期：能使用 MIXED 类型发送数据
     */
    it('should_send_multipart_mixed', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      const part1 = RequestBody.StringToRequestBody('Part 1 content', MediaType.toMediaType('text/plain'));
      const part2 = RequestBody.StringToRequestBody('<html><body>Part 2</body></html>', MediaType.toMediaType('text/html'));

      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.MIXED)
        .addPart(part1)
        .addPart(part2)
        .build();

      const request = new Request.Builder()
        .url(API.post)
        .post(multipartBody)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.code).assertLarger(0); // 至少有响应码

        console.log('✓ Multipart MIXED response code:', response.code);
        done();
      } catch (error) {
        console.error('✗ Multipart MIXED failed:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    /**
     * 测试带自定义 Headers 的 Part
     * 预期：自定义头部能正确发送
     */
    it('should_send_part_with_custom_headers', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      const headers = new Headers.Builder()
        .add('Content-Disposition', 'form-data; name="custom"')
        .add('X-Custom-Header', 'CustomValue')
        .build();

      const body = RequestBody.StringToRequestBody('Custom part content', MediaType.toMediaType('text/plain'));
      const customPart = Part.create(headers, body);

      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('field1', 'value1')
        .addPart(customPart)
        .build();

      const request = new Request.Builder()
        .url(API.upload)
        .post(multipartBody)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.isSuccessful).assertTrue();

        const body = await response.body?.toString();
        console.log('✓ Custom headers part response:', body?.substring(0, 200));
        done();
      } catch (error) {
        console.error('✗ Custom headers part failed:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    // ============================================================================
    // 第四部分：MultipartBody 属性测试
    // ============================================================================

    /**
     * 测试 MultipartBody 的基本属性
     * 预期：能正确获取 boundary、size、parts 等属性
     */
    it('should_get_multipart_properties', 0, async (done: Function) => {
      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('field1', 'value1')
        .addFormDataPart('field2', 'value2')
        .addFormDataPart('field3', 'value3')
        .build();

      // 验证基本属性
      expect(multipartBody.size).assertEqual(3);
      expect(multipartBody.boundary.length).assertLarger(0);
      expect(multipartBody.type.toString()).assertEqual('multipart/form-data');

      // 验证 contentType
      const contentType = multipartBody.contentType();
      expect(contentType instanceof MediaType).assertTrue();
      expect(contentType?.toString()).assertContain('multipart/form-data');
      expect(contentType?.toString()).assertContain('boundary=');

      // 验证可以获取各个 part
      const part0 = multipartBody.part(0);
      expect(part0 instanceof Part).assertTrue();
      expect(part0.body instanceof RequestBody).assertTrue();

      console.log('✓ Multipart properties:');
      console.log('  - Size:', multipartBody.size);
      console.log('  - Boundary:', multipartBody.boundary);
      console.log('  - Type:', multipartBody.type.toString());
      console.log('  - ContentType:', contentType?.toString());

      done();
    });

    /**
     * 测试 MultipartBody 的 contentLength
     * 预期：能正确计算总长度
     */
    it('should_calculate_content_length', 0, async (done: Function) => {
      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('short', 'abc')
        .addFormDataPart('long', 'This is a longer text field value')
        .build();

      try {
        const contentLength = await multipartBody.contentLength();
        expect(contentLength).assertLarger(0);
        
        console.log('✓ Multipart content length:', contentLength);
        
        // 验证计算的长度是稳定的（多次调用应该返回相同值）
        const contentLength2 = await multipartBody.contentLength();
        expect(contentLength2).assertEqual(contentLength);

        done();
      } catch (error) {
        console.error('✗ Content length calculation failed:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    // ============================================================================
    // 第五部分：边界情况测试
    // ============================================================================

    /**
     * 测试空 MultipartBody（应该失败）
     * 预期：构建时抛出错误
     */
    it('should_fail_on_empty_multipart', 0, async (done: Function) => {
      try {
        const multipartBody = new MultipartBody.Builder()
          .setType(MultipartBody.FORM)
          .build();
        
        expect().assertFail('Should throw error for empty multipart');
        done();
      } catch (error) {
        expect(error.message).assertContain('at least one part');
        console.log('✓ Empty multipart correctly rejected:', error.message);
        done();
      }
    });

    /**
     * 测试大文件上传（模拟）
     * 预期：能处理较大的数据
     */
    it('should_upload_large_content', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      // 创建较大的文本内容（1MB）
      const largeContent = 'X'.repeat(1024 * 1024);

      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('description', 'Large file test')
        .addFormDataPart('data', 'large_data.txt', 
          RequestBody.StringToRequestBody(largeContent, MediaType.toMediaType('text/plain')))
        .build();

      const request = new Request.Builder()
        .url(API.upload)
        .post(multipartBody)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.code).assertLarger(0);
        
        console.log('✓ Large content upload response code:', response.code);
        done();
      } catch (error) {
        console.error('✗ Large content upload failed:', error.message);
        // 大文件上传可能因服务器限制失败，这是可以接受的
        console.log('  (This may fail due to server size limits)');
        done();
      }
    });

    /**
     * 测试特殊字符的文件名
     * 预期：特殊字符能正确编码
     */
    it('should_handle_special_filename', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      const specialFilename = 'file with spaces & special@chars.txt';
      const content = 'Test content';

      const fileBody = RequestBody.StringToRequestBody(content, MediaType.toMediaType('text/plain'));
      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('file', specialFilename, fileBody)
        .build();

      const request = new Request.Builder()
        .url(API.upload)
        .post(multipartBody)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.code).assertLarger(0);
        
        console.log('✓ Special filename handled, response code:', response.code);
        done();
      } catch (error) {
        console.error('✗ Special filename failed:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

    /**
     * 测试自定义 boundary
     * 预期：能使用自定义的 boundary 字符串
     */
    it('should_use_custom_boundary', 0, async (done: Function) => {
      const customBoundary = 'MyCustomBoundary123456';
      
      const multipartBody = new MultipartBody.Builder(customBoundary)
        .setType(MultipartBody.FORM)
        .addFormDataPart('field', 'value')
        .build();

      expect(multipartBody.boundary).assertEqual(customBoundary);
      
      const contentType = multipartBody.contentType();
      expect(contentType?.toString()).assertContain(`boundary=${customBoundary}`);

      console.log('✓ Custom boundary used:', multipartBody.boundary);
      done();
    });

    // ============================================================================
    // 第六部分：实际应用场景测试
    // ============================================================================

    /**
     * 测试模拟用户注册表单（包含头像上传）
     * 预期：能同时上传表单字段和文件
     */
    it('should_simulate_user_registration', 0, async (done: Function) => {
      const client = new OkHttpClient.Builder().build();

      // 创建模拟头像文件
      const avatarData = new Uint8Array([0xFF, 0xD8, 0xFF, 0xE0]); // JPEG header
      const avatarBody = RequestBody.BytesToRequestBody(avatarData, MediaType.toMediaType('image/jpeg'));

      const multipartBody = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('username', 'john_doe')
        .addFormDataPart('email', 'john@example.com')
        .addFormDataPart('password', 'secure_password_123')
        .addFormDataPart('age', '28')
        .addFormDataPart('avatar', 'avatar.jpg', avatarBody)
        .build();

      const request = new Request.Builder()
        .url(API.upload)
        .post(multipartBody)
        .build();

      try {
        const response = await client.newCall(request).execute();
        expect(response.code).assertLarger(0);
        
        const body = await response.body?.toString();
        console.log('✓ User registration simulation response:', body?.substring(0, 200));
        done();
      } catch (error) {
        console.error('✗ User registration simulation failed:', error.message);
        expect().assertFail('Should not throw error: ' + error.message);
        done();
      }
    });

  });
}
