
import { describe, it, expect } from '@ohos/hypium'
import { CipherSuite } from '@harmony-lib/okhttp'

export default function CipherSuiteTest() {
  describe('CipherSuiteTest', () => {
    /**
     * 测试预定义的cipher suite常量
     */
    it('testPredefinedCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_RSA_WITH_AES_128_CBC_SHA.javaName).assertEqual('TLS_RSA_WITH_AES_128_CBC_SHA')
      expect(CipherSuite.TLS_RSA_WITH_AES_256_CBC_SHA.javaName).assertEqual('TLS_RSA_WITH_AES_256_CBC_SHA')
      expect(CipherSuite.TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256.javaName).assertEqual('TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256')
      expect(CipherSuite.TLS_AES_128_GCM_SHA256.javaName).assertEqual('TLS_AES_128_GCM_SHA256')
      done()
    })

    /**
     * 测试forJavaName - TLS前缀
     */
    it('testForJavaNameTLS', 0, async (done: Function) => {
      const suite = CipherSuite.forJavaName('TLS_RSA_WITH_AES_128_CBC_SHA')
      expect(suite.javaName).assertEqual('TLS_RSA_WITH_AES_128_CBC_SHA')
      done()
    })

    /**
     * 测试forJavaName - SSL前缀
     */
    it('testForJavaNameSSL', 0, async (done: Function) => {
      const suite = CipherSuite.forJavaName('SSL_RSA_WITH_NULL_MD5')
      expect(suite.javaName).assertEqual('SSL_RSA_WITH_NULL_MD5')
      done()
    })

    /**
     * 测试forJavaName - 自定义名称
     */
    it('testForJavaNameCustom', 0, async (done: Function) => {
      const suite = CipherSuite.forJavaName('CUSTOM_CIPHER_SUITE')
      expect(suite.javaName).assertEqual('CUSTOM_CIPHER_SUITE')
      done()
    })

    /**
     * 测试forJavaName - 缓存机制
     */
    it('testForJavaNameCaching', 0, async (done: Function) => {
      const suite1 = CipherSuite.forJavaName('TLS_TEST_CIPHER')
      const suite2 = CipherSuite.forJavaName('TLS_TEST_CIPHER')
      
      // 应该返回同一个对象实例（缓存）
      expect(suite1 === suite2).assertTrue()
      expect(suite1.javaName).assertEqual('TLS_TEST_CIPHER')
      done()
    })

    /**
     * 测试forJavaName - SSL/TLS别名
     */
    it('testForJavaNameAlias', 0, async (done: Function) => {
      // 创建一个TLS前缀的suite
      const tlsSuite = CipherSuite.forJavaName('TLS_RSA_WITH_NULL_SHA')
      
      // 使用SSL前缀访问应该得到相同的suite
      const sslSuite = CipherSuite.forJavaName('SSL_RSA_WITH_NULL_SHA')
      
      expect(tlsSuite.javaName).assertEqual('SSL_RSA_WITH_NULL_SHA')
      expect(sslSuite.javaName).assertEqual('SSL_RSA_WITH_NULL_SHA')
      done()
    })

    /**
     * 测试toString方法
     */
    it('testToString', 0, async (done: Function) => {
      const suite = CipherSuite.TLS_RSA_WITH_AES_128_CBC_SHA
      expect(suite.toString()).assertEqual('TLS_RSA_WITH_AES_128_CBC_SHA')
      done()
    })

    /**
     * 测试ORDER_BY_NAME比较器 - 相等
     */
    it('testOrderByNameEqual', 0, async (done: Function) => {
      const result = CipherSuite.ORDER_BY_NAME('TLS_RSA_WITH_AES_128_CBC_SHA', 'TLS_RSA_WITH_AES_128_CBC_SHA')
      expect(result).assertEqual(0)
      done()
    })

    /**
     * 测试ORDER_BY_NAME比较器 - 第一个小于第二个
     */
    it('testOrderByNameLessThan', 0, async (done: Function) => {
      const result = CipherSuite.ORDER_BY_NAME('TLS_AES_128_CBC_SHA', 'TLS_RSA_WITH_AES_128_CBC_SHA')
      expect(result < 0).assertTrue()
      done()
    })

    /**
     * 测试ORDER_BY_NAME比较器 - 第一个大于第二个
     */
    it('testOrderByNameGreaterThan', 0, async (done: Function) => {
      const result = CipherSuite.ORDER_BY_NAME('TLS_RSA_WITH_AES_256_CBC_SHA', 'TLS_RSA_WITH_AES_128_CBC_SHA')
      expect(result > 0).assertTrue()
      done()
    })

    /**
     * 测试ORDER_BY_NAME比较器 - 忽略TLS/SSL前缀
     */
    it('testOrderByNameIgnorePrefix', 0, async (done: Function) => {
      // TLS_和SSL_前缀应该被忽略，只比较第4个字符后的内容
      const result1 = CipherSuite.ORDER_BY_NAME('TLS_RSA_WITH_NULL_SHA', 'SSL_RSA_WITH_NULL_SHA')
      expect(result1).assertEqual(0)
      
      const result2 = CipherSuite.ORDER_BY_NAME('SSL_RSA_WITH_NULL_MD5', 'TLS_RSA_WITH_NULL_MD5')
      expect(result2).assertEqual(0)
      done()
    })

    /**
     * 测试ORDER_BY_NAME比较器 - 不同长度
     */
    it('testOrderByNameDifferentLength', 0, async (done: Function) => {
      const result = CipherSuite.ORDER_BY_NAME('TLS_AES_128_GCM_SHA256', 'TLS_AES_128_GCM_SHA256_EXTRA')
      expect(result < 0).assertTrue()
      done()
    })

    /**
     * 测试TLS 1.3 cipher suites
     */
    it('testTLS13CipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_AES_128_GCM_SHA256.javaName).assertEqual('TLS_AES_128_GCM_SHA256')
      expect(CipherSuite.TLS_AES_256_GCM_SHA384.javaName).assertEqual('TLS_AES_256_GCM_SHA384')
      expect(CipherSuite.TLS_CHACHA20_POLY1305_SHA256.javaName).assertEqual('TLS_CHACHA20_POLY1305_SHA256')
      expect(CipherSuite.TLS_AES_128_CCM_SHA256.javaName).assertEqual('TLS_AES_128_CCM_SHA256')
      expect(CipherSuite.TLS_AES_128_CCM_8_SHA256.javaName).assertEqual('TLS_AES_128_CCM_8_SHA256')
      done()
    })

    /**
     * 测试ECDHE cipher suites
     */
    it('testECDHECipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA.javaName).assertEqual('TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA')
      expect(CipherSuite.TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA.javaName).assertEqual('TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA')
      expect(CipherSuite.TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256.javaName).assertEqual('TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256')
      done()
    })

    /**
     * 测试ChaCha20 cipher suites
     */
    it('testChaCha20CipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256.javaName).assertEqual('TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256')
      expect(CipherSuite.TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256.javaName).assertEqual('TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256')
      expect(CipherSuite.TLS_DHE_RSA_WITH_CHACHA20_POLY1305_SHA256.javaName).assertEqual('TLS_DHE_RSA_WITH_CHACHA20_POLY1305_SHA256')
      done()
    })

    /**
     * 测试弱cipher suites（已弃用但仍支持）
     */
    it('testWeakCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_RSA_WITH_NULL_MD5.javaName).assertEqual('SSL_RSA_WITH_NULL_MD5')
      expect(CipherSuite.TLS_RSA_WITH_NULL_SHA.javaName).assertEqual('SSL_RSA_WITH_NULL_SHA')
      expect(CipherSuite.TLS_RSA_WITH_RC4_128_MD5.javaName).assertEqual('SSL_RSA_WITH_RC4_128_MD5')
      done()
    })

    /**
     * 测试3DES cipher suites
     */
    it('test3DESCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_RSA_WITH_3DES_EDE_CBC_SHA.javaName).assertEqual('SSL_RSA_WITH_3DES_EDE_CBC_SHA')
      expect(CipherSuite.TLS_ECDHE_RSA_WITH_3DES_EDE_CBC_SHA.javaName).assertEqual('TLS_ECDHE_RSA_WITH_3DES_EDE_CBC_SHA')
      done()
    })

    /**
     * 测试PSK cipher suites
     */
    it('testPSKCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_PSK_WITH_AES_128_CBC_SHA.javaName).assertEqual('TLS_PSK_WITH_AES_128_CBC_SHA')
      expect(CipherSuite.TLS_PSK_WITH_AES_256_CBC_SHA.javaName).assertEqual('TLS_PSK_WITH_AES_256_CBC_SHA')
      expect(CipherSuite.TLS_ECDHE_PSK_WITH_AES_128_CBC_SHA.javaName).assertEqual('TLS_ECDHE_PSK_WITH_AES_128_CBC_SHA')
      done()
    })

    /**
     * 测试GCM cipher suites
     */
    it('testGCMCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_RSA_WITH_AES_128_GCM_SHA256.javaName).assertEqual('TLS_RSA_WITH_AES_128_GCM_SHA256')
      expect(CipherSuite.TLS_RSA_WITH_AES_256_GCM_SHA384.javaName).assertEqual('TLS_RSA_WITH_AES_256_GCM_SHA384')
      expect(CipherSuite.TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256.javaName).assertEqual('TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256')
      done()
    })

    /**
     * 测试fallback cipher suites
     */
    it('testFallbackCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_EMPTY_RENEGOTIATION_INFO_SCSV.javaName).assertEqual('TLS_EMPTY_RENEGOTIATION_INFO_SCSV')
      expect(CipherSuite.TLS_FALLBACK_SCSV.javaName).assertEqual('TLS_FALLBACK_SCSV')
      done()
    })

    /**
     * 测试forJavaName创建多个不同的cipher suites
     */
    it('testForJavaNameMultiple', 0, async (done: Function) => {
      const suite1 = CipherSuite.forJavaName('TLS_CIPHER_1')
      const suite2 = CipherSuite.forJavaName('TLS_CIPHER_2')
      const suite3 = CipherSuite.forJavaName('TLS_CIPHER_3')
      
      expect(suite1.javaName).assertEqual('TLS_CIPHER_1')
      expect(suite2.javaName).assertEqual('TLS_CIPHER_2')
      expect(suite3.javaName).assertEqual('TLS_CIPHER_3')
      
      // 确保它们是不同的对象
      expect(suite1 !== suite2).assertTrue()
      expect(suite2 !== suite3).assertTrue()
      done()
    })

    /**
     * 测试Camellia cipher suites
     */
    it('testCamelliaCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_RSA_WITH_CAMELLIA_128_CBC_SHA.javaName).assertEqual('TLS_RSA_WITH_CAMELLIA_128_CBC_SHA')
      expect(CipherSuite.TLS_RSA_WITH_CAMELLIA_256_CBC_SHA.javaName).assertEqual('TLS_RSA_WITH_CAMELLIA_256_CBC_SHA')
      expect(CipherSuite.TLS_DHE_RSA_WITH_CAMELLIA_128_CBC_SHA.javaName).assertEqual('TLS_DHE_RSA_WITH_CAMELLIA_128_CBC_SHA')
      done()
    })

    /**
     * 测试DH anon cipher suites
     */
    it('testDHAnonCipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_DH_anon_WITH_AES_128_CBC_SHA.javaName).assertEqual('TLS_DH_anon_WITH_AES_128_CBC_SHA')
      expect(CipherSuite.TLS_DH_anon_WITH_AES_256_CBC_SHA.javaName).assertEqual('TLS_DH_anon_WITH_AES_256_CBC_SHA')
      expect(CipherSuite.TLS_DH_anon_WITH_AES_128_GCM_SHA256.javaName).assertEqual('TLS_DH_anon_WITH_AES_128_GCM_SHA256')
      done()
    })

    /**
     * 测试ORDER_BY_NAME排序功能
     */
    it('testOrderByNameSorting', 0, async (done: Function) => {
      const suites = [
        'TLS_RSA_WITH_AES_256_CBC_SHA',
        'TLS_RSA_WITH_AES_128_CBC_SHA',
        'TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256',
        'TLS_AES_128_GCM_SHA256'
      ]
      
      const sorted = suites.sort(CipherSuite.ORDER_BY_NAME)
      
      // 验证排序后的顺序
      expect(sorted.length).assertEqual(4)
      expect(sorted[0]).assertEqual('TLS_AES_128_GCM_SHA256')
      done()
    })

    /**
     * 测试SHA256 cipher suites
     */
    it('testSHA256CipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_RSA_WITH_NULL_SHA256.javaName).assertEqual('TLS_RSA_WITH_NULL_SHA256')
      expect(CipherSuite.TLS_RSA_WITH_AES_128_CBC_SHA256.javaName).assertEqual('TLS_RSA_WITH_AES_128_CBC_SHA256')
      expect(CipherSuite.TLS_RSA_WITH_AES_256_CBC_SHA256.javaName).assertEqual('TLS_RSA_WITH_AES_256_CBC_SHA256')
      done()
    })

    /**
     * 测试DHE cipher suites
     */
    it('testDHECipherSuites', 0, async (done: Function) => {
      expect(CipherSuite.TLS_DHE_RSA_WITH_AES_128_CBC_SHA.javaName).assertEqual('TLS_DHE_RSA_WITH_AES_128_CBC_SHA')
      expect(CipherSuite.TLS_DHE_RSA_WITH_AES_256_CBC_SHA.javaName).assertEqual('TLS_DHE_RSA_WITH_AES_256_CBC_SHA')
      expect(CipherSuite.TLS_DHE_DSS_WITH_AES_128_CBC_SHA.javaName).assertEqual('TLS_DHE_DSS_WITH_AES_128_CBC_SHA')
      done()
    })
  })
}
