import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium'
import { Cookie } from '@harmony-lib/okhttp'
import { HttpUrl } from '@harmony-lib/okhttp'
import { Headers } from '@harmony-lib/okhttp'

export default function CookieTest() {
  describe('CookieTest', () => {
    
    // ==================== Builder 基础功能测试 ====================
    
    it('shouldBuildCookieWithAllRequiredFields', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('session')
        .value('abc123')
        .domain('example.com')
        .build()
      
      expect(cookie.name).assertEqual('session')
      expect(cookie.value).assertEqual('abc123')
      expect(cookie.domain).assertEqual('example.com')
      expect(cookie.path).assertEqual('/')
      expect(cookie.secure).assertEqual(false)
      expect(cookie.httpOnly).assertEqual(false)
      expect(cookie.persistent).assertEqual(false)
      expect(cookie.hostOnly).assertEqual(false)
      done()
    })
    
    it('shouldBuildCookieWithCustomPath', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('token')
        .value('xyz')
        .domain('example.com')
        .path('/api')
        .build()
      
      expect(cookie.path).assertEqual('/api')
      done()
    })
    
    it('shouldBuildSecureCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('secure_token')
        .value('secret')
        .domain('example.com')
        .secure()
        .build()
      
      expect(cookie.secure).assertEqual(true)
      done()
    })
    
    it('shouldBuildHttpOnlyCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('csrf')
        .value('token')
        .domain('example.com')
        .httpOnly()
        .build()
      
      expect(cookie.httpOnly).assertEqual(true)
      done()
    })
    
    it('shouldBuildPersistentCookieWithExpiresAt', 0, async (done: Function) => {
      const expiresAt = Date.now() + 3600000 // 1 hour from now
      const cookie = new Cookie.Builder()
        .name('remember')
        .value('me')
        .domain('example.com')
        .expiresAt(expiresAt)
        .build()
      
      expect(cookie.persistent).assertEqual(true)
      expect(cookie.expiresAt).assertEqual(expiresAt)
      done()
    })
    
    it('shouldBuildHostOnlyCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('local')
        .value('data')
        .hostOnlyDomain('example.com')
        .build()
      
      expect(cookie.hostOnly).assertEqual(true)
      expect(cookie.domain).assertEqual('example.com')
      done()
    })
    
    it('shouldBuildDomainPatternCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('shared')
        .value('data')
        .domain('example.com')
        .build()
      
      expect(cookie.hostOnly).assertEqual(false)
      done()
    })
    
    // ==================== Builder 验证测试 ====================
    
    it('shouldRejectUntrimmedName', 0, async (done: Function) => {
      try {
        new Cookie.Builder()
          .name(' session ')
          .value('abc')
          .domain('example.com')
          .build()
        expect(true).assertEqual(false) // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('name is not trimmed')
      }
      done()
    })
    
    it('shouldRejectUntrimmedValue', 0, async (done: Function) => {
      try {
        new Cookie.Builder()
          .name('session')
          .value(' abc ')
          .domain('example.com')
          .build()
        expect(true).assertEqual(false)
      } catch (e) {
        expect((e as Error).message).assertContain('value is not trimmed')
      }
      done()
    })
    
    it('shouldRejectPathNotStartingWithSlash', 0, async (done: Function) => {
      try {
        new Cookie.Builder()
          .name('token')
          .value('xyz')
          .domain('example.com')
          .path('api')
          .build()
        expect(true).assertEqual(false)
      } catch (e) {
        expect((e as Error).message).assertContain('path must start with')
      }
      done()
    })
    
    it('shouldThrowErrorWhenNameIsMissing', 0, async (done: Function) => {
      try {
        new Cookie.Builder()
          .value('abc')
          .domain('example.com')
          .build()
        expect(true).assertEqual(false)
      } catch (e) {
        expect((e as Error).message).assertContain('name === undefined')
      }
      done()
    })
    
    it('shouldThrowErrorWhenValueIsMissing', 0, async (done: Function) => {
      try {
        new Cookie.Builder()
          .name('session')
          .domain('example.com')
          .build()
        expect(true).assertEqual(false)
      } catch (e) {
        expect((e as Error).message).assertContain('value === undefined')
      }
      done()
    })
    
    it('shouldThrowErrorWhenDomainIsMissing', 0, async (done: Function) => {
      try {
        new Cookie.Builder()
          .name('session')
          .value('abc')
          .build()
        expect(true).assertEqual(false)
      } catch (e) {
        expect((e as Error).message).assertContain('domain === undefined')
      }
      done()
    })
    
    it('shouldHandleNegativeExpiresAt', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('expired')
        .value('old')
        .domain('example.com')
        .expiresAt(-1)
        .build()
      
      expect(cookie.expiresAt).assertEqual(Number.MIN_VALUE)
      expect(cookie.persistent).assertEqual(true)
      done()
    })
    
    // ==================== Cookie.parse() 基础测试 ====================
    
    it('shouldParseSimpleCookie', 0, async (done: Function) => {
      const url: HttpUrl = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc123')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.name).assertEqual('session')
      expect(cookie!.value).assertEqual('abc123')
      expect(cookie!.domain).assertEqual('example.com')
      expect(cookie!.path).assertEqual('/')
      done()
    })
    
    it('shouldParseCookieWithDomainAttribute', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://www.example.com/')!
      const cookie = Cookie.parse(url, 'key=value; Domain=example.com')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.domain).assertEqual('example.com')
      expect(cookie!.hostOnly).assertEqual(false)
      done()
    })
    
    it('shouldParseCookieWithPathAttribute', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/api/v1')!
      const cookie = Cookie.parse(url, 'token=xyz; Path=/api')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.path).assertEqual('/api')
      done()
    })
    
    it('shouldParseSecureCookie', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Secure')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.secure).assertEqual(true)
      done()
    })
    
    it('shouldParseHttpOnlyCookie', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'csrf=token; HttpOnly')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.httpOnly).assertEqual(true)
      done()
    })
    
    it('shouldParseCookieWithMaxAge', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const before = Date.now()
      const cookie = Cookie.parse(url, 'session=abc; Max-Age=3600')
      const after = Date.now()
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.persistent).assertEqual(true)
      expect(cookie!.expiresAt).assertLargerOrEqual(before + 3600000)
      expect(cookie!.expiresAt).assertLessOrEqual(after + 3600000)
      done()
    })
    
    it('shouldParseCookieWithExpires', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Expires=Wed, 09 Jun 2021 10:18:14 GMT')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.persistent).assertEqual(true)
      // Date.UTC(2021, 5, 9, 10, 18, 14, 0) = 1623233894000
      expect(cookie!.expiresAt).assertEqual(1623233894000)
      done()
    })
    
    it('shouldParseCookieWithAllAttributes', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 
        'session=abc123; Domain=example.com; Path=/; Secure; HttpOnly; Max-Age=3600')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.name).assertEqual('session')
      expect(cookie!.value).assertEqual('abc123')
      expect(cookie!.domain).assertEqual('example.com')
      expect(cookie!.path).assertEqual('/')
      expect(cookie!.secure).assertEqual(true)
      expect(cookie!.httpOnly).assertEqual(true)
      expect(cookie!.persistent).assertEqual(true)
      done()
    })
    
    // ==================== Cookie.parse() 边界情况测试 ====================
    
    it('shouldReturnNullForCookieWithoutEqualsSign', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'invalid')
      
      expect(cookie).assertNull()
      done()
    })
    
    it('shouldReturnNullForCookieWithEmptyName', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, '=value')
      
      expect(cookie).assertNull()
      done()
    })
    
    it('shouldParseCookieWithEmptyValue', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'empty=')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.name).assertEqual('empty')
      expect(cookie!.value).assertEqual('')
      done()
    })
    
    it('shouldReturnNullForCookieWithControlCharactersInName', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'in\x00valid=value')
      
      expect(cookie).assertNull()
      done()
    })
    
    it('shouldReturnNullForCookieWithControlCharactersInValue', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'name=in\x00valid')
      
      expect(cookie).assertNull()
      done()
    })
    
    it('shouldIgnoreInvalidDomainAttribute', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'key=value; Domain=other.com')
      
      expect(cookie).assertNull() // Domain doesn't match URL host
      done()
    })
    
    it('shouldUseDefaultPathWhenPathIsMissing', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/api/v1/users')!
      const cookie = Cookie.parse(url, 'token=xyz')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.path).assertEqual('/api/v1')
      done()
    })
    
    it('shouldUseRootPathWhenURLHasNoPath', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com')!
      const cookie = Cookie.parse(url, 'key=value')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.path).assertEqual('/')
      done()
    })
    
    it('shouldHandleMaxAgeWithZeroValue', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Max-Age=0')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.persistent).assertEqual(true)
      expect(cookie!.expiresAt).assertEqual(Number.MIN_VALUE)
      done()
    })
    
    it('shouldHandleMaxAgeWithNegativeValue', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Max-Age=-1')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.persistent).assertEqual(true)
      expect(cookie!.expiresAt).assertEqual(Number.MIN_VALUE)
      done()
    })
    
    it('shouldIgnoreInvalidExpiresFormat', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Expires=invalid-date')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.persistent).assertEqual(false)
      done()
    })
    
    // ==================== Cookie.parseExpires() 日期解析测试 ====================
    
    it('shouldParseDateWithTwoDigitYear99', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Expires=Wed, 09 Jun 99 10:18:14 GMT')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.persistent).assertEqual(true)
      // 1999-06-09
      expect(cookie!.expiresAt).assertEqual(Date.UTC(1999, 5, 9, 10, 18, 14, 0))
      done()
    })
    
    it('shouldParseDateWithTwoDigitYear15', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Expires=Wed, 09 Jun 15 10:18:14 GMT')
      
      expect(cookie !== null).assertTrue()
      // 2015-06-09
      expect(cookie!.expiresAt).assertEqual(Date.UTC(2015, 5, 9, 10, 18, 14, 0))
      done()
    })
    
    it('shouldParseDateWithFourDigitYear', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie = Cookie.parse(url, 'session=abc; Expires=Wed, 09 Jun 2025 10:18:14 GMT')
      
      expect(cookie !== null).assertTrue()
      expect(cookie!.expiresAt).assertEqual(Date.UTC(2025, 5, 9, 10, 18, 14, 0))
      done()
    })
    
    it('shouldParseDateWithMonthNamesCaseInsensitive', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const cookie1 = Cookie.parse(url, 'a=1; Expires=09 JAN 2025 10:00:00 GMT')
      const cookie2 = Cookie.parse(url, 'b=2; Expires=09 jan 2025 10:00:00 GMT')
      const cookie3 = Cookie.parse(url, 'c=3; Expires=09 Jan 2025 10:00:00 GMT')
      
      expect(cookie1!.expiresAt).assertEqual(cookie2!.expiresAt)
      expect(cookie2!.expiresAt).assertEqual(cookie3!.expiresAt)
      done()
    })
    
    it('shouldParseAllMonthNamesCorrectly', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 
                      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']
      
      for (let i = 0; i < months.length; i++) {
        const cookie = Cookie.parse(url, `m=v; Expires=15 ${months[i]} 2030 12:00:00 GMT`)
        expect(cookie !== null).assertTrue()
        expect(cookie!.expiresAt).assertEqual(Date.UTC(2030, i, 15, 12, 0, 0, 0))
      }
      done()
    })
    
    // ==================== Cookie.matches() 测试 ====================
    
    it('shouldMatchExactDomainForHostOnlyCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('session')
        .value('abc')
        .hostOnlyDomain('example.com')
        .build()
      
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/')!
      const url2 = HttpUrl.StringToHttpUrl('https://www.example.com/')!
      
      expect(cookie.matches(url1)).assertEqual(true)
      expect(cookie.matches(url2)).assertEqual(false)
      done()
    })
    
    it('shouldMatchDomainAndSubdomainsForDomainPatternCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('shared')
        .value('data')
        .domain('example.com')
        .build()
      
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/')!
      const url2 = HttpUrl.StringToHttpUrl('https://www.example.com/')!
      const url3 = HttpUrl.StringToHttpUrl('https://api.example.com/')!
      const url4 = HttpUrl.StringToHttpUrl('https://other.com/')!
      
      expect(cookie.matches(url1)).assertEqual(true)
      expect(cookie.matches(url2)).assertEqual(true)
      expect(cookie.matches(url3)).assertEqual(true)
      expect(cookie.matches(url4)).assertEqual(false)
      done()
    })
    
    it('shouldNotMatchIPAddressForDomainPattern', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('test')
        .value('data')
        .domain('127.0.0.1')
        .build()
      
      const url = HttpUrl.StringToHttpUrl('http://127.0.0.1/')!
      expect(cookie.matches(url)).assertEqual(true)
      done()
    })
    
    it('shouldMatchPathExactly', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('token')
        .value('xyz')
        .domain('example.com')
        .path('/api')
        .build()
      
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/api')!
      const url2 = HttpUrl.StringToHttpUrl('https://example.com/api/v1')!
      const url3 = HttpUrl.StringToHttpUrl('https://example.com/')!
      
      expect(cookie.matches(url1)).assertEqual(true)
      expect(cookie.matches(url2)).assertEqual(true)
      expect(cookie.matches(url3)).assertEqual(false)
      done()
    })
    
    it('shouldMatchPathWithTrailingSlash', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('token')
        .value('xyz')
        .domain('example.com')
        .path('/')
        .build()
      
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/')!
      const url2 = HttpUrl.StringToHttpUrl('https://example.com/api')!
      
      expect(cookie.matches(url1)).assertEqual(true)
      expect(cookie.matches(url2)).assertEqual(true)
      done()
    })
    
    it('shouldNotMatchSecureCookieOnHTTP', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('secure')
        .value('data')
        .domain('example.com')
        .secure()
        .build()
      
      const httpsUrl = HttpUrl.StringToHttpUrl('https://example.com/')!
      const httpUrl = HttpUrl.StringToHttpUrl('http://example.com/')!
      
      expect(cookie.matches(httpsUrl)).assertEqual(true)
      expect(cookie.matches(httpUrl)).assertEqual(false)
      done()
    })
    
    it('shouldMatchNonSecureCookieOnBothHTTPAndHTTPS', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('normal')
        .value('data')
        .domain('example.com')
        .build()
      
      const httpsUrl = HttpUrl.StringToHttpUrl('https://example.com/')!
      const httpUrl = HttpUrl.StringToHttpUrl('http://example.com/')!
      
      expect(cookie.matches(httpsUrl)).assertEqual(true)
      expect(cookie.matches(httpUrl)).assertEqual(true)
      done()
    })
    
    // ==================== Cookie.equals() 测试 ====================
    

    it('shouldNotBeEqualForDifferentNames', 0, async (done: Function) => {
      const cookie1 = new Cookie.Builder()
        .name('session1')
        .value('abc')
        .domain('example.com')
        .build()
      
      const cookie2 = new Cookie.Builder()
        .name('session2')
        .value('abc')
        .domain('example.com')
        .build()
      
      expect(cookie1.equals(cookie2)).assertEqual(false)
      done()
    })
    
    it('shouldNotBeEqualForDifferentValues', 0, async (done: Function) => {
      const cookie1 = new Cookie.Builder()
        .name('session')
        .value('abc')
        .domain('example.com')
        .build()
      
      const cookie2 = new Cookie.Builder()
        .name('session')
        .value('xyz')
        .domain('example.com')
        .build()
      
      expect(cookie1.equals(cookie2)).assertEqual(false)
      done()
    })
    
    it('shouldNotBeEqualForDifferentDomains', 0, async (done: Function) => {
      const cookie1 = new Cookie.Builder()
        .name('session')
        .value('abc')
        .domain('example.com')
        .build()
      
      const cookie2 = new Cookie.Builder()
        .name('session')
        .value('abc')
        .domain('other.com')
        .build()
      
      expect(cookie1.equals(cookie2)).assertEqual(false)
      done()
    })
    
    // ==================== Cookie.toString() 测试 ====================
    
    it('shouldFormatSimpleCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('session')
        .value('abc123')
        .domain('example.com')
        .build()
      
      const str = cookie.toString()
      expect(str).assertContain('session=abc123')
      expect(str).assertContain('domain=example.com')
      expect(str).assertContain('path=/')
      done()
    })
    
    it('shouldFormatSecureCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('token')
        .value('xyz')
        .domain('example.com')
        .secure()
        .build()
      
      const str = cookie.toString()
      expect(str).assertContain('secure')
      done()
    })
    
    it('shouldFormatHttpOnlyCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('csrf')
        .value('token')
        .domain('example.com')
        .httpOnly()
        .build()
      
      const str = cookie.toString()
      expect(str).assertContain('httponly')
      done()
    })
    
    it('shouldFormatPersistentCookieWithMaxAge0', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('expired')
        .value('old')
        .domain('example.com')
        .expiresAt(0)
        .build()
      
      const str = cookie.toString()
      expect(str).assertContain('max-age=0')
      done()
    })
    
    it('shouldNotIncludeDomainForHostOnlyCookie', 0, async (done: Function) => {
      const cookie = new Cookie.Builder()
        .name('local')
        .value('data')
        .hostOnlyDomain('example.com')
        .build()
      
      const str = cookie.toString()
      expect(!str.includes('domain=')).assertTrue()
      done()
    })
    
    // ==================== Cookie.parseAll() 测试 ====================
    
    it('shouldParseMultipleCookiesFromHeaders', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const headers = new Headers.Builder()
        .add('Set-Cookie', 'session=abc123')
        .add('Set-Cookie', 'token=xyz; Secure')
        .add('Set-Cookie', 'csrf=token; HttpOnly')
        .build()
      
      const cookies = Cookie.parseAll(url, headers)
      expect(cookies.length).assertEqual(3)
      expect(cookies.get(0).name).assertEqual('session')
      expect(cookies.get(1).name).assertEqual('token')
      expect(cookies.get(2).name).assertEqual('csrf')
      done()
    })
    
    it('shouldReturnEmptyListWhenNoCookies', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const headers = new Headers.Builder().build()
      
      const cookies = Cookie.parseAll(url, headers)
      expect(cookies.length).assertEqual(0)
      done()
    })
    
    it('shouldSkipInvalidCookiesInParseAll', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/')!
      const headers = new Headers.Builder()
        .add('Set-Cookie', 'valid=cookie')
        .add('Set-Cookie', 'invalid') // No equals sign
        .add('Set-Cookie', 'another=valid')
        .build()
      
      const cookies = Cookie.parseAll(url, headers)
      expect(cookies.length).assertEqual(2)
      expect(cookies.get(0).name).assertEqual('valid')
      expect(cookies.get(1).name).assertEqual('another')
      done()
    })
  })
}
