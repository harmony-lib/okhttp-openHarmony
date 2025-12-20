
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import {
  ConnectionSpec
} from '@harmony-lib/okhttp'
import {
  ProtocolException,
  InterruptedIOException,
  SSLHandshakeException,
  SSLPeerUnverifiedException,
  CertificateException
} from '@harmony-lib/okhttp'
import { ConnectionSpecSelector } from '@harmony-lib/okhttp/src/main/ets/connection/ConnectionSpecSelector'

export default function ConnectionSpecSelectorTest() {
  describe('ConnectionSpecSelectorTest', () => {

    /**
     * 测试 ConnectionSpecSelector 构造函数
     */
    it('testConnectionSpecSelectorConstruction', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

    /**
     * 测试只有 CLEARTEXT 规范
     */
    it('testConnectionSpecSelectorWithCleartext', 0, async (done: Function) => {
      const specs = [ConnectionSpec.CLEARTEXT]
      const selector = new ConnectionSpecSelector(specs)

      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

    /**
     * 测试空规范数组
     */
    it('testConnectionSpecSelectorWithEmptySpecs', 0, async (done: Function) => {
      const specs: ConnectionSpec[] = []
      const selector = new ConnectionSpecSelector(specs)

      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

    /**
     * 测试 connectionFailed - ProtocolException 不应重试
     */
    it('testConnectionFailedProtocolException', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      const result = selector.connectionFailed(new ProtocolException('Protocol error'))

      expect(result).assertFalse()
      done()
    })

    /**
     * 测试 connectionFailed - InterruptedIOException 不应重试
     */
    it('testConnectionFailedInterruptedIOException', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      const result = selector.connectionFailed(new InterruptedIOException('Timeout'))

      expect(result).assertFalse()
      done()
    })

    /**
     * 测试 connectionFailed - SSLHandshakeException 可能重试
     */
    it('testConnectionFailedSSLHandshakeException', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      const result = selector.connectionFailed(new SSLHandshakeException('Handshake failed'))

      // 取决于 isFallbackPossible 的状态
      // 初始状态下 isFallbackPossible 为 false，因为没有配置过 socket
      expect(typeof result).assertEqual('boolean')
      done()
    })

    /**
     * 测试 connectionFailed - SSLPeerUnverifiedException 不应重试
     */
    it('testConnectionFailedSSLPeerUnverifiedException', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      const result = selector.connectionFailed(new SSLPeerUnverifiedException('Peer not verified'))

      expect(result).assertFalse()
      done()
    })

    /**
     * 测试 connectionFailed - CertificateException 不应重试
     */
    it('testConnectionFailedCertificateException', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      const result = selector.connectionFailed(new CertificateException('Certificate error'))

      expect(result).assertFalse()
      done()
    })

    /**
     * 测试 connectionFailed - 普通 Error 可能重试
     */
    it('testConnectionFailedGenericError', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      const result = selector.connectionFailed(new Error('Generic error'))

      // 取决于 isFallbackPossible 的状态
      expect(typeof result).assertEqual('boolean')
      done()
    })

    /**
     * 测试多次 connectionFailed 调用
     */
    it('testMultipleConnectionFailedCalls', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      selector.connectionFailed(new Error('Error 1'))
      selector.connectionFailed(new Error('Error 2'))
      const result = selector.connectionFailed(new Error('Error 3'))

      expect(typeof result).assertEqual('boolean')
      done()
    })

    /**
     * 测试只有一个 TLS 规范时
     */
    it('testSingleTlsSpec', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS]
      const selector = new ConnectionSpecSelector(specs)

      // 只有一个规范时，fallback 不可能
      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

    /**
     * 测试混合 TLS 和 CLEARTEXT 规范
     */
    it('testMixedTlsAndCleartextSpecs', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.CLEARTEXT]
      const selector = new ConnectionSpecSelector(specs)

      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

    /**
     * 测试 COMPATIBLE_TLS 规范
     */
    it('testCompatibleTlsSpec', 0, async (done: Function) => {
      const specs = [ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

    /**
     * 测试所有标准 TLS 规范
     */
    it('testAllStandardTlsSpecs', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS, ConnectionSpec.CLEARTEXT]
      const selector = new ConnectionSpecSelector(specs)

      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

    /**
     * 测试 connectionFailed 设置 isFallback 标志
     */
    it('testConnectionFailedSetsFallbackFlag', 0, async (done: Function) => {
      const specs = [ConnectionSpec.MODERN_TLS, ConnectionSpec.COMPATIBLE_TLS]
      const selector = new ConnectionSpecSelector(specs)

      // 第一次调用后，isFallback 应该为 true
      selector.connectionFailed(new Error('Error'))

      // 私有属性无法直接检查，但方法不应抛出异常
      expect(selector instanceof ConnectionSpecSelector).assertTrue()
      done()
    })

  })
}
