
import { describe, it, expect } from '@ohos/hypium'
import { CacheControl, Headers, TimeUnit } from '@harmony-lib/okhttp'

export default function CacheControlTest() {
  describe('CacheControlTest', () => {

    // ========== Builder 基础功能测试 ==========

    it('testBuilderDefaultValues', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder().build()
      expect(cacheControl.noCache).assertFalse()
      expect(cacheControl.noStore).assertFalse()
      expect(cacheControl.maxAgeSeconds).assertEqual(-1)
      expect(cacheControl.maxStaleSeconds).assertEqual(-1)
      expect(cacheControl.minFreshSeconds).assertEqual(-1)
      expect(cacheControl.onlyIfCached).assertFalse()
      expect(cacheControl.noTransform).assertFalse()
      expect(cacheControl.immutable).assertFalse()
      done()
    })

    it('testBuilderNoCache', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noCache()
        .build()
      expect(cacheControl.noCache).assertTrue()
      done()
    })

    it('testBuilderNoStore', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noStore()
        .build()
      expect(cacheControl.noStore).assertTrue()
      done()
    })

    it('testBuilderMaxAge', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .maxAge(60, TimeUnit.SECONDS)
        .build()
      expect(cacheControl.maxAgeSeconds).assertEqual(60)
      done()
    })

    it('testBuilderMaxAgeMinutes', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .maxAge(5, TimeUnit.MINUTES)
        .build()
      expect(cacheControl.maxAgeSeconds).assertEqual(300)
      done()
    })

    it('testBuilderMaxAgeHours', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .maxAge(2, TimeUnit.HOURS)
        .build()
      expect(cacheControl.maxAgeSeconds).assertEqual(7200)
      done()
    })

    it('testBuilderMaxAgeDays', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .maxAge(1, TimeUnit.DAYS)
        .build()
      expect(cacheControl.maxAgeSeconds).assertEqual(86400)
      done()
    })

    it('testBuilderMaxStale', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .maxStale(120, TimeUnit.SECONDS)
        .build()
      expect(cacheControl.maxStaleSeconds).assertEqual(120)
      done()
    })

    it('testBuilderMinFresh', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .minFresh(30, TimeUnit.SECONDS)
        .build()
      expect(cacheControl.minFreshSeconds).assertEqual(30)
      done()
    })

    it('testBuilderOnlyIfCached', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .onlyIfCached()
        .build()
      expect(cacheControl.onlyIfCached).assertTrue()
      done()
    })

    it('testBuilderNoTransform', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noTransform()
        .build()
      expect(cacheControl.noTransform).assertTrue()
      done()
    })

    it('testBuilderImmutable', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .immutable()
        .build()
      expect(cacheControl.immutable).assertTrue()
      done()
    })

    it('testBuilderChaining', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noCache()
        .noStore()
        .maxAge(60, TimeUnit.SECONDS)
        .maxStale(30, TimeUnit.SECONDS)
        .minFresh(10, TimeUnit.SECONDS)
        .onlyIfCached()
        .noTransform()
        .immutable()
        .build()
      
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.noStore).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(60)
      expect(cacheControl.maxStaleSeconds).assertEqual(30)
      expect(cacheControl.minFreshSeconds).assertEqual(10)
      expect(cacheControl.onlyIfCached).assertTrue()
      expect(cacheControl.noTransform).assertTrue()
      expect(cacheControl.immutable).assertTrue()
      done()
    })

    // ========== Builder 参数校验测试 ==========

    it('testBuilderMaxAgeNegative', 0, async (done: Function) => {
      try {
        new CacheControl.Builder().maxAge(-1, TimeUnit.SECONDS)
        expect(false).assertTrue() // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('maxAge < 0')
      }
      done()
    })

    it('testBuilderMaxStaleNegative', 0, async (done: Function) => {
      try {
        new CacheControl.Builder().maxStale(-1, TimeUnit.SECONDS)
        expect(false).assertTrue()
      } catch (e) {
        expect((e as Error).message).assertContain('maxStale < 0')
      }
      done()
    })

    it('testBuilderMinFreshNegative', 0, async (done: Function) => {
      try {
        new CacheControl.Builder().minFresh(-1, TimeUnit.SECONDS)
        expect(false).assertTrue()
      } catch (e) {
        expect((e as Error).message).assertContain('minFresh < 0')
      }
      done()
    })

    // ========== Builder clampToInt 测试 ==========

    it('testBuilderMaxAgeClamp', 0, async (done: Function) => {
      // 使用一个非常大的值测试 clampToInt
      const cacheControl = new CacheControl.Builder()
        .maxAge(Number.MAX_SAFE_INTEGER, TimeUnit.SECONDS)
        .build()
      // 应该被限制在 Integer.MAX_VALUE (2147483647)
      expect(cacheControl.maxAgeSeconds).assertEqual(2147483647)
      done()
    })

    // ========== 静态常量测试 ==========

    it('testForceNetwork', 0, async (done: Function) => {
      const forceNetwork = CacheControl.FORCE_NETWORK
      expect(forceNetwork.noCache).assertTrue()
      expect(forceNetwork.noStore).assertFalse()
      done()
    })

    it('testForceCache', 0, async (done: Function) => {
      const forceCache = CacheControl.FORCE_CACHE
      expect(forceCache.onlyIfCached).assertTrue()
      expect(forceCache.maxStaleSeconds).assertEqual(2147483647)
      done()
    })

    // ========== parse 方法测试 ==========

    it('testParseEmpty', 0, async (done: Function) => {
      const headers = new Headers.Builder().build()
      const cacheControl = CacheControl.parse(headers)
      
      expect(cacheControl.noCache).assertFalse()
      expect(cacheControl.noStore).assertFalse()
      expect(cacheControl.maxAgeSeconds).assertEqual(-1)
      done()
    })

    it('testParseNoCache', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'no-cache')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noCache).assertTrue()
      done()
    })

    it('testParseNoStore', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'no-store')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noStore).assertTrue()
      done()
    })

    it('testParseMaxAge', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'max-age=300')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.maxAgeSeconds).assertEqual(300)
      done()
    })

    it('testParseSMaxAge', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 's-maxage=600')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.sMaxAgeSeconds).assertEqual(600)
      done()
    })

    it('testParsePrivate', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'private')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.isPrivate).assertTrue()
      done()
    })

    it('testParsePublic', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'public')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.isPublic).assertTrue()
      done()
    })

    it('testParseMustRevalidate', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'must-revalidate')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.mustRevalidate).assertTrue()
      done()
    })

    it('testParseMaxStale', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'max-stale=60')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.maxStaleSeconds).assertEqual(60)
      done()
    })

    it('testParseMaxStaleWithoutValue', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'max-stale')
      const cacheControl = CacheControl.parse(headers)
      // max-stale 没有值时应该使用 INT_MAX_VALUE
      expect(cacheControl.maxStaleSeconds).assertEqual(2147483647)
      done()
    })

    it('testParseMinFresh', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'min-fresh=120')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.minFreshSeconds).assertEqual(120)
      done()
    })

    it('testParseOnlyIfCached', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'only-if-cached')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.onlyIfCached).assertTrue()
      done()
    })

    it('testParseNoTransform', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'no-transform')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noTransform).assertTrue()
      done()
    })

    it('testParseImmutable', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'immutable')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.immutable).assertTrue()
      done()
    })

    it('testParseMultipleDirectives', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'no-cache, no-store, max-age=0')
      const cacheControl = CacheControl.parse(headers)
      
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.noStore).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(0)
      done()
    })

    it('testParseComplexHeader', 0, async (done: Function) => {
      const headers = Headers.headersOf(
        'Cache-Control', 
        'public, max-age=3600, s-maxage=7200, must-revalidate'
      )
      const cacheControl = CacheControl.parse(headers)
      
      expect(cacheControl.isPublic).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(3600)
      expect(cacheControl.sMaxAgeSeconds).assertEqual(7200)
      expect(cacheControl.mustRevalidate).assertTrue()
      done()
    })

    // ========== parse 大小写不敏感测试 ==========

    it('testParseCaseInsensitiveDirective', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'NO-CACHE')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noCache).assertTrue()
      done()
    })

    it('testParseMixedCaseDirective', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'No-Store, Max-Age=100')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noStore).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(100)
      done()
    })

    it('testParseCaseInsensitiveHeaderName', 0, async (done: Function) => {
      const headers = Headers.headersOf('cache-control', 'no-cache')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noCache).assertTrue()
      done()
    })

    // ========== parse 引号值测试 ==========

    it('testParseQuotedValue', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'max-age="300"')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.maxAgeSeconds).assertEqual(300)
      done()
    })

    // ========== parse Pragma 头测试 ==========

    it('testParsePragma', 0, async (done: Function) => {
      const headers = Headers.headersOf('Pragma', 'no-cache')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noCache).assertTrue()
      done()
    })

    it('testParseCacheControlAndPragma', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Cache-Control', 'max-age=300')
        .add('Pragma', 'no-cache')
        .build()
      const cacheControl = CacheControl.parse(headers)
      
      // Pragma 也会被解析
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(300)
      done()
    })

    // ========== parse 多个 Cache-Control 头测试 ==========

    it('testParseMultipleCacheControlHeaders', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Cache-Control', 'no-cache')
        .add('Cache-Control', 'max-age=300')
        .build()
      const cacheControl = CacheControl.parse(headers)
      
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(300)
      done()
    })

    // ========== parse 无效值测试 ==========

    it('testParseInvalidMaxAge', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'max-age=abc')
      const cacheControl = CacheControl.parse(headers)
      // 无效值应该使用默认值 -1
      expect(cacheControl.maxAgeSeconds).assertEqual(-1)
      done()
    })

    it('testParseNegativeMaxAge', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'max-age=-100')
      const cacheControl = CacheControl.parse(headers)
      // 负数应该使用默认值 -1
      expect(cacheControl.maxAgeSeconds).assertEqual(-1)
      done()
    })

    // ========== toString 方法测试 ==========

    it('testToStringEmpty', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder().build()
      expect(cacheControl.toString()).assertEqual('')
      done()
    })

    it('testToStringNoCache', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noCache()
        .build()
      expect(cacheControl.toString()).assertEqual('no-cache')
      done()
    })

    it('testToStringNoStore', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noStore()
        .build()
      expect(cacheControl.toString()).assertEqual('no-store')
      done()
    })

    it('testToStringMaxAge', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .maxAge(300, TimeUnit.SECONDS)
        .build()
      expect(cacheControl.toString()).assertEqual('max-age=300')
      done()
    })

    it('testToStringMultipleDirectives', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noCache()
        .noStore()
        .maxAge(0, TimeUnit.SECONDS)
        .build()
      const result = cacheControl.toString()
      expect(result).assertContain('no-cache')
      expect(result).assertContain('no-store')
      expect(result).assertContain('max-age=0')
      done()
    })

    it('testToStringAllDirectives', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noCache()
        .noStore()
        .maxAge(60, TimeUnit.SECONDS)
        .maxStale(30, TimeUnit.SECONDS)
        .minFresh(10, TimeUnit.SECONDS)
        .onlyIfCached()
        .noTransform()
        .immutable()
        .build()
      
      const result = cacheControl.toString()
      expect(result).assertContain('no-cache')
      expect(result).assertContain('no-store')
      expect(result).assertContain('max-age=60')
      expect(result).assertContain('max-stale=30')
      expect(result).assertContain('min-fresh=10')
      expect(result).assertContain('only-if-cached')
      expect(result).assertContain('no-transform')
      expect(result).assertContain('immutable')
      done()
    })

    it('testToStringCaching', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noCache()
        .build()
      
      // 调用两次，确保缓存工作正常
      const first = cacheControl.toString()
      const second = cacheControl.toString()
      expect(first).assertEqual(second)
      expect(first).assertEqual('no-cache')
      done()
    })

    // ========== parse 后 toString 往返测试 ==========

    it('testParseAndToStringRoundTrip', 0, async (done: Function) => {
      const original = 'no-cache, no-store, max-age=300'
      const headers = Headers.headersOf('Cache-Control', original)
      const cacheControl = CacheControl.parse(headers)
      const result = cacheControl.toString()
      
      // 验证解析后的值正确
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.noStore).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(300)
      
      // toString 结果应该包含所有指令
      expect(result).assertContain('no-cache')
      expect(result).assertContain('no-store')
      expect(result).assertContain('max-age=300')
      done()
    })

    // ========== 边界情况测试 ==========

    it('testParseWithSpaces', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', '  no-cache  ,  max-age = 300  ')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(300)
      done()
    })

    it('testParseWithSemicolon', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'no-cache; no-store')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.noStore).assertTrue()
      done()
    })

    it('testParseUnknownDirective', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'unknown-directive, max-age=100')
      const cacheControl = CacheControl.parse(headers)
      // 未知指令应该被忽略
      expect(cacheControl.maxAgeSeconds).assertEqual(100)
      done()
    })

    it('testMaxAgeZero', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'max-age=0')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.maxAgeSeconds).assertEqual(0)
      done()
    })

    // ========== 常见服务器响应测试 ==========

    it('testParseTypicalServerResponse', 0, async (done: Function) => {
      // 模拟常见的服务器响应
      const headers = Headers.headersOf(
        'Cache-Control', 
        'private, max-age=0, no-cache, no-store, must-revalidate'
      )
      const cacheControl = CacheControl.parse(headers)
      
      expect(cacheControl.isPrivate).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(0)
      expect(cacheControl.noCache).assertTrue()
      expect(cacheControl.noStore).assertTrue()
      expect(cacheControl.mustRevalidate).assertTrue()
      done()
    })

    it('testParseCdnResponse', 0, async (done: Function) => {
      // 模拟 CDN 响应
      const headers = Headers.headersOf(
        'Cache-Control', 
        'public, max-age=31536000, immutable'
      )
      const cacheControl = CacheControl.parse(headers)
      
      expect(cacheControl.isPublic).assertTrue()
      expect(cacheControl.maxAgeSeconds).assertEqual(31536000)
      expect(cacheControl.immutable).assertTrue()
      done()
    })

    // ========== sMaxAgeSeconds 属性测试 ==========

    it('testSMaxAgeDefaultValue', 0, async (done: Function) => {
      // Builder 创建的 CacheControl sMaxAgeSeconds 默认为 -1
      const cacheControl = new CacheControl.Builder().build()
      expect(cacheControl.sMaxAgeSeconds).assertEqual(-1)
      done()
    })

    it('testSMaxAgeParsed', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 's-maxage=3600')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.sMaxAgeSeconds).assertEqual(3600)
      done()
    })

    // ========== isPrivate/isPublic 属性测试 ==========

    it('testPrivateAndPublicMutuallyExclusive', 0, async (done: Function) => {
      // Builder 创建的 CacheControl 默认 isPrivate 和 isPublic 都为 false
      const cacheControl = new CacheControl.Builder().build()
      expect(cacheControl.isPrivate).assertFalse()
      expect(cacheControl.isPublic).assertFalse()
      done()
    })

    it('testPrivateParsed', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'private')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.isPrivate).assertTrue()
      expect(cacheControl.isPublic).assertFalse()
      done()
    })

    it('testPublicParsed', 0, async (done: Function) => {
      const headers = Headers.headersOf('Cache-Control', 'public')
      const cacheControl = CacheControl.parse(headers)
      expect(cacheControl.isPublic).assertTrue()
      expect(cacheControl.isPrivate).assertFalse()
      done()
    })

    // ========== mustRevalidate 属性测试 ==========

    it('testMustRevalidateDefaultValue', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder().build()
      expect(cacheControl.mustRevalidate).assertFalse()
      done()
    })
  })
}

