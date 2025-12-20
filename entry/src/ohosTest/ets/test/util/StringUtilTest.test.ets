
import { describe, it, expect } from '@ohos/hypium'
import {
  toCanonicalHost,
  canParseAsIpAddress,
  isAscii,
  indexOfControlOrNonAscii,
  trimSubstring,
  indexOfFirstNonAsciiWhitespace,
  indexOfLastNonAsciiWhitespace,
  delimiterOffset,
  toNonNegativeInt,
  indexOfNonWhitespace,
  toHttpDateOrNull,
  regionMatches
} from '@harmony-lib/okhttp/src/main/ets/utils/StringUtil'

export default function StringUtilTest() {
  describe('StringUtilTest', () => {
    it('should_convert_simple_ascii_hostname', 0, async (done: Function) => {
      const result = toCanonicalHost('example.com')
      expect(result).assertEqual('example.com')
      done()
    })

    it('should_convert_uppercase_to_lowercase', 0, async (done: Function) => {
      const result = toCanonicalHost('EXAMPLE.COM')
      expect(result).assertEqual('example.com')
      done()
    })

    it('should_convert_mixed_case_to_lowercase', 0, async (done: Function) => {
      const result = toCanonicalHost('ExAmPlE.CoM')
      expect(result).assertEqual('example.com')
      done()
    })

    it('should_handle_subdomain', 0, async (done: Function) => {
      const result = toCanonicalHost('www.example.com')
      expect(result).assertEqual('www.example.com')
      done()
    })

    it('should_handle_deep_subdomain', 0, async (done: Function) => {
      const result = toCanonicalHost('a.b.c.example.com')
      expect(result).assertEqual('a.b.c.example.com')
      done()
    })

    // IDN (国际化域名) 测试 - 中文域名
    it('should_convert_chinese_domain_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('中文.com')
      // 中文 的 Punycode 编码是 xn--fiq228c
      expect(result).assertEqual('xn--fiq228c.com')
      done()
    })

    it('should_convert_chinese_full_domain_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('测试.中国')
      // 测试 -> xn--0zwm56d, 中国 -> xn--fiqs8s
      expect(result).assertEqual('xn--0zwm56d.xn--fiqs8s')
      done()
    })

    it('should_convert_chinese_subdomain_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('子域名.example.com')
      expect(result).assertEqual('xn--eqrt2grvd.example.com')
      done()
    })

    // IDN 测试 - 日文域名
    it('should_convert_japanese_domain_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('日本語.jp')
      // 日本語 的 Punycode 编码
      expect(result).assertEqual('xn--wgv71a119e.jp')
      done()
    })

    // IDN 测试 - 韩文域名
    it('should_convert_korean_domain_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('한국.kr')
      // 한국 的 Punycode 编码
      expect(result).assertEqual('xn--3e0b707e.kr')
      done()
    })

    // IDN 测试 - 德语特殊字符
    it('should_convert_german_umlaut_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('münchen.de')
      // münchen 的 Punycode 编码
      expect(result).assertEqual('xn--mnchen-3ya.de')
      done()
    })

    // IDN 测试 - 俄语域名
    it('should_convert_russian_domain_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('пример.рф')
      expect(result != null).assertTrue()
      expect(result!.startsWith('xn--')).assertTrue()
      done()
    })

    // IDN 测试 - 阿拉伯语域名
    it('should_convert_arabic_domain_to_punycode', 0, async (done: Function) => {
      const result = toCanonicalHost('مثال.مصر')
      expect(result != null).assertTrue()
      expect(result!.includes('xn--')).assertTrue()
      done()
    })

    // IDN 测试 - 混合 ASCII 和非 ASCII
    it('should_handle_mixed_ascii_and_unicode', 0, async (done: Function) => {
      const result = toCanonicalHost('test测试.example.com')
      expect(result != null).assertTrue()
      expect(result!.includes('xn--')).assertTrue()
      expect(result!.includes('example.com')).assertTrue()
      done()
    })

    // IPv6 地址测试
    it('should_handle_ipv6_address', 0, async (done: Function) => {
      const result = toCanonicalHost('::1')
      expect(result).assertEqual('::1')
      done()
    })

    it('should_handle_ipv6_full_address', 0, async (done: Function) => {
      const result = toCanonicalHost('2001:0db8:85a3:0000:0000:8a2e:0370:7334')
      expect(result != null).assertTrue()
      done()
    })

    it('should_handle_ipv6_with_brackets', 0, async (done: Function) => {
      const result = toCanonicalHost('[::1]')
      expect(result).assertEqual('::1')
      done()
    })

    it('should_handle_ipv6_localhost', 0, async (done: Function) => {
      const result = toCanonicalHost('[0:0:0:0:0:0:0:1]')
      expect(result).assertEqual('::1')
      done()
    })

    // 无效输入测试
    it('should_return_null_for_empty_string', 0, async (done: Function) => {
      const result = toCanonicalHost('')
      expect(result).assertNull()
      done()
    })

    it('should_return_null_for_invalid_characters', 0, async (done: Function) => {
      const result = toCanonicalHost('example .com')
      expect(result).assertNull()
      done()
    })

    it('should_return_null_for_hostname_with_slash', 0, async (done: Function) => {
      const result = toCanonicalHost('example/com')
      expect(result).assertNull()
      done()
    })

    it('should_return_null_for_hostname_with_at_sign', 0, async (done: Function) => {
      const result = toCanonicalHost('user@example.com')
      expect(result).assertNull()
      done()
    })

    it('should_return_null_for_hostname_with_hash', 0, async (done: Function) => {
      const result = toCanonicalHost('example#com')
      expect(result).assertNull()
      done()
    })

    it('should_return_null_for_hostname_with_question_mark', 0, async (done: Function) => {
      const result = toCanonicalHost('example?com')
      expect(result).assertNull()
      done()
    })

    // 边界情况测试
    it('should_handle_single_character_domain', 0, async (done: Function) => {
      const result = toCanonicalHost('a.com')
      expect(result).assertEqual('a.com')
      done()
    })

    it('should_handle_numeric_domain', 0, async (done: Function) => {
      const result = toCanonicalHost('123.com')
      expect(result).assertEqual('123.com')
      done()
    })

    it('should_handle_hyphenated_domain', 0, async (done: Function) => {
      const result = toCanonicalHost('my-example.com')
      expect(result).assertEqual('my-example.com')
      done()
    })

    it('should_handle_localhost', 0, async (done: Function) => {
      const result = toCanonicalHost('localhost')
      expect(result).assertEqual('localhost')
      done()
    })

    it('should_return_true_for_valid_ipv4', 0, async (done: Function) => {
      expect(canParseAsIpAddress('192.168.1.1')).assertTrue()
      done()
    })

    it('should_return_true_for_ipv4_zeros', 0, async (done: Function) => {
      expect(canParseAsIpAddress('0.0.0.0')).assertTrue()
      done()
    })

    it('should_return_true_for_ipv4_max', 0, async (done: Function) => {
      expect(canParseAsIpAddress('255.255.255.255')).assertTrue()
      done()
    })

    it('should_return_true_for_localhost_ip', 0, async (done: Function) => {
      expect(canParseAsIpAddress('127.0.0.1')).assertTrue()
      done()
    })

    it('should_return_false_for_invalid_octet', 0, async (done: Function) => {
      expect(canParseAsIpAddress('256.1.1.1')).assertFalse()
      done()
    })

    it('should_return_false_for_hostname', 0, async (done: Function) => {
      expect(canParseAsIpAddress('example.com')).assertFalse()
      done()
    })

    it('should_return_false_for_ipv6', 0, async (done: Function) => {
      expect(canParseAsIpAddress('::1')).assertFalse()
      done()
    })

    it('should_return_false_for_incomplete_ip', 0, async (done: Function) => {
      expect(canParseAsIpAddress('192.168.1')).assertFalse()
      done()
    })

    it('should_return_false_for_empty_string', 0, async (done: Function) => {
      expect(canParseAsIpAddress('')).assertFalse()
      done()
    })

    it('should_return_true_for_ascii_string', 0, async (done: Function) => {
      expect(isAscii('hello world')).assertTrue()
      done()
    })

    it('should_return_true_for_empty_string', 0, async (done: Function) => {
      expect(isAscii('')).assertTrue()
      done()
    })

    it('should_return_true_for_numbers', 0, async (done: Function) => {
      expect(isAscii('12345')).assertTrue()
      done()
    })

    it('should_return_true_for_special_ascii_chars', 0, async (done: Function) => {
      expect(isAscii('!@#$%^&*()')).assertTrue()
      done()
    })

    it('should_return_false_for_chinese', 0, async (done: Function) => {
      expect(isAscii('中文')).assertFalse()
      done()
    })

    it('should_return_false_for_emoji', 0, async (done: Function) => {
      expect(isAscii('hello 😀')).assertFalse()
      done()
    })

    it('should_return_false_for_mixed_content', 0, async (done: Function) => {
      expect(isAscii('hello中文')).assertFalse()
      done()
    })


    it('should_return_minus1_for_ascii_string', 0, async (done: Function) => {
      expect(indexOfControlOrNonAscii('hello')).assertEqual(-1)
      done()
    })

    it('should_return_index_of_control_char', 0, async (done: Function) => {
      expect(indexOfControlOrNonAscii('hel\nlo')).assertEqual(3)
      done()
    })

    it('should_return_index_of_non_ascii', 0, async (done: Function) => {
      expect(indexOfControlOrNonAscii('hel中lo')).assertEqual(3)
      done()
    })

    it('should_return_0_for_leading_control', 0, async (done: Function) => {
      expect(indexOfControlOrNonAscii('\x00hello')).assertEqual(0)
      done()
    })

    it('should_return_minus1_for_empty_string', 0, async (done: Function) => {
      expect(indexOfControlOrNonAscii('')).assertEqual(-1)
      done()
    })


    it('should_trim_whitespace', 0, async (done: Function) => {
      expect(trimSubstring('  hello  ')).assertEqual('hello')
      done()
    })

    it('should_trim_with_start_index', 0, async (done: Function) => {
      expect(trimSubstring('  hello  ', 2)).assertEqual('hello')
      done()
    })

    it('should_trim_with_range', 0, async (done: Function) => {
      expect(trimSubstring('  hello  ', 0, 7)).assertEqual('hello')
      done()
    })

    it('should_handle_tabs', 0, async (done: Function) => {
      expect(trimSubstring('\thello\t')).assertEqual('hello')
      done()
    })

    it('should_handle_empty_result', 0, async (done: Function) => {
      expect(trimSubstring('   ')).assertEqual('')
      done()
    })


    it('should_find_delimiter', 0, async (done: Function) => {
      expect(delimiterOffset('hello:world', ':')).assertEqual(5)
      done()
    })

    it('should_return_endIndex_if_not_found', 0, async (done: Function) => {
      expect(delimiterOffset('helloworld', ':')).assertEqual(10)
      done()
    })

    it('should_find_from_startIndex', 0, async (done: Function) => {
      expect(delimiterOffset('a:b:c', ':', 2)).assertEqual(3)
      done()
    })

    it('should_respect_endIndex', 0, async (done: Function) => {
      expect(delimiterOffset('a:b:c', ':', 0, 2)).assertEqual(1)
      done()
    })


    it('should_parse_positive_number', 0, async (done: Function) => {
      expect(toNonNegativeInt('123', -1)).assertEqual(123)
      done()
    })

    it('should_return_default_for_negative', 0, async (done: Function) => {
      expect(toNonNegativeInt('-5', -1)).assertEqual(-1)
      done()
    })

    it('should_return_default_for_invalid', 0, async (done: Function) => {
      expect(toNonNegativeInt('abc', -1)).assertEqual(-1)
      done()
    })

    it('should_parse_zero', 0, async (done: Function) => {
      expect(toNonNegativeInt('0', -1)).assertEqual(0)
      done()
    })


    it('should_return_0_for_no_leading_whitespace', 0, async (done: Function) => {
      expect(indexOfNonWhitespace('hello')).assertEqual(0)
      done()
    })

    it('should_skip_spaces', 0, async (done: Function) => {
      expect(indexOfNonWhitespace('  hello')).assertEqual(2)
      done()
    })

    it('should_skip_tabs', 0, async (done: Function) => {
      expect(indexOfNonWhitespace('\t\thello')).assertEqual(2)
      done()
    })

    it('should_return_length_for_all_whitespace', 0, async (done: Function) => {
      expect(indexOfNonWhitespace('   ')).assertEqual(3)
      done()
    })

    it('should_start_from_startIndex', 0, async (done: Function) => {
      expect(indexOfNonWhitespace('hello world', 5)).assertEqual(6)
      done()
    })


    it('should_parse_valid_http_date', 0, async (done: Function) => {
      const date = toHttpDateOrNull('Wed, 21 Oct 2015 07:28:00 GMT')
      expect(date != null).assertTrue()
      expect(date!.getUTCFullYear()).assertEqual(2015)
      expect(date!.getUTCMonth()).assertEqual(9) // October is 9
      expect(date!.getUTCDate()).assertEqual(21)
      done()
    })

    it('should_return_null_for_undefined', 0, async (done: Function) => {
      expect(toHttpDateOrNull(undefined)).assertNull()
      done()
    })

    it('should_return_null_for_invalid_date', 0, async (done: Function) => {
      expect(toHttpDateOrNull('not a date')).assertNull()
      done()
    })


    it('should_match_equal_regions', 0, async (done: Function) => {
      expect(regionMatches('hello', 0, 'hello', 0, 5)).assertTrue()
      done()
    })

    it('should_match_partial_regions', 0, async (done: Function) => {
      expect(regionMatches('hello world', 6, 'world', 0, 5)).assertTrue()
      done()
    })

    it('should_return_false_for_different_regions', 0, async (done: Function) => {
      expect(regionMatches('hello', 0, 'world', 0, 5)).assertFalse()
      done()
    })

    it('should_return_false_for_negative_offset', 0, async (done: Function) => {
      expect(regionMatches('hello', -1, 'hello', 0, 5)).assertFalse()
      done()
    })

    it('should_return_false_for_out_of_bounds', 0, async (done: Function) => {
      expect(regionMatches('hello', 0, 'hello', 0, 10)).assertFalse()
      done()
    })

  })
}
