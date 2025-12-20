
import { describe, it, expect } from '@ohos/hypium';
import { TlsVersion } from '@harmony-lib/okhttp';
import { socket } from '@kit.NetworkKit';

export default function TlsVersionTest() {
  describe('TlsVersionTest', () => {
    
    // 测试静态常量是否正确定义
    it('should_have_correct_static_TLS_version_constants', 0, async (done: Function) => {
      expect(TlsVersion.TLS_1_3 instanceof TlsVersion).assertTrue();
      expect(TlsVersion.TLS_1_2 instanceof TlsVersion).assertTrue();
      expect(TlsVersion.TLS_1_1 instanceof TlsVersion).assertTrue();
      expect(TlsVersion.TLS_1_0 instanceof TlsVersion).assertTrue();
      expect(TlsVersion.SSL_3_0 instanceof TlsVersion).assertTrue();
      done();
    });

    // 测试 toString 方法
    it('should_return_correct_string_representation_for_TLS_1_3', 0, async (done: Function) => {
      const version = TlsVersion.TLS_1_3;
      expect(version.toString()).assertEqual('TLSv1.3');
      done();
    });

    it('should_return_correct_string_representation_for_TLS_1_2', 0, async (done: Function) => {
      const version = TlsVersion.TLS_1_2;
      expect(version.toString()).assertEqual('TLSv1.2');
      done();
    });

    it('should_return_correct_string_representation_for_TLS_1_1', 0, async (done: Function) => {
      const version = TlsVersion.TLS_1_1;
      expect(version.toString()).assertEqual('TLSv1.1');
      done();
    });

    it('should_return_correct_string_representation_for_TLS_1_0', 0, async (done: Function) => {
      const version = TlsVersion.TLS_1_0;
      expect(version.toString()).assertEqual('TLSv1');
      done();
    });

    it('should_return_correct_string_representation_for_SSL_3_0', 0, async (done: Function) => {
      const version = TlsVersion.SSL_3_0;
      expect(version.toString()).assertEqual('SSLv3');
      done();
    });

    // 测试 forJavaName 方法 - 成功案例
    it('should_return_TLS_1_3_for_TLSv1.3_name', 0, async (done: Function) => {
      const version = TlsVersion.forJavaName('TLSv1.3');
      expect(version).assertEqual(TlsVersion.TLS_1_3);
      expect(version.toString()).assertEqual('TLSv1.3');
      done();
    });

    it('should_return_TLS_1_2_for_TLSv1.2_name', 0, async (done: Function) => {
      const version = TlsVersion.forJavaName('TLSv1.2');
      expect(version).assertEqual(TlsVersion.TLS_1_2);
      expect(version.toString()).assertEqual('TLSv1.2');
      done();
    });

    it('should_return_TLS_1_1_for_TLSv1.1_name', 0, async (done: Function) => {
      const version = TlsVersion.forJavaName('TLSv1.1');
      expect(version).assertEqual(TlsVersion.TLS_1_1);
      expect(version.toString()).assertEqual('TLSv1.1');
      done();
    });

    it('should_return_TLS_1_0_for_TLSv1_name', 0, async (done: Function) => {
      const version = TlsVersion.forJavaName('TLSv1');
      expect(version).assertEqual(TlsVersion.TLS_1_0);
      expect(version.toString()).assertEqual('TLSv1');
      done();
    });

    it('should_return_SSL_3_0_for_SSLv3_name', 0, async (done: Function) => {
      const version = TlsVersion.forJavaName('SSLv3');
      expect(version).assertEqual(TlsVersion.SSL_3_0);
      expect(version.toString()).assertEqual('SSLv3');
      done();
    });

    // 测试 forJavaName 方法 - 错误案例
    it('should_throw_error_for_unknown_TLS_version_name', 0, async (done: Function) => {
      try {
        TlsVersion.forJavaName('TLSv2.0');
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('Unexpected TLS version');
        expect(error.message).assertContain('TLSv2.0');
      }
      done();
    });

    it('should_throw_error_for_empty_string', 0, async (done: Function) => {
      try {
        TlsVersion.forJavaName('');
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('Unexpected TLS version');
      }
      done();
    });

    // 测试 forNameWithProtocol 方法 - 成功案例
    it('should_return_TLSv13_protocol_for_TLSv1.3', 0, async (done: Function) => {
      const protocol = TlsVersion.forNameWithProtocol('TLSv1.3');
      expect(protocol).assertEqual(socket.Protocol.TLSv13);
      done();
    });

    it('should_return_TLSv12_protocol_for_TLSv1.2', 0, async (done: Function) => {
      const protocol = TlsVersion.forNameWithProtocol('TLSv1.2');
      expect(protocol).assertEqual(socket.Protocol.TLSv12);
      done();
    });

    // 测试 forNameWithProtocol 方法 - 不支持的版本
    it('should_throw_error_for_unsupported_TLSv1.1_in_OpenHarmony', 0, async (done: Function) => {
      try {
        TlsVersion.forNameWithProtocol('TLSv1.1');
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('Unsupported protocol for OpenHarmony');
        expect(error.message).assertContain('TLSv1.1');
        expect(error.message).assertContain('Only TLSv1.2 and TLSv1.3 are supported');
      }
      done();
    });

    it('should_throw_error_for_unsupported_TLSv1_in_OpenHarmony', 0, async (done: Function) => {
      try {
        TlsVersion.forNameWithProtocol('TLSv1');
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('Unsupported protocol for OpenHarmony');
        expect(error.message).assertContain('TLSv1');
      }
      done();
    });

    it('should_throw_error_for_unsupported_SSLv3_in_OpenHarmony', 0, async (done: Function) => {
      try {
        TlsVersion.forNameWithProtocol('SSLv3');
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('Unsupported protocol for OpenHarmony');
        expect(error.message).assertContain('SSLv3');
      }
      done();
    });

    // 测试构造函数
    it('should_create_TlsVersion_instance_with_custom_name', 0, async (done: Function) => {
      const customVersion = new TlsVersion('CustomTLS');
      expect(customVersion.javaName).assertEqual('CustomTLS');
      expect(customVersion.toString()).assertEqual('CustomTLS');
      done();
    });

    // 测试 javaName 属性
    it('should_have_correct_javaName_property', 0, async (done: Function) => {
      expect(TlsVersion.TLS_1_3.javaName).assertEqual('TLSv1.3');
      expect(TlsVersion.TLS_1_2.javaName).assertEqual('TLSv1.2');
      expect(TlsVersion.TLS_1_1.javaName).assertEqual('TLSv1.1');
      expect(TlsVersion.TLS_1_0.javaName).assertEqual('TLSv1');
      expect(TlsVersion.SSL_3_0.javaName).assertEqual('SSLv3');
      done();
    });

    // 边界测试
    it('should_handle_case_sensitive_protocol_names', 0, async (done: Function) => {
      try {
        TlsVersion.forJavaName('tlsv1.3'); // lowercase
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('Unexpected TLS version');
      }
      done();
    });

    it('should_handle_protocol_names_with_extra_spaces', 0, async (done: Function) => {
      try {
        TlsVersion.forJavaName(' TLSv1.3 '); // with spaces
        expect(true).assertEqual(false); // Should not reach here
      } catch (error) {
        expect(error.message).assertContain('Unexpected TLS version');
      }
      done();
    });

  });
}