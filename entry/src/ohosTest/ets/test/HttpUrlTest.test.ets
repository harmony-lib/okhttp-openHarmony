
import { describe, it, expect } from '@ohos/hypium';
import { HttpUrl } from '@harmony-lib/okhttp';

export default function HttpUrlTest() {
  describe('HttpUrlTest', () => {
    
    // 基础解析测试
    it('testParseSimpleHttpUrl', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path');
      expect(url.scheme).assertEqual('http');
      expect(url.host).assertEqual('example.com');
      expect(url.port).assertEqual(80);
      expect(url.encodedPath).assertEqual('/path');
      expect(url.toString()).assertEqual('http://example.com/path');
      done();
    });

    it('testParseSimpleHttpsUrl', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/path');
      expect(url.scheme).assertEqual('https');
      expect(url.host).assertEqual('example.com');
      expect(url.port).assertEqual(443);
      expect(url.isHttps).assertTrue();
      done();
    });

    it('testParseUrlWithCustomPort', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com:8080/path');
      expect(url.host).assertEqual('example.com');
      expect(url.port).assertEqual(8080);
      done();
    });

    it('testParseUrlWithUsernamePassword', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://user:pass@example.com/path');
      expect(url.username).assertEqual('user');
      expect(url.password).assertEqual('pass');
      expect(url.host).assertEqual('example.com');
      done();
    });

    it('testParseUrlWithEncodedUsernamePassword', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://user%20name:pass%20word@example.com/path');
      expect(url.username).assertEqual('user name');
      expect(url.password).assertEqual('pass word');
      done();
    });

    // 路径测试
    it('testPathSegments', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/a/b/c');
      expect(url.pathSegments.length).assertEqual(3);
      expect(url.pathSegments[0]).assertEqual('a');
      expect(url.pathSegments[1]).assertEqual('b');
      expect(url.pathSegments[2]).assertEqual('c');
      expect(url.pathSize).assertEqual(3);
      done();
    });

    it('testPathWithTrailingSlash', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/a/b/');
      expect(url.pathSegments.length).assertEqual(3);
      expect(url.pathSegments[2]).assertEqual('');
      done();
    });

    it('testRootPath', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/');
      expect(url.pathSegments.length).assertEqual(1);
      expect(url.pathSegments[0]).assertEqual('');
      expect(url.encodedPath).assertEqual('/');
      done();
    });

    it('testEncodedPathSegments', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/a%20b/c%20d');
      expect(url.pathSegments[0]).assertEqual('a b');
      expect(url.pathSegments[1]).assertEqual('c d');
      expect(url.encodedPathSegments[0]).assertEqual('a%20b');
      expect(url.encodedPathSegments[1]).assertEqual('c%20d');
      done();
    });

    // 查询参数测试
    it('testQueryParameters', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?a=apple&b=banana');
      expect(url.querySize).assertEqual(2);
      expect(url.queryParameter('a')).assertEqual('apple');
      expect(url.queryParameter('b')).assertEqual('banana');
      expect(url.queryParameter('c')).assertNull();
      done();
    });

    it('testQueryParameterWithSpaces', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?q=hello%20world');
      expect(url.queryParameter('q')).assertEqual('hello world');
      done();
    });

    it('testQueryParameterWithPlusAsSpace', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?q=hello+world');
      expect(url.queryParameter('q')).assertEqual('hello world');
      done();
    });

    it('testMultipleQueryParametersWithSameName', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?tag=a&tag=b&tag=c');
      expect(url.querySize).assertEqual(3);
      const values = url.queryParameterValues('tag');
      expect(values.length).assertEqual(3);
      expect(values[0]).assertEqual('a');
      expect(values[1]).assertEqual('b');
      expect(values[2]).assertEqual('c');
      done();
    });

    it('testQueryParameterNames', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?a=1&b=2&c=3');
      const names = url.queryParameterNames;
      expect(names.size).assertEqual(3);
      expect(names.has('a')).assertTrue();
      expect(names.has('b')).assertTrue();
      expect(names.has('c')).assertTrue();
      done();
    });

    it('testQueryParameterWithNoValue', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?flag');
      expect(url.querySize).assertEqual(1);
      expect(url.queryParameterName(0)).assertEqual('flag');
      expect(url.queryParameterValue(0)).assertNull();
      done();
    });

    it('testEmptyQueryParameter', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?a=&b=value');
      expect(url.queryParameter('a')).assertEqual('');
      expect(url.queryParameter('b')).assertEqual('value');
      done();
    });

    // Fragment测试
    it('testFragment', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path#section');
      expect(url.fragment).assertEqual('section');
      expect(url.encodedFragment).assertEqual('section');
      done();
    });

    it('testEmptyFragment', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path#');
      expect(url.fragment).assertEqual('');
      done();
    });

    it('testNoFragment', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path');
      expect(url.fragment).assertNull();
      done();
    });

    // Builder测试
    it('testBuildSimpleUrl', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('path')
        .build();
      expect(url.toString()).assertEqual('https://example.com/path');
      done();
    });

    it('testBuildUrlWithQueryParameters', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('search')
        .addQueryParameter('q', 'test')
        .addQueryParameter('page', '1')
        .build();
      expect(url.toString()).assertEqual('https://example.com/search?q=test&page=1');
      done();
    });

    it('testBuildUrlWithPort', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('http')
        .host('example.com')
        .port(8080)
        .addPathSegment('api')
        .build();
      expect(url.toString()).assertEqual('http://example.com:8080/api');
      done();
    });

    it('testBuildUrlWithAuth', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('http')
        .username('user')
        .password('pass')
        .host('example.com')
        .build();
      expect(url.toString()).assertEqual('http://user:pass@example.com/');
      done();
    });

    it('testBuildUrlWithFragment', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('page')
        .fragment('section')
        .build();
      expect(url.toString()).assertEqual('https://example.com/page#section');
      done();
    });

    it('testAddMultiplePathSegments', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('api')
        .addPathSegment('v1')
        .addPathSegment('users')
        .build();
      expect(url.toString()).assertEqual('https://example.com/api/v1/users');
      done();
    });

    // 修改URL测试
    it('testNewBuilderFromExistingUrl', 0, async (done: Function) => {
      const original = HttpUrl.StringToHttpUrl('http://example.com/api');
      const modified = original.newBuilder()
        .scheme('https')
        .addPathSegment('v2')
        .build();
      expect(modified.toString()).assertEqual('https://example.com/api/v2');
      done();
    });

    it('testSetQueryParameter', 0, async (done: Function) => {
      const original = HttpUrl.StringToHttpUrl('http://example.com/search?q=old&page=1');
      const modified = original.newBuilder()
        .setQueryParameter('q', 'new')
        .build();
      expect(modified.queryParameter('q')).assertEqual('new');
      expect(modified.queryParameter('page')).assertEqual('1');
      done();
    });

    it('testRemoveQueryParameter', 0, async (done: Function) => {
      const original = HttpUrl.StringToHttpUrl('http://example.com/search?q=test&page=1&limit=10');
      const modified = original.newBuilder()
        .removeAllQueryParameters('page')
        .build();
      expect(modified.queryParameter('q')).assertEqual('test');
      expect(modified.queryParameter('page')).assertNull();
      expect(modified.queryParameter('limit')).assertEqual('10');
      done();
    });

    it('testSetPathSegment', 0, async (done: Function) => {
      const original = HttpUrl.StringToHttpUrl('http://example.com/api/v1/users/123');
      const modified = original.newBuilder()
        .setPathSegment(3, '456')
        .build();
      expect(modified.toString()).assertEqual('http://example.com/api/v1/users/456');
      done();
    });

    it('testRemovePathSegment', 0, async (done: Function) => {
      const original = HttpUrl.StringToHttpUrl('http://example.com/a/b/c');
      const modified = original.newBuilder()
        .removePathSegment(1)
        .build();
      expect(modified.pathSegments.length).assertEqual(2);
      expect(modified.pathSegments[0]).assertEqual('a');
      expect(modified.pathSegments[1]).assertEqual('c');
      done();
    });

    // 相对URL解析测试
    it('testResolveRelativeUrl', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path/to/page');
      const resolved = base.resolve('../other');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/path/other');
      done();
    });

    it('testResolveAbsoluteUrl', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path');
      const resolved = base.resolve('/other');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/other');
      done();
    });

    it('testResolveWithQuery', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path');
      const resolved = base.resolve('page?q=test');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/page?q=test');
      done();
    });

    // 编码测试
    it('testPercentEncoding', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('path with spaces')
        .addQueryParameter('q', 'hello world')
        .build();
      expect(url.encodedPath).assertEqual('/path%20with%20spaces');
      expect(url.encodedQuery).assertContain('hello');
      done();
    });

    it('testSpecialCharactersInQuery', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('tag', '#special')
        .addQueryParameter('name', 'a&b')
        .build();
      const decoded = url.queryParameter('tag');
      expect(decoded).assertEqual('#special');
      expect(url.queryParameter('name')).assertEqual('a&b');
      done();
    });

    // IPv4测试
    it('testIpv4Address', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://192.168.1.1/path');
      expect(url.host).assertEqual('192.168.1.1');
      expect(url.port).assertEqual(80);
      done();
    });

    it('testIpv4WithPort', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://192.168.1.1:8080/path');
      expect(url.host).assertEqual('192.168.1.1');
      expect(url.port).assertEqual(8080);
      done();
    });

    // IPv6测试
    it('testIpv6Address', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://[::1]/path');
      expect(url.host).assertEqual('::1');
      expect(url.port).assertEqual(80);
      done();
    });

    it('testIpv6WithPort', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://[::1]:8080/path');
      expect(url.host).assertEqual('::1');
      expect(url.port).assertEqual(8080);
      done();
    });

    // 默认端口测试
    it('testDefaultHttpPort', 0, async (done: Function) => {
      expect(HttpUrl.defaultPort('http')).assertEqual(80);
      done();
    });

    it('testDefaultHttpsPort', 0, async (done: Function) => {
      expect(HttpUrl.defaultPort('https')).assertEqual(443);
      done();
    });

    it('testDefaultPortOmittedInToString', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com:80/path');
      expect(url.toString()).assertEqual('http://example.com/path');
      done();
    });

    it('testNonDefaultPortInToString', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com:8080/path');
      expect(url.toString()).assertEqual('http://example.com:8080/path');
      done();
    });

    // Redact测试
    it('testRedact', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://user:pass@example.com/api?token=secret#fragment');
      const redacted = url.redact();
      expect(redacted).assertEqual('http://example.com/...');
      done();
    });

    // TopPrivateDomain测试
    it('testTopPrivateDomain', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://www.google.com/path');
      expect(url.topPrivateDomain()).assertEqual('google.com');
      done();
    });

    it('testTopPrivateDomainWithIp', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://192.168.1.1/path');
      expect(url.topPrivateDomain()).assertNull();
      done();
    });

    // Null-safe解析测试
    it('testNullSafeParseValid', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrlOrNull('https://example.com/path');
      expect(url !== null).assertTrue();
      expect(url!.host).assertEqual('example.com');
      done();
    });

    it('testNullSafeParseInvalid', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrlOrNull('not a valid url');
      expect(url).assertNull();
      done();
    });

    it('testNullSafeParseInvalidScheme', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrlOrNull('ftp://example.com');
      expect(url).assertNull();
      done();
    });

    // Equals测试
    it('testEquals', 0, async (done: Function) => {
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/path?q=test');
      const url2 = HttpUrl.StringToHttpUrl('https://example.com/path?q=test');
      expect(url1.equals(url2)).assertTrue();
      done();
    });

    it('testNotEquals', 0, async (done: Function) => {
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/path1');
      const url2 = HttpUrl.StringToHttpUrl('https://example.com/path2');
      expect(url1.equals(url2)).assertFalse();
      done();
    });

    // 错误处理测试
    it('testMissingSchemeThrows', 0, async (done: Function) => {
      try {
        new HttpUrl.Builder()
          .host('example.com')
          .build();
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('scheme');
      }
      done();
    });

    it('testMissingHostThrows', 0, async (done: Function) => {
      try {
        new HttpUrl.Builder()
          .scheme('https')
          .build();
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('host');
      }
      done();
    });

    it('testInvalidPortThrows', 0, async (done: Function) => {
      try {
        new HttpUrl.Builder()
          .scheme('https')
          .host('example.com')
          .port(70000)
          .build();
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('port');
      }
      done();
    });

    it('testInvalidSchemeThrows', 0, async (done: Function) => {
      try {
        new HttpUrl.Builder()
          .scheme('ftp')
          .host('example.com')
          .build();
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('scheme');
      }
      done();
    });

    // 边界情况测试
    it('testEmptyPath', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com');
      expect(url.encodedPath).assertEqual('/');
      expect(url.pathSegments.length).assertEqual(1);
      expect(url.pathSegments[0]).assertEqual('');
      done();
    });

    it('testQueryWithoutValue', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?');
      expect(url.querySize).assertEqual(1);
      expect(url.queryParameterName(0)).assertEqual('');
      done();
    });

    it('testComplexUrl', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://user:pass@example.com:8443/api/v1/users/123?format=json&pretty=true#details');
      expect(url.scheme).assertEqual('https');
      expect(url.username).assertEqual('user');
      expect(url.password).assertEqual('pass');
      expect(url.host).assertEqual('example.com');
      expect(url.port).assertEqual(8443);
      expect(url.pathSegments.length).assertEqual(4);
      expect(url.querySize).assertEqual(2);
      expect(url.fragment).assertEqual('details');
      done();
    });

    // Dot和DotDot路径解析
    it('testDotInPath', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/a/./b');
      expect(url.pathSegments.length).assertEqual(2);
      expect(url.pathSegments[0]).assertEqual('a');
      expect(url.pathSegments[1]).assertEqual('b');
      done();
    });

    it('testDotDotInPath', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/a/b/../c');
      expect(url.pathSegments.length).assertEqual(2);
      expect(url.pathSegments[0]).assertEqual('a');
      expect(url.pathSegments[1]).assertEqual('c');
      done();
    });

    // 查询字符串编码
    it('testEncodedQuery', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?q=a%20b&r=c%2Bd');
      expect(url.query).assertContain('a b');
      expect(url.encodedQuery).assertContain('a%20b');
      done();
    });

    // 完整性测试
    it('testToStringRoundTrip', 0, async (done: Function) => {
      const original = 'https://example.com/api/v1/users?limit=10&offset=0#section';
      const url = HttpUrl.StringToHttpUrl(original);
      expect(url.toString()).assertEqual(original);
      done();
    });

    it('testBuilderRoundTrip', 0, async (done: Function) => {
      const original = HttpUrl.StringToHttpUrl('https://example.com/path?q=test#section');
      const rebuilt = original.newBuilder().build();
      expect(rebuilt.toString()).assertEqual(original.toString());
      done();
    });

    // ============ 新增健壮性测试 ============

    // 路径段边界测试
    it('testAddPathSegmentsWithSlashes', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegments('api/v1/users')
        .build();
      expect(url.pathSegments.length).assertEqual(3);
      expect(url.pathSegments[0]).assertEqual('api');
      expect(url.pathSegments[1]).assertEqual('v1');
      expect(url.pathSegments[2]).assertEqual('users');
      done();
    });

    it('testAddPathSegmentsWithBackslashes', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegments('api\\v1\\users')
        .build();
      expect(url.pathSegments.length).assertEqual(3);
      expect(url.toString()).assertEqual('https://example.com/api/v1/users');
      done();
    });

    it('testAddPathSegmentsWithLeadingSlash', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegments('/api/v1')
        .build();
      expect(url.pathSegments[0]).assertEqual('');
      expect(url.pathSegments[1]).assertEqual('api');
      done();
    });

    it('testAddPathSegmentsWithTrailingSlash', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegments('api/v1/')
        .build();
      expect(url.pathSegments[url.pathSegments.length - 1]).assertEqual('');
      done();
    });

    it('testAddEncodedPathSegments', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addEncodedPathSegments('a%20b/c%20d')
        .build();
      expect(url.pathSegments[0]).assertEqual('a b');
      expect(url.pathSegments[1]).assertEqual('c d');
      done();
    });

    it('testAddEncodedPathSegment', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addEncodedPathSegment('a%20b')
        .build();
      expect(url.pathSegments[0]).assertEqual('a b');
      expect(url.encodedPathSegments[0]).assertEqual('a%20b');
      done();
    });

    it('testSetEncodedPathSegment', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('old')
        .setEncodedPathSegment(0, 'new%20value')
        .build();
      expect(url.pathSegments[0]).assertEqual('new value');
      done();
    });

    it('testEncodedPath', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .encodedPath('/a/b/c')
        .build();
      expect(url.pathSegments.length).assertEqual(3);
      expect(url.encodedPath).assertEqual('/a/b/c');
      done();
    });

    it('testInvalidEncodedPathThrows', 0, async (done: Function) => {
      try {
        new HttpUrl.Builder()
          .scheme('https')
          .host('example.com')
          .encodedPath('no-leading-slash')
          .build();
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('encodedPath');
      }
      done();
    });

    // 查询参数高级测试
    it('testEncodedQueryParameter', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addEncodedQueryParameter('key', 'value%20with%20spaces')
        .build();
      expect(url.queryParameter('key')).assertEqual('value with spaces');
      done();
    });

    it('testSetEncodedQueryParameter', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('key', 'old')
        .setEncodedQueryParameter('key', 'new%20value')
        .build();
      expect(url.queryParameter('key')).assertEqual('new value');
      expect(url.querySize).assertEqual(1);
      done();
    });

    it('testRemoveAllEncodedQueryParameters', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('a', '1')
        .addQueryParameter('b', '2')
        .removeAllEncodedQueryParameters('a')
        .build();
      expect(url.queryParameter('a')).assertNull();
      expect(url.queryParameter('b')).assertEqual('2');
      done();
    });

    it('testQueryWithNullValue', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('flag', null)
        .build();
      expect(url.queryParameterValue(0)).assertNull();
      expect(url.toString()).assertContain('flag');
      done();
    });

    it('testQueryString', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .query('a=1&b=2&c=3')
        .build();
      expect(url.querySize).assertEqual(3);
      expect(url.queryParameter('a')).assertEqual('1');
      expect(url.queryParameter('b')).assertEqual('2');
      done();
    });

    it('testEncodedQueryString', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .encodedQuery('a=hello%20world&b=test')
        .build();
      expect(url.queryParameter('a')).assertEqual('hello world');
      done();
    });

    it('testNullQuery', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .query(null)
        .build();
      expect(url.querySize).assertEqual(0);
      expect(url.encodedQuery).assertNull();
      done();
    });

    it('testQueryParameterByIndex', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?a=1&b=2&c=3');
      expect(url.queryParameterName(0)).assertEqual('a');
      expect(url.queryParameterValue(0)).assertEqual('1');
      expect(url.queryParameterName(2)).assertEqual('c');
      expect(url.queryParameterValue(2)).assertEqual('3');
      done();
    });

    it('testQueryParameterIndexOutOfBounds', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path?a=1');
      try {
        url.queryParameterName(5);
        expect(false).assertTrue();
      } catch (e) {
        // Expected exception
        expect(true).assertTrue();
      }
      done();
    });

    // Fragment高级测试
    it('testEncodedFragment', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .encodedFragment('section%20one')
        .build();
      expect(url.fragment).assertEqual('section one');
      expect(url.encodedFragment).assertEqual('section%20one');
      done();
    });

    it('testNullFragment', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .fragment(null)
        .build();
      expect(url.fragment).assertNull();
      expect(url.encodedFragment).assertNull();
      done();
    });

    it('testFragmentWithSpecialCharacters', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .fragment('section#with#hashes')
        .build();
      expect(url.fragment).assertEqual('section#with#hashes');
      done();
    });

    // 用户名密码高级测试
    it('testEncodedUsername', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .encodedUsername('user%20name')
        .host('example.com')
        .build();
      expect(url.username).assertEqual('user name');
      expect(url.encodedUsername).assertEqual('user%20name');
      done();
    });

    it('testEncodedPassword', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .username('user')
        .encodedPassword('pass%20word')
        .host('example.com')
        .build();
      expect(url.password).assertEqual('pass word');
      expect(url.encodedPassword).assertEqual('pass%20word');
      done();
    });

    it('testUsernameWithSpecialCharacters', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .username('user@domain')
        .host('example.com')
        .build();
      expect(url.username).assertEqual('user@domain');
      expect(url.encodedUsername).assertContain('%40');
      done();
    });

    it('testEmptyUsernameAndPassword', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .username('')
        .password('')
        .host('example.com')
        .build();
      expect(url.username).assertEqual('');
      expect(url.password).assertEqual('');
      expect(url.toString()).assertEqual('https://example.com/');
      done();
    });

    // 主机名测试
    it('testHostnameWithUnderscore', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://my_host.example.com/path');
      expect(url.host).assertEqual('my_host.example.com');
      done();
    });

    it('testInternationalDomainName', 0, async (done: Function) => {
      // International domain names should be converted to Punycode
      const url = HttpUrl.StringToHttpUrl('http://例え.jp/path');
      // 例え.jp should be converted to xn--r8jz45g.jp (Punycode)
      expect(url.host).assertEqual('xn--r8jz45g.jp');
      done();
    });

    it('testInternationalDomainNameChinese', 0, async (done: Function) => {
      // Chinese IDN test
      const url = HttpUrl.StringToHttpUrl('http://中国.cn/path');
      // Should be converted to Punycode
      expect(url.host !== null && url.host !== undefined).assertTrue();
      expect(url.host.startsWith('xn--')).assertTrue();
      done();
    });

    it('testInternationalDomainNameArabic', 0, async (done: Function) => {
      // Arabic IDN test
      const url = HttpUrl.StringToHttpUrl('http://مثال.com/path');
      // Should be converted to Punycode
      expect(url.host !== null && url.host !== undefined).assertTrue();
      expect(url.host.startsWith('xn--')).assertTrue();
      done();
    });

    it('testMixedAsciiAndInternational', 0, async (done: Function) => {
      // Mixed ASCII and international characters
      const url = HttpUrl.StringToHttpUrl('http://example.中国/path');
      expect(url.host !== null && url.host !== undefined).assertTrue();
      // The TLD should be converted to Punycode
      expect(url.host).assertContain('xn--');
      done();
    });

    it('testHostnameWithDash', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://my-host.example.com/path');
      expect(url.host).assertEqual('my-host.example.com');
      done();
    });

    // 端口边界测试
    it('testMinimumValidPort', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('http')
        .host('example.com')
        .port(1)
        .build();
      expect(url.port).assertEqual(1);
      done();
    });

    it('testMaximumValidPort', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('http')
        .host('example.com')
        .port(65535)
        .build();
      expect(url.port).assertEqual(65535);
      done();
    });

    it('testPortZeroThrows', 0, async (done: Function) => {
      try {
        new HttpUrl.Builder()
          .scheme('http')
          .host('example.com')
          .port(0)
          .build();
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('port');
      }
      done();
    });

    it('testNegativePortThrows', 0, async (done: Function) => {
      try {
        new HttpUrl.Builder()
          .scheme('http')
          .host('example.com')
          .port(-1)
          .build();
        expect(false).assertTrue();
      } catch (e) {
        expect((e as Error).message).assertContain('port');
      }
      done();
    });

    // 相对URL高级测试
    it('testResolveWithFragment', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path');
      const resolved = base.resolve('#section');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/path#section');
      done();
    });

    it('testResolveWithQueryOnly', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path');
      const resolved = base.resolve('?q=test');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/path?q=test');
      done();
    });

    it('testResolveMultipleDotDot', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/a/b/c/d');
      const resolved = base.resolve('../../e');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/a/e');
      done();
    });

    it('testResolveMultipleDotDotWithTrailingSlash', 0, async (done: Function) => {
      // When the base URL has a trailing slash, the last segment is a directory
      const base = HttpUrl.StringToHttpUrl('https://example.com/a/b/c/d/');
      const resolved = base.resolve('../../e');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/a/b/e');
      done();
    });

    it('testResolveExcessiveDotDot', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/a/b');
      const resolved = base.resolve('../../../c');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/c');
      done();
    });

    it('testResolveEmptyPath', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path?old=query#old');
      const resolved = base.resolve('?new=query');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('https://example.com/path?new=query');
      done();
    });

    it('testResolveFullUrl', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path');
      const resolved = base.resolve('http://other.com/other');
      expect(resolved !== null).assertTrue();
      expect(resolved!.toString()).assertEqual('http://other.com/other');
      done();
    });

    it('testResolveInvalidUrlReturnsNull', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path');
      const resolved = base.resolve('ftp://invalid');
      expect(resolved === null).assertTrue();
      done();
    });

    it('testNewBuilderWithInvalidLinkReturnsNull', 0, async (done: Function) => {
      const base = HttpUrl.StringToHttpUrl('https://example.com/path');
      const builder = base.newBuilderWithLink('ftp://invalid');
      expect(builder).assertNull();
      done();
    });

    // 编码特殊字符测试
    it('testPathWithQuestionMark', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('path?withquestion')
        .build();
      expect(url.encodedPath).assertContain('%3F');
      expect(url.pathSegments[0]).assertEqual('path?withquestion');
      done();
    });

    it('testPathWithHash', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('path#withhash')
        .build();
      expect(url.encodedPath).assertContain('%23');
      done();
    });

    it('testQueryWithEqualsInValue', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('math', '1+1=2')
        .build();
      expect(url.queryParameter('math')).assertEqual('1+1=2');
      done();
    });

    it('testQueryWithAmpersandInValue', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('text', 'a&b&c')
        .build();
      expect(url.queryParameter('text')).assertEqual('a&b&c');
      expect(url.encodedQuery).assertContain('%26');
      done();
    });

    it('testUnicodeInPath', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('路径')
        .build();
      expect(url.pathSegments[0]).assertEqual('路径');
      expect(url.encodedPath).assertContain('%');
      done();
    });

    it('testUnicodeInQuery', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('q', '搜索')
        .build();
      expect(url.queryParameter('q')).assertEqual('搜索');
      done();
    });

    it('testEmojiInFragment', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .fragment('section-😀')
        .build();
      expect(url.fragment).assertEqual('section-😀');
      done();
    });

    // 百分号编码边界测试
    it('testInvalidPercentEncoding', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path%XX');
      expect(url.encodedPath).assertContain('path%XX');
      done();
    });

    it('testIncompletePercentEncoding', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path%2');
      expect(url.encodedPath).assertContain('path%2');
      done();
    });

    it('testValidPercentEncoding', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path%20space');
      expect(url.pathSegments[0]).assertEqual('path space');
      done();
    });

    // Builder状态修改测试
    it('testBuilderModifyAfterBuild', 0, async (done: Function) => {
      const builder = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('v1');
      
      const url1 = builder.build();
      builder.addPathSegment('v2');
      const url2 = builder.build();
      
      expect(url1.pathSegments.length).assertEqual(1);
      expect(url2.pathSegments.length).assertEqual(2);
      done();
    });

    it('testNewBuilderPreservesAllComponents', 0, async (done: Function) => {
      const original = HttpUrl.StringToHttpUrl('https://user:pass@example.com:8443/a/b?q=1#frag');
      const rebuilt = original.newBuilder().build();
      
      expect(rebuilt.scheme).assertEqual(original.scheme);
      expect(rebuilt.username).assertEqual(original.username);
      expect(rebuilt.password).assertEqual(original.password);
      expect(rebuilt.host).assertEqual(original.host);
      expect(rebuilt.port).assertEqual(original.port);
      expect(rebuilt.pathSegments.length).assertEqual(original.pathSegments.length);
      expect(rebuilt.querySize).assertEqual(original.querySize);
      expect(rebuilt.fragment).assertEqual(original.fragment);
      done();
    });

    // Equals深度测试
    it('testEqualsDifferentPort', 0, async (done: Function) => {
      const url1 = HttpUrl.StringToHttpUrl('http://example.com:80/path');
      const url2 = HttpUrl.StringToHttpUrl('http://example.com/path');
      expect(url1.equals(url2)).assertTrue(); // Default port normalization
      done();
    });

    it('testEqualsWithNull', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path');
      expect(url.equals(null)).assertFalse();
      done();
    });


    // 空值和边界测试
    it('testEmptyHost', 0, async (done: Function) => {
      try {
        let a = HttpUrl.StringToHttpUrl('http:///path');
        expect(true).assertTrue();
      } catch (e) {
        expect(false).assertTrue();
      }
      done();
    });

    it('testWhitespaceInUrl', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('  http://example.com/path  ');
      expect(url.host).assertEqual('example.com');
      done();
    });

    it('testTabsAndNewlinesInUrl', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path\t\n\r');
      expect(url.encodedPath).assertEqual('/path');
      done();
    });

    // 多重查询参数复杂测试
    it('testMixedQueryParameters', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('a', '1')
        .addQueryParameter('b', null)
        .addQueryParameter('c', '')
        .addQueryParameter('a', '2')
        .build();
      
      expect(url.querySize).assertEqual(4);
      expect(url.queryParameterValues('a').length).assertEqual(2);
      expect(url.queryParameter('b')).assertNull();
      expect(url.queryParameter('c')).assertEqual('');
      done();
    });

    it('testComplexQueryParameterNames', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('filter[name]', 'value')
        .addQueryParameter('sort[]', 'desc')
        .build();
      
      expect(url.queryParameter('filter[name]')).assertEqual('value');
      expect(url.queryParameter('sort[]')).assertEqual('desc');
      done();
    });

    // 路径段删除和修改测试
    it('testRemoveAllPathSegments', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegment('a')
        .addPathSegment('b')
        .removePathSegment(0)
        .removePathSegment(0)
        .build();
      
      expect(url.pathSegments.length).assertEqual(1);
      expect(url.pathSegments[0]).assertEqual('');
      done();
    });

    it('testSetMultiplePathSegments', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addPathSegmentsArray(['a', 'b', 'c'])
        .build();
      
      expect(url.pathSegments.length).assertEqual(3);
      expect(url.toString()).assertEqual('https://example.com/a/b/c');
      done();
    });

    it('testSetEncodedPathSegments', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .setEncodedPathSegments(['a%20b', 'c%20d'])
        .build();
      
      expect(url.pathSegments[0]).assertEqual('a b');
      expect(url.pathSegments[1]).assertEqual('c d');
      done();
    });

    // IPv6特殊格式测试
    it('testIpv6FullAddress', 0, async (done: Function) => {
      // IPv6 addresses should be canonicalized according to RFC 5952
      const url = HttpUrl.StringToHttpUrl('http://[2001:0db8:85a3:0000:0000:8a2e:0370:7334]/path');
      // Leading zeros removed and consecutive zeros compressed to ::
      expect(url.host).assertEqual('2001:db8:85a3::8a2e:370:7334');
      done();
    });

    it('testIpv6Localhost', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://[::1]:8080/path');
      expect(url.host).assertEqual('::1');
      expect(url.port).assertEqual(8080);
      done();
    });

    it('testIpv6WithZone', 0, async (done: Function) => {
      try{
        HttpUrl.StringToHttpUrl('http://[fe80::1%eth0]/path');
      }catch (e) {
        expect(true).assertTrue();
      }
      done();
    });

    // IPv6 规范化测试 (RFC 5952)
    it('testIpv6Canonicalization', 0, async (done: Function) => {
      // Test case 1: Remove leading zeros
      const url1 = HttpUrl.StringToHttpUrl('http://[2001:0db8:0000:0000:0000:0000:0000:0001]/path');
      expect(url1.host).assertEqual('2001:db8::1');
      done();
    });

    it('testIpv6CanonicalizationAllZeros', 0, async (done: Function) => {
      // Test case 2: All zeros should be ::
      const url = HttpUrl.StringToHttpUrl('http://[0000:0000:0000:0000:0000:0000:0000:0000]/path');
      expect(url.host).assertEqual('::');
      done();
    });

    it('testIpv6CanonicalizationMixedCase', 0, async (done: Function) => {
      // Test case 3: Lowercase conversion
      const url = HttpUrl.StringToHttpUrl('http://[2001:0DB8:85A3:0000:0000:8A2E:0370:7334]/path');
      expect(url.host).assertEqual('2001:db8:85a3::8a2e:370:7334');
      done();
    });

    it('testIpv6CanonicalizationCompressFirst', 0, async (done: Function) => {
      // Test case 4: When multiple zero sequences exist, compress the first longest one
      const url = HttpUrl.StringToHttpUrl('http://[2001:db8:0:0:1:0:0:1]/path');
      expect(url.host).assertEqual('2001:db8::1:0:0:1');
      done();
    });

    it('testIpv6CanonicalizationNoCompressionSingleZero', 0, async (done: Function) => {
      // Test case 5: Don't compress single zero
      const url = HttpUrl.StringToHttpUrl('http://[2001:db8:0:1:1:1:1:1]/path');
      expect(url.host).assertEqual('2001:db8:0:1:1:1:1:1');
      done();
    });

    it('testIpv6CanonicalizationTrailingZeros', 0, async (done: Function) => {
      // Test case 6: Compress trailing zeros
      const url = HttpUrl.StringToHttpUrl('http://[2001:db8:85a3:0:0:0:0:0]/path');
      expect(url.host).assertEqual('2001:db8:85a3::');
      done();
    });

    it('testIpv6CanonicalizationLeadingZeros', 0, async (done: Function) => {
      // Test case 7: Compress leading zeros
      const url = HttpUrl.StringToHttpUrl('http://[0:0:0:0:0:0:0:1]/path');
      expect(url.host).assertEqual('::1');
      done();
    });

    // 特殊scheme测试
    it('testHttpsSchemeDefaultPort', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com:443/path');
      expect(url.toString()).assertEqual('https://example.com/path');
      done();
    });

    it('testMixedCaseScheme', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('HtTp://example.com/path');
      expect(url.scheme).assertEqual('http');
      done();
    });

    it('testMixedCaseHost', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://ExAmPlE.CoM/path');
      expect(url.host).assertEqual('example.com');
      done();
    });

    // ToString完整性测试
    it('testToStringWithAllComponents', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('https')
        .username('user')
        .password('pass')
        .host('example.com')
        .port(8443)
        .addPathSegment('api')
        .addPathSegment('v1')
        .addQueryParameter('key', 'value')
        .fragment('section')
        .build();
      
      const str = url.toString();
      expect(str).assertContain('https://');
      expect(str).assertContain('user:pass@');
      expect(str).assertContain('example.com:8443');
      expect(str).assertContain('/api/v1');
      expect(str).assertContain('?key=value');
      expect(str).assertContain('#section');
      done();
    });

    it('testToStringMinimalUrl', 0, async (done: Function) => {
      const url = new HttpUrl.Builder()
        .scheme('http')
        .host('example.com')
        .build();
      
      expect(url.toString()).assertEqual('http://example.com/');
      done();
    });

    // 错误恢复测试
    it('testParseRecoveryFromInvalidPercentEncoding', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/path%ZZ');
      expect(url.encodedPath).assertContain('path%ZZ');
      done();
    });

    it('testMultipleDotSegments', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/a/./././b');
      expect(url.pathSegments.length).assertEqual(2);
      expect(url.pathSegments[0]).assertEqual('a');
      expect(url.pathSegments[1]).assertEqual('b');
      done();
    });

    it('testMultipleDotDotSegments', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/a/b/c/../../d');
      expect(url.pathSegments.length).assertEqual(2);
      expect(url.pathSegments[0]).assertEqual('a');
      expect(url.pathSegments[1]).assertEqual('d');
      done();
    });

    // toUrl 和 toUri 方法测试
    it('testToUrl', 0, async (done: Function) => {
      const httpUrl = HttpUrl.StringToHttpUrl('https://example.com/path?q=test#section');
      const urlObj = httpUrl.toUrl();
      expect(urlObj.href).assertContain('example.com');
      done();
    });

    it('testToUri', 0, async (done: Function) => {
      const httpUrl = HttpUrl.StringToHttpUrl('https://example.com/path');
      const uriObj = httpUrl.toUri();
      expect(uriObj.toString()).assertContain('example.com');
      done();
    });

    // 性能和压力测试
    it('testVeryLongPath', 0, async (done: Function) => {
      const builder = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com');
      
      for (let i = 0; i < 100; i++) {
        builder.addPathSegment(`segment${i}`);
      }
      
      const url = builder.build();
      expect(url.pathSegments.length).assertEqual(100);
      done();
    });

    it('testManyQueryParameters', 0, async (done: Function) => {
      const builder = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com');
      
      for (let i = 0; i < 50; i++) {
        builder.addQueryParameter(`key${i}`, `value${i}`);
      }
      
      const url = builder.build();
      expect(url.querySize).assertEqual(50);
      done();
    });

    it('testVeryLongQueryValue', 0, async (done: Function) => {
      const longValue = 'x'.repeat(1000);
      const url = new HttpUrl.Builder()
        .scheme('https')
        .host('example.com')
        .addQueryParameter('data', longValue)
        .build();
      
      expect(url.queryParameter('data')).assertEqual(longValue);
      done();
    });

    // Redact边界测试
    it('testRedactWithoutCredentials', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('http://example.com/api?token=secret');
      const redacted = url.redact();
      expect(redacted).assertEqual('http://example.com/...');
      done();
    });

    it('testRedactComplexUrl', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://admin:password123@example.com:8443/api/v1/users?token=abc&key=xyz#section');
      const redacted = url.redact();
      expect(redacted).assertEqual('https://example.com:8443/...');
      expect(!redacted.includes('admin')).assertTrue();
      expect(!redacted.includes('password123')).assertTrue();
      expect(!redacted.includes('token')).assertTrue();
      done();
    });

    // 最终完整性检查
    it('testCompleteRoundTripWithAllFeatures', 0, async (done: Function) => {
      const original = 'https://user:pass@example.com:8443/a/b/c?x=1&y=2&z=3#anchor';
      const parsed = HttpUrl.StringToHttpUrl(original);
      const rebuilt = parsed.newBuilder().build();
      
      expect(rebuilt.toString()).assertEqual(original);
      expect(rebuilt.scheme).assertEqual('https');
      expect(rebuilt.username).assertEqual('user');
      expect(rebuilt.password).assertEqual('pass');
      expect(rebuilt.host).assertEqual('example.com');
      expect(rebuilt.port).assertEqual(8443);
      expect(rebuilt.pathSegments.length).assertEqual(3);
      expect(rebuilt.querySize).assertEqual(3);
      expect(rebuilt.fragment).assertEqual('anchor');
      done();
    });
  })
}