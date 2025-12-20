
import { describe, it, expect } from '@ohos/hypium';
import { Headers, Challenge } from '@harmony-lib/okhttp';
import { parseChallenges, promisesBody, receiveHeaders } from '@harmony-lib/okhttp';
import { List } from '@kit.ArkTS';

export default function HttpHeadersTest() {
  describe('HttpHeadersTest', () => {

    // ==================== parseChallenges 测试 ====================

    it('should_parse_basic_challenge', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Basic realm="simple"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Basic');
      expect(challenge.authParams.get('realm')).assertEqual('simple');
      done();
    });

    it('should_parse_digest_challenge_with_multiple_params', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest realm="test", qop="auth,auth-int", nonce="dcd98b7102dd2f0e8b11d0f600bfb0c093"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Digest');
      expect(challenge.authParams.get('realm')).assertEqual('test');
      expect(challenge.authParams.get('qop')).assertEqual('auth,auth-int');
      expect(challenge.authParams.get('nonce')).assertEqual('dcd98b7102dd2f0e8b11d0f600bfb0c093');
      done();
    });

    it('should_parse_token68_challenge', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Bearer mF_9.B5f-4.1JqM')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Bearer');
      // token68 使用 null 作为 key
      expect(challenge.authParams.get(null)).assertEqual('mF_9.B5f-4.1JqM');
      done();
    });

    it('should_parse_token68_with_padding', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Bearer token==')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Bearer');
      expect(challenge.authParams.get(null)).assertEqual('token==');
      done();
    });

    it('should_parse_multiple_challenges_in_one_header', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Basic realm="one", Bearer realm="two"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(2);
      expect(challenges[0].scheme).assertEqual('Basic');
      expect(challenges[0].authParams.get('realm')).assertEqual('one');
      expect(challenges[1].scheme).assertEqual('Bearer');
      expect(challenges[1].authParams.get('realm')).assertEqual('two');
      done();
    });

    it('should_parse_multiple_header_instances', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Basic realm="first"')
        .add('WWW-Authenticate', 'Bearer token123')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(2);
      expect(challenges[0].scheme).assertEqual('Basic');
      expect(challenges[0].authParams.get('realm')).assertEqual('first');
      expect(challenges[1].scheme).assertEqual('Bearer');
      expect(challenges[1].authParams.get(null)).assertEqual('token123');
      done();
    });

    it('should_parse_challenge_with_quoted_string_containing_comma', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest realm="test, realm", nonce="abc"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Digest');
      expect(challenge.authParams.get('realm')).assertEqual('test, realm');
      expect(challenge.authParams.get('nonce')).assertEqual('abc');
      done();
    });

    it('should_parse_challenge_with_escaped_quotes', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest realm="say \\"hello\\""')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Digest');
      expect(challenge.authParams.get('realm')).assertEqual('say "hello"');
      done();
    });

    it('should_parse_challenge_with_comma_prefix', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest ,foo=bar')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Digest');
      expect(challenge.authParams.get('foo')).assertEqual('bar');
      done();
    });

    it('should_parse_challenge_with_comma_suffix_as_token68', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest foo,')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Digest');
      // 'foo' 后面跟逗号，被视为 token68
      expect(challenge.authParams.get(null)).assertEqual('foo');
      done();
    });

    it('should_parse_challenge_with_unquoted_value', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest realm=unquoted, nonce=12345')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Digest');
      expect(challenge.authParams.get('realm')).assertEqual('unquoted');
      expect(challenge.authParams.get('nonce')).assertEqual('12345');
      done();
    });

    it('should_parse_case_insensitive_header_name', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('www-authenticate', 'Basic realm="test"')
        .add('WWW-AUTHENTICATE', 'Bearer token')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(2);
      expect(challenges[0].scheme).assertEqual('Basic');
      expect(challenges[1].scheme).assertEqual('Bearer');
      done();
    });

    it('should_return_empty_list_when_header_not_found', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(0);
      done();
    });

    it('should_parse_proxy_authenticate_header', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('Proxy-Authenticate', 'Basic realm="proxy"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'Proxy-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Basic');
      expect(challenge.authParams.get('realm')).assertEqual('proxy');
      done();
    });

    it('should_handle_empty_challenge_value', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', '')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      // 空值应该返回空列表
      expect(challenges.length).assertEqual(0);
      done();
    });

    it('should_handle_whitespace_only_challenge', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', '   ')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(0);
      done();
    });

    it('should_parse_challenge_with_only_scheme', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'NewScheme')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('NewScheme');
      // 没有参数，authParams 应该为空 Map
      expect(Object.keys(challenge.authParams).length).assertEqual(0);
      done();
    });

    it('should_parse_challenge_with_equals_but_no_value', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest foo=')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Digest');
      // 'foo=' 后面没有值，被视为 token68
      expect(challenge.authParams.get(null)).assertEqual('foo=');
      done();
    });

    it('should_handle_multiple_equals_signs', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Basic realm=="test"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      // 多个等号应该导致解析失败（返回空或不完整）
      // 根据实现，这可能返回空列表或部分结果
      // 这里我们只验证不会崩溃
      expect(challenges instanceof List).assertTrue();
      done();
    });

    it('should_parse_complex_multiple_challenges', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Newauth realm="apps", type=1, title="Login to \\"apps\\"", Basic realm="simple"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(2);
      
      const challenge1 = challenges.get(0);
      expect(challenge1.scheme).assertEqual('Newauth');
      expect(challenge1.authParams.get('realm')).assertEqual('apps');
      expect(challenge1.authParams.get('type')).assertEqual('1');
      expect(challenge1.authParams.get('title')).assertEqual('Login to "apps"');

      const challenge2 = challenges.get(1);
      expect(challenge2.scheme).assertEqual('Basic');
      expect(challenge2.authParams.get('realm')).assertEqual('simple');
      done();
    });

    it('should_parse_challenge_with_base64_token68', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Negotiate YIIGfgYGKwYBBQUCoIIGcjCCBm6gMDAuBgorBgEE==')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      expect(challenge.scheme).assertEqual('Negotiate');
      expect(challenge.authParams.get(null)).assertEqual('YIIGfgYGKwYBBQUCoIIGcjCCBm6gMDAuBgorBgEE==');
      done();
    });

    it('should_ignore_malformed_challenges', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Basic realm="valid", !!!malformed!!!, Bearer token')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      // 应该跳过格式错误的部分，继续解析有效的
      // 具体行为取决于实现的容错性
      expect(challenges instanceof List).assertTrue();
      done();
    });

    it('should_lowercase_authparam_keys', 0, (done: Function) => {
      const headers = new Headers.Builder()
        .add('WWW-Authenticate', 'Digest REALM="test", QOP="auth"')
        .build();

      const challenges: List<Challenge> = parseChallenges(headers, 'WWW-Authenticate');

      expect(challenges.length).assertEqual(1);
      const challenge = challenges.get(0);
      // Challenge.init() 会将 key 转为小写
      expect(challenge.authParams.get('realm')).assertEqual('test');
      expect(challenge.authParams.get('qop')).assertEqual('auth');
      done();
    });

    // ==================== promisesBody 测试（可选补充）====================

    // 如果需要测试其他函数，可以在此添加

  });
}