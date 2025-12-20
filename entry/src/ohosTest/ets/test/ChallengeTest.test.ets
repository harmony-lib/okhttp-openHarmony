
import { describe, it, expect } from '@ohos/hypium'
import { Challenge, Charset } from '@harmony-lib/okhttp'

export default function ChallengeTest() {
  describe('ChallengeTest', () => {
    /**
     * 测试基本构造函数
     */
    it('testBasicConstructor', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'myRealm')
      authParams.set('charset', 'UTF-8')
      
      const challenge = new Challenge('Basic', authParams)
      
      expect(challenge.scheme).assertEqual('Basic')
      expect(challenge.realm).assertEqual('myRealm')
      expect(challenge.authParams.get('realm')).assertEqual('myRealm')
      expect(challenge.authParams.get('charset')).assertEqual('UTF-8')
      done()
    })

    /**
     * 测试便捷构造方法withRealm
     */
    it('testWithRealmStaticMethod', 0, async (done: Function) => {
      const challenge = Challenge.withRealm('Digest', 'testRealm')
      
      expect(challenge.scheme).assertEqual('Digest')
      expect(challenge.realm).assertEqual('testRealm')
      expect(challenge.authParams.size).assertEqual(1)
      done()
    })

    /**
     * 测试authParams键名小写转换
     */
    it('testAuthParamsKeysToLowercase', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('REALM', 'myRealm')
      authParams.set('Charset', 'UTF-8')
      authParams.set('Domain', 'example.com')
      
      const challenge = new Challenge('Basic', authParams)
      
      // 验证所有键名都被转换为小写
      expect(challenge.authParams.get('realm')).assertEqual('myRealm')
      expect(challenge.authParams.get('charset')).assertEqual('UTF-8')
      expect(challenge.authParams.get('domain')).assertEqual('example.com')
      // 原始大小写键名应该不存在
      expect(challenge.authParams.get('REALM')).assertEqual(undefined)
      done()
    })

    /**
     * 测试realm getter
     */
    it('testRealmGetter', 0, async (done: Function) => {
      const authParams1 = new Map<string | null, string>()
      authParams1.set('realm', 'testRealm')
      const challenge1 = new Challenge('Basic', authParams1)
      expect(challenge1.realm).assertEqual('testRealm')
      
      // 测试没有realm的情况
      const authParams2 = new Map<string | null, string>()
      authParams2.set('nonce', '12345')
      const challenge2 = new Challenge('Digest', authParams2)
      expect(challenge2.realm).assertEqual(undefined)
      done()
    })

    /**
     * 测试charset getter - 默认ISO_8859_1
     */
    it('testCharsetGetterDefault', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      
      const challenge = new Challenge('Basic', authParams)
      const charset = challenge.charset
      
      expect(charset.name()).assertEqual('iso-8859-1')
      done()
    })

    /**
     * 测试charset getter - 指定编码
     */
    it('testCharsetGetterSpecified', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      authParams.set('charset', 'UTF-8')
      
      const challenge = new Challenge('Basic', authParams)
      const charset = challenge.charset
      
      expect(charset.name()).assertEqual('UTF-8')
      done()
    })

    /**
     * 测试charset getter - 无效编码回退到ISO_8859_1
     */
    it('testCharsetGetterInvalidFallback', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      authParams.set('charset', 'INVALID_CHARSET')
      
      const challenge = new Challenge('Basic', authParams)
      const charset = challenge.charset
      
      // 应该回退到默认的ISO_8859_1
      expect(charset.name()).assertEqual('iso-8859-1')
      done()
    })

    /**
     * 测试withCharset方法
     */
    it('testWithCharsetMethod', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      
      const challenge1 = new Challenge('Basic', authParams)
      const utf8Charset = Charset.forName('UTF-8')
      const challenge2 = challenge1.withCharset(utf8Charset)
      
      // 验证新challenge有正确的charset
      expect(challenge2.charset.name()).assertEqual('UTF-8')
      expect(challenge2.scheme).assertEqual('Basic')
      expect(challenge2.realm).assertEqual('testRealm')
      
      // 验证原challenge没有被修改
      expect(challenge1.charset.name()).assertEqual('iso-8859-1')
      done()
    })

    /**
     * 测试withCharset不影响原对象
     */
    it('testWithCharsetImmutability', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'myRealm')
      authParams.set('nonce', '12345')
      
      const challenge1 = new Challenge('Digest', authParams)
      const challenge2 = challenge1.withCharset(Charset.forName('UTF-8'))
      
      // 原challenge的authParams不应该有charset
      expect(challenge1.authParams.get('charset')).assertEqual(undefined)
      // 新challenge应该有charset
      expect(challenge2.authParams.get('charset')).assertEqual('UTF-8')
      // 其他参数应该被复制
      expect(challenge2.authParams.get('realm')).assertEqual('myRealm')
      expect(challenge2.authParams.get('nonce')).assertEqual('12345')
      done()
    })

    /**
     * 测试equals方法 - 相等
     */
    it('testEqualsTrue', 0, async (done: Function) => {
      const authParams1 = new Map<string | null, string>()
      authParams1.set('realm', 'testRealm')
      const challenge1 = new Challenge('Basic', authParams1)
      
      const authParams2 = new Map<string | null, string>()
      authParams2.set('realm', 'testRealm')
      const challenge2 = new Challenge('Basic', authParams2)
      
      expect(challenge1.equals(challenge2)).assertTrue()
      done()
    })

    /**
     * 测试equals方法 - scheme不同
     */
    it('testEqualsFalseDifferentScheme', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      
      const challenge1 = new Challenge('Basic', authParams)
      const challenge2 = new Challenge('Digest', authParams)
      
      expect(challenge1.equals(challenge2)).assertFalse()
      done()
    })

    /**
     * 测试equals方法 - authParams不同
     */
    it('testEqualsFalseDifferentAuthParams', 0, async (done: Function) => {
      const authParams1 = new Map<string | null, string>()
      authParams1.set('realm', 'realm1')
      const challenge1 = new Challenge('Basic', authParams1)
      
      const authParams2 = new Map<string | null, string>()
      authParams2.set('realm', 'realm2')
      const challenge2 = new Challenge('Basic', authParams2)
      
      expect(challenge1.equals(challenge2)).assertFalse()
      done()
    })

    /**
     * 测试equals方法 - 与null比较
     */
    it('testEqualsWithNull', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      const challenge = new Challenge('Basic', authParams)
      
      expect(challenge.equals(null)).assertFalse()
      expect(challenge.equals(undefined)).assertFalse()
      done()
    })

    /**
     * 测试equals方法 - 与非Challenge对象比较
     */
    it('testEqualsWithNonChallengeObject', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      const challenge = new Challenge('Basic', authParams)
      
      expect(challenge.equals('string')).assertFalse()
      expect(challenge.equals(123)).assertFalse()
      expect(challenge.equals(null)).assertFalse()
      done()
    })


    /**
     * 测试toString方法
     */
    it('testToString', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'testRealm')
      authParams.set('charset', 'UTF-8')
      
      const challenge = new Challenge('Basic', authParams)
      const str = challenge.toString()
      
      expect(str).assertContain('Basic')
      expect(str).assertContain('authParams')
      done()
    })

    /**
     * 测试空的authParams
     */
    it('testEmptyAuthParams', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      const challenge = new Challenge('Bearer', authParams)
      
      expect(challenge.scheme).assertEqual('Bearer')
      expect(challenge.realm).assertEqual(undefined)
      expect(challenge.authParams.size).assertEqual(0)
      done()
    })

    /**
     * 测试多个authParams
     */
    it('testMultipleAuthParams', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set('realm', 'myRealm')
      authParams.set('nonce', 'abc123')
      authParams.set('algorithm', 'MD5')
      authParams.set('qop', 'auth')
      
      const challenge = new Challenge('Digest', authParams)
      
      expect(challenge.authParams.get('realm')).assertEqual('myRealm')
      expect(challenge.authParams.get('nonce')).assertEqual('abc123')
      expect(challenge.authParams.get('algorithm')).assertEqual('MD5')
      expect(challenge.authParams.get('qop')).assertEqual('auth')
      expect(challenge.authParams.size).assertEqual(4)
      done()
    })

    /**
     * 测试null key在authParams中
     */
    it('testNullKeyInAuthParams', 0, async (done: Function) => {
      const authParams = new Map<string | null, string>()
      authParams.set(null, 'nullValue')
      authParams.set('realm', 'testRealm')
      
      const challenge = new Challenge('Basic', authParams)
      
      expect(challenge.authParams.get(null)).assertEqual('nullValue')
      expect(challenge.authParams.get('realm')).assertEqual('testRealm')
      done()
    })
  })
}
