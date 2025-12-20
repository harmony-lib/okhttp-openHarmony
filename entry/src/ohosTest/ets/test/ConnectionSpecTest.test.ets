
import { describe, it, expect } from '@ohos/hypium'
import { ConnectionSpec, CipherSuite, TlsVersion } from '@harmony-lib/okhttp'

export default function ConnectionSpecTest() {
  describe('ConnectionSpecTest', () => {
    
    /**
     * 测试 CLEARTEXT 配置
     */
    it('testCleartext', 0, async (done: Function) => {
      const cleartext = ConnectionSpec.CLEARTEXT
      expect(cleartext.isTls).assertEqual(false)
      expect(cleartext.cipherSuites).assertEqual(null)
      expect(cleartext.tlsVersions).assertEqual(null)
      expect(cleartext.supportsTlsExtensions).assertEqual(false)
      done()
    })

    /**
     * 测试 MODERN_TLS 配置
     */
    it('testModernTls', 0, async (done: Function) => {
      const modernTls = ConnectionSpec.MODERN_TLS
      expect(modernTls.isTls).assertEqual(true)
      expect(modernTls.supportsTlsExtensions).assertEqual(true)
      
      // 验证 TLS 版本
      const tlsVersions = modernTls.tlsVersions
      expect(tlsVersions !== null).assertTrue()
      expect(tlsVersions!.length).assertEqual(2)
      expect(tlsVersions!.get(0)).assertEqual(TlsVersion.TLS_1_3)
      expect(tlsVersions!.get(1)).assertEqual(TlsVersion.TLS_1_2)
      
      // 验证密码套件不为空
      const cipherSuites = modernTls.cipherSuites
      expect(cipherSuites !== null).assertTrue()
      expect(cipherSuites!.length).assertLarger(0)
      done()
    })

    /**
     * 测试 RESTRICTED_TLS 配置
     */
    it('testRestrictedTls', 0, async (done: Function) => {
      const restrictedTls = ConnectionSpec.RESTRICTED_TLS
      expect(restrictedTls.isTls).assertEqual(true)
      expect(restrictedTls.supportsTlsExtensions).assertEqual(true)
      
      // 验证 TLS 版本
      const tlsVersions = restrictedTls.tlsVersions
      expect(tlsVersions !== null).assertTrue()
      expect(tlsVersions!.length).assertEqual(2)
      expect(tlsVersions!.get(0)).assertEqual(TlsVersion.TLS_1_3)
      expect(tlsVersions!.get(1)).assertEqual(TlsVersion.TLS_1_2)
      
      // RESTRICTED_TLS 的密码套件应该少于 MODERN_TLS
      const cipherSuites = restrictedTls.cipherSuites
      expect(cipherSuites !== null).assertTrue()
      expect(cipherSuites!.length).assertLarger(0)
      expect(cipherSuites!.length).assertLess(ConnectionSpec.MODERN_TLS.cipherSuites!.length)
      done()
    })

    /**
     * 测试 COMPATIBLE_TLS 配置
     */
    it('testCompatibleTls', 0, async (done: Function) => {
      const compatibleTls = ConnectionSpec.COMPATIBLE_TLS
      expect(compatibleTls.isTls).assertEqual(true)
      expect(compatibleTls.supportsTlsExtensions).assertEqual(true)
      
      // 验证 TLS 版本（包含旧版本）
      const tlsVersions = compatibleTls.tlsVersions
      expect(tlsVersions !== null).assertTrue()
      expect(tlsVersions!.length).assertEqual(4)
      expect(tlsVersions!.get(0)).assertEqual(TlsVersion.TLS_1_3)
      expect(tlsVersions!.get(1)).assertEqual(TlsVersion.TLS_1_2)
      expect(tlsVersions!.get(2)).assertEqual(TlsVersion.TLS_1_1)
      expect(tlsVersions!.get(3)).assertEqual(TlsVersion.TLS_1_0)
      done()
    })

    /**
     * 测试 Builder 创建 cleartext 连接
     */
    it('testBuilderCleartext', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(false).build()
      expect(spec.isTls).assertEqual(false)
      expect(spec.cipherSuites).assertEqual(null)
      expect(spec.tlsVersions).assertEqual(null)
      expect(spec.supportsTlsExtensions).assertEqual(false)
      done()
    })

    /**
     * 测试 Builder 创建默认 TLS 连接
     */
    it('testBuilderDefaultTls', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true).build()
      expect(spec.isTls).assertEqual(true)
      expect(spec.supportsTlsExtensions).assertEqual(false)
      // 默认情况下，所有密码套件和 TLS 版本都启用
      expect(spec.cipherSuites).assertEqual(null)
      expect(spec.tlsVersions).assertEqual(null)
      done()
    })

    /**
     * 测试 Builder 设置特定的密码套件
     */
    it('testBuilderWithCipherSuites', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true)
        .cipherSuites([
          CipherSuite.TLS_AES_128_GCM_SHA256,
          CipherSuite.TLS_AES_256_GCM_SHA384
        ])
        .build()
      
      expect(spec.isTls).assertEqual(true)
      const cipherSuites = spec.cipherSuites
      expect(cipherSuites !== null).assertTrue()
      expect(cipherSuites!.length).assertEqual(2)
      expect(cipherSuites!.get(0)).assertEqual(CipherSuite.TLS_AES_128_GCM_SHA256)
      expect(cipherSuites!.get(1)).assertEqual(CipherSuite.TLS_AES_256_GCM_SHA384)
      done()
    })

    /**
     * 测试 Builder 使用字符串设置密码套件
     */
    it('testBuilderWithCipherSuiteStrings', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true)
        .cipherSuites([
          'TLS_AES_128_GCM_SHA256',
          'TLS_AES_256_GCM_SHA384'
        ])
        .build()
      
      expect(spec.isTls).assertEqual(true)
      const cipherSuites = spec.cipherSuites
      expect(cipherSuites !== null).assertTrue()
      expect(cipherSuites!.length).assertEqual(2)
      expect(cipherSuites!.get(0).javaName).assertEqual('TLS_AES_128_GCM_SHA256')
      expect(cipherSuites!.get(1).javaName).assertEqual('TLS_AES_256_GCM_SHA384')
      done()
    })

    /**
     * 测试 Builder 设置特定的 TLS 版本
     */
    it('testBuilderWithTlsVersions', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true)
        .tlsVersions([TlsVersion.TLS_1_3, TlsVersion.TLS_1_2])
        .build()
      
      expect(spec.isTls).assertEqual(true)
      const tlsVersions = spec.tlsVersions
      expect(tlsVersions !== null).assertTrue()
      expect(tlsVersions!.length).assertEqual(2)
      expect(tlsVersions!.get(0)).assertEqual(TlsVersion.TLS_1_3)
      expect(tlsVersions!.get(1)).assertEqual(TlsVersion.TLS_1_2)
      done()
    })

    /**
     * 测试 Builder 使用字符串设置 TLS 版本
     */
    it('testBuilderWithTlsVersionStrings', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true)
        .tlsVersions(['TLSv1.3', 'TLSv1.2'])
        .build()
      
      expect(spec.isTls).assertEqual(true)
      const tlsVersions = spec.tlsVersions
      expect(tlsVersions !== null).assertTrue()
      expect(tlsVersions!.length).assertEqual(2)
      expect(tlsVersions!.get(0).javaName).assertEqual('TLSv1.3')
      expect(tlsVersions!.get(1).javaName).assertEqual('TLSv1.2')
      done()
    })

    /**
     * 测试 Builder 启用所有密码套件
     */
    it('testBuilderAllEnabledCipherSuites', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true)
        .cipherSuites([CipherSuite.TLS_AES_128_GCM_SHA256])
        .allEnabledCipherSuites()
        .build()
      
      expect(spec.isTls).assertEqual(true)
      expect(spec.cipherSuites).assertEqual(null)
      done()
    })

    /**
     * 测试 Builder 启用所有 TLS 版本
     */
    it('testBuilderAllEnabledTlsVersions', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true)
        .tlsVersions([TlsVersion.TLS_1_3])
        .allEnabledTlsVersions()
        .build()
      
      expect(spec.isTls).assertEqual(true)
      expect(spec.tlsVersions).assertEqual(null)
      done()
    })

    /**
     * 测试 Builder 从现有 ConnectionSpec 构建
     */
    it('testBuilderFromConnectionSpec', 0, async (done: Function) => {
      const original = ConnectionSpec.MODERN_TLS
      const copy = new ConnectionSpec.Builder(original).build()
      
      expect(copy.isTls).assertEqual(original.isTls)
      expect(copy.supportsTlsExtensions).assertEqual(original.supportsTlsExtensions)
      
      // 验证密码套件相同
      const originalCipherSuites = original.cipherSuites
      const copyCipherSuites = copy.cipherSuites
      expect(copyCipherSuites !== null).assertTrue()
      expect(copyCipherSuites!.length).assertEqual(originalCipherSuites!.length)
      
      // 验证 TLS 版本相同
      const originalTlsVersions = original.tlsVersions
      const copyTlsVersions = copy.tlsVersions
      expect(copyTlsVersions !== null).assertTrue()
      expect(copyTlsVersions!.length).assertEqual(originalTlsVersions!.length)
      done()
    })

    /**
     * 测试 equals 方法 - 相同对象
     */
    it('testEqualsSameObject', 0, async (done: Function) => {
      const spec = ConnectionSpec.MODERN_TLS
      expect(spec.equals(spec)).assertEqual(true)
      done()
    })

    /**
     * 测试 equals 方法 - 相同配置
     */
    it('testEqualsSameConfiguration', 0, async (done: Function) => {
      const spec1 = new ConnectionSpec.Builder(true)
        .cipherSuites([CipherSuite.TLS_AES_128_GCM_SHA256])
        .tlsVersions([TlsVersion.TLS_1_3])
        .build()
      
      const spec2 = new ConnectionSpec.Builder(true)
        .cipherSuites([CipherSuite.TLS_AES_128_GCM_SHA256])
        .tlsVersions([TlsVersion.TLS_1_3])
        .build()
      
      expect(spec1.equals(spec2)).assertEqual(true)
      done()
    })

    /**
     * 测试 equals 方法 - 不同的 isTls
     */
    it('testEqualsDifferentIsTls', 0, async (done: Function) => {
      const spec1 = ConnectionSpec.CLEARTEXT
      const spec2 = ConnectionSpec.MODERN_TLS
      expect(spec1.equals(spec2)).assertEqual(false)
      done()
    })

    /**
     * 测试 equals 方法 - 不同的密码套件
     */
    it('testEqualsDifferentCipherSuites', 0, async (done: Function) => {
      const spec1 = new ConnectionSpec.Builder(true)
        .cipherSuites([CipherSuite.TLS_AES_128_GCM_SHA256])
        .build()
      
      const spec2 = new ConnectionSpec.Builder(true)
        .cipherSuites([CipherSuite.TLS_AES_256_GCM_SHA384])
        .build()
      
      expect(spec1.equals(spec2)).assertEqual(false)
      done()
    })

    /**
     * 测试 equals 方法 - 不同的 TLS 版本
     */
    it('testEqualsDifferentTlsVersions', 0, async (done: Function) => {
      const spec1 = new ConnectionSpec.Builder(true)
        .tlsVersions([TlsVersion.TLS_1_3])
        .build()
      
      const spec2 = new ConnectionSpec.Builder(true)
        .tlsVersions([TlsVersion.TLS_1_2])
        .build()
      
      expect(spec1.equals(spec2)).assertEqual(false)
      done()
    })

    /**
     * 测试 equals 方法 - 与非 ConnectionSpec 对象比较
     */
    it('testEqualsWithNonConnectionSpec', 0, async (done: Function) => {
      const spec = ConnectionSpec.MODERN_TLS
      expect(spec.equals("not a connection spec")).assertEqual(false)
      expect(spec.equals(null)).assertEqual(false)
      expect(spec.equals(undefined)).assertEqual(false)
      done()
    })


    /**
     * 测试 toString 方法 - CLEARTEXT
     */
    it('testToStringCleartext', 0, async (done: Function) => {
      const cleartext = ConnectionSpec.CLEARTEXT
      const str = cleartext.toString()
      expect(str).assertEqual('ConnectionSpec()')
      done()
    })

    /**
     * 测试 toString 方法 - 所有启用的配置
     */
    it('testToStringAllEnabled', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true).build()
      const str = spec.toString()
      expect(str).assertContain('ConnectionSpec')
      expect(str).assertContain('[all enabled]')
      done()
    })

    /**
     * 测试 toString 方法 - 特定配置
     */
    it('testToStringWithSpecificConfiguration', 0, async (done: Function) => {
      const spec = new ConnectionSpec.Builder(true)
        .cipherSuites([CipherSuite.TLS_AES_128_GCM_SHA256])
        .tlsVersions([TlsVersion.TLS_1_3])
        .build()
      
      const str = spec.toString()
      expect(str).assertContain('ConnectionSpec')
      expect(str).assertContain('TLS_AES_128_GCM_SHA256')
      expect(str).assertContain('TLSv1.3')
      done()
    })

    /**
     * 测试 toString 方法 - MODERN_TLS
     */
    it('testToStringModernTls', 0, async (done: Function) => {
      const modernTls = ConnectionSpec.MODERN_TLS
      const str = modernTls.toString()
      expect(str).assertContain('ConnectionSpec')
      expect(str).assertContain('cipherSuites=')
      expect(str).assertContain('tlsVersions=')
      expect(str).assertContain('supportsTlsExtensions=true')
      done()
    })

    /**
     * 测试 Builder 验证 - cleartext 不能设置密码套件
     */
    it('testBuilderCleartextCannotSetCipherSuites', 0, async (done: Function) => {
      try {
        new ConnectionSpec.Builder(false)
          .cipherSuites([CipherSuite.TLS_AES_128_GCM_SHA256])
          .build()
        expect(false).assertEqual(true) // 不应该到达这里
      } catch (e) {
        // 预期会抛出错误
        expect(e.message).assertContain('no cipher suites for cleartext connections')
      }
      done()
    })

    /**
     * 测试 Builder 验证 - cleartext 不能设置 TLS 版本
     */
    it('testBuilderCleartextCannotSetTlsVersions', 0, async (done: Function) => {
      try {
        new ConnectionSpec.Builder(false)
          .tlsVersions([TlsVersion.TLS_1_3])
          .build()
        expect(false).assertEqual(true) // 不应该到达这里
      } catch (e) {
        // 预期会抛出错误
        expect(e.message).assertContain('no TLS versions for cleartext connections')
      }
      done()
    })

    /**
     * 测试 Builder 验证 - 密码套件不能为空
     */
    it('testBuilderCipherSuitesCannotBeEmpty', 0, async (done: Function) => {
      try {
        new ConnectionSpec.Builder(true)
          .cipherSuites([])
          .build()
        expect(false).assertEqual(true) // 不应该到达这里
      } catch (e) {
        // 预期会抛出错误
        expect(e.message).assertContain('At least one cipher suite is required')
      }
      done()
    })

    /**
     * 测试 Builder 验证 - TLS 版本不能为空
     */
    it('testBuilderTlsVersionsCannotBeEmpty', 0, async (done: Function) => {
      try {
        new ConnectionSpec.Builder(true)
          .tlsVersions([])
          .build()
        expect(false).assertEqual(true) // 不应该到达这里
      } catch (e) {
        // 预期会抛出错误
        expect(e.message).assertContain('At least one TLS version is required')
      }
      done()
    })

  })
}
