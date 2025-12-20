
import { describe, it, expect } from '@ohos/hypium'
import OkHostnameVerifier from '@harmony-lib/okhttp/src/main/ets/tls/OkHostnameVerifier'
import { cert } from '@kit.DeviceCertificateKit'
import { util } from '@kit.ArkTS'

/**
 * 测试证书 (OpenSSL 生成的真实自签名证书)
 *
 * 生成命令:
 * openssl req -x509 -newkey rsa:2048 -keyout key.pem -out cert.pem -days 3650 -nodes -config san.cnf
 *
 * SAN 内容:
 * - DNS:example.com
 * - DNS:*.example.com
 * - DNS:www.example.com
 * - IP:192.168.1.1
 * - IP:10.0.0.1
 */
const TEST_CERT_PEM = `-----BEGIN CERTIFICATE-----
MIIDHzCCAgegAwIBAgIUFTx/U+inxSubkM403+monPlZOHgwDQYJKoZIhvcNAQEL
BQAwFjEUMBIGA1UEAwwLZXhhbXBsZS5jb20wHhcNMjUxMTI3MTI0NjUzWhcNMzUx
MTI1MTI0NjUzWjAWMRQwEgYDVQQDDAtleGFtcGxlLmNvbTCCASIwDQYJKoZIhvcN
AQEBBQADggEPADCCAQoCggEBALiESwUXdJ8lUkBiIqjkKtFCFT5CDAwuuWFLm8ph
cyYsQDIPCOuiS9utKLJR2qesJ4daN0GJP2aQ+cNjGKqoW2a1ZPEGQhElmFO4EHh1
7ZK9V0NwsVpvPI2V1eul/s88sZbfEy0/0dSSjPSJ28vAM6qw3+AtUzO0om3f20s0
a6XgvNn9nvu/svn73T3iDNIQWGyKYwVdj/KWI6+aHbydNhlpump44fjCN+/UAEOw
wNxbGKyrY1FEheINyktBikYz5SGLp0u6HAl9kHbwvhhs2EsBa/NmtZFrUQX2plG6
xNv233Aj+AfhA8vsW/fEDmeMV198deMcXcKZfSRnN+vtf5kCAwEAAaNlMGMwQgYD
VR0RBDswOYILZXhhbXBsZS5jb22CDSouZXhhbXBsZS5jb22CD3d3dy5leGFtcGxl
LmNvbYcEwKgBAYcECgAAATAdBgNVHQ4EFgQU6/og44iymd567xe5g1PiPJuQA/Ew
DQYJKoZIhvcNAQELBQADggEBAGrVvrVGPMbmotZJNY6j78arK8Icn/SD3JGxUDkx
F88Q3tKQwY517ysslEuvAeJe7LjVA4qPRP/U1tyNoQOfOKY34eMwCcFRVlkomOHP
GayRdtTae6+7SY5oeS/3/79UVAYBnD+qE6EBMF1impQ1tcbOggoOJXGJJl0fqIQZ
aG3VZvt51blvy8eZ3VHkkTE0hFL9pjdn5CCIP3hq0usDroVjeFR68kHw3LkKUsjf
7IHd8JOQ5BxQbNvX7ZzXftx5J975R1l6I4axM6mEcnYpGZHL44iSbiDLd6JC95fj
GAdRtUq1960wGlpd5P0cW+T/nNE5gKzkyPLqMFsTQrbhnuQ=
-----END CERTIFICATE-----`

/**
 * 将 PEM 字符串转换为 EncodingBlob
 */
function pemToEncodingBlob(pem: string): cert.EncodingBlob {
  // 移除 PEM 头尾和换行
  const base64 = pem
    .replace(/-----BEGIN CERTIFICATE-----/g, '')
    .replace(/-----END CERTIFICATE-----/g, '')
    .replace(/\s/g, '')

  // Base64 解码
  const base64Helper = new util.Base64Helper()
  const der = base64Helper.decodeSync(base64)

  return {
    data: der,
    encodingFormat: cert.EncodingFormat.FORMAT_DER
  }
}

/**
 * OkHostnameVerifier 单元测试
 * 测试主机名验证功能，符合 RFC 2818 规范
 */
export default function OkHostnameVerifierTest() {
  describe('OkHostnameVerifierTest', () => {

    // ========== INSTANCE 测试 ==========

    it('testInstanceNotNull', 0, async (done: Function) => {
      expect(OkHostnameVerifier.INSTANCE !== null).assertTrue()
      done()
    })

    it('testInstanceIsSingleton', 0, async (done: Function) => {
      const instance1 = OkHostnameVerifier.INSTANCE
      const instance2 = OkHostnameVerifier.INSTANCE
      expect(instance1 === instance2).assertTrue()
      done()
    })

    // ========== verifyHostnamePattern 精确匹配测试 ==========

    it('testExactMatch', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const result = verifier.verifyHostnamePattern('www.example.com', 'www.example.com')
      expect(result).assertTrue()
      done()
    })

    it('testExactMatchWithTrailingDot', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // www.example.com 匹配 www.example.com.
      expect(verifier.verifyHostnamePattern('www.example.com', 'www.example.com.')).assertTrue()
      // www.example.com. 匹配 www.example.com
      expect(verifier.verifyHostnamePattern('www.example.com.', 'www.example.com')).assertTrue()
      // www.example.com. 匹配 www.example.com.
      expect(verifier.verifyHostnamePattern('www.example.com.', 'www.example.com.')).assertTrue()
      done()
    })

    it('testExactMatchCaseInsensitive', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('www.example.com', 'WWW.EXAMPLE.COM')).assertTrue()
      expect(verifier.verifyHostnamePattern('www.example.com', 'Www.Example.Com')).assertTrue()
      done()
    })

    it('testExactMatchDifferentHost', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('www.example.com', 'www.other.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('example.com', 'www.example.com')).assertFalse()
      done()
    })

    // ========== verifyHostnamePattern 通配符匹配测试 ==========

    it('testWildcardMatch', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // *.example.com 匹配 www.example.com
      expect(verifier.verifyHostnamePattern('www.example.com', '*.example.com')).assertTrue()
      // *.example.com 匹配 test.example.com
      expect(verifier.verifyHostnamePattern('test.example.com', '*.example.com')).assertTrue()
      // *.example.com 匹配 foo.example.com
      expect(verifier.verifyHostnamePattern('foo.example.com', '*.example.com')).assertTrue()
      done()
    })

    it('testWildcardNotMatchSubdomain', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // *.example.com 不匹配 sub.www.example.com（通配符不能跨越标签）
      expect(verifier.verifyHostnamePattern('sub.www.example.com', '*.example.com')).assertFalse()
      // *.example.com 不匹配 a.b.example.com
      expect(verifier.verifyHostnamePattern('a.b.example.com', '*.example.com')).assertFalse()
      done()
    })

    it('testWildcardNotMatchExactDomain', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // *.example.com 不匹配 example.com（通配符必须匹配至少一个字符）
      expect(verifier.verifyHostnamePattern('example.com', '*.example.com')).assertFalse()
      done()
    })

    it('testWildcardOnlyLeftmost', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 通配符只能在最左边的标签
      expect(verifier.verifyHostnamePattern('www.example.com', 'www.*.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.example.com', 'www.example.*')).assertFalse()
      done()
    })

    it('testWildcardMustBeOnlyCharInLabel', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 通配符必须是标签中的唯一字符
      expect(verifier.verifyHostnamePattern('www.example.com', '*www.example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.example.com', 'w*.example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.example.com', '*w.example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.example.com', 'w*w.example.com')).assertFalse()
      done()
    })

    it('testWildcardNotForSingleLabelDomain', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 单标签域名的通配符不允许
      expect(verifier.verifyHostnamePattern('localhost', '*')).assertFalse()
      expect(verifier.verifyHostnamePattern('com', '*')).assertFalse()
      done()
    })

    it('testMultipleWildcardsNotAllowed', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 多个通配符不允许
      expect(verifier.verifyHostnamePattern('www.example.com', '*.*.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.example.com', '**example.com')).assertFalse()
      done()
    })

    // ========== verifyHostnamePattern 无效输入测试 ==========

    it('testInvalidHostnameNull', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern(null, 'example.com')).assertFalse()
      done()
    })

    it('testInvalidHostnameEmpty', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('', 'example.com')).assertFalse()
      done()
    })

    it('testInvalidHostnameStartsWithDot', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('.example.com', 'example.com')).assertFalse()
      done()
    })

    it('testInvalidHostnameEndsWithDoubleDot', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('example.com..', 'example.com')).assertFalse()
      done()
    })

    it('testInvalidPatternNull', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('example.com', null)).assertFalse()
      done()
    })

    it('testInvalidPatternEmpty', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('example.com', '')).assertFalse()
      done()
    })

    it('testInvalidPatternStartsWithDot', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('example.com', '.example.com')).assertFalse()
      done()
    })

    it('testInvalidPatternEndsWithDoubleDot', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('example.com', 'example.com..')).assertFalse()
      done()
    })

    // ========== verifyHostnamePattern 边界情况测试 ==========

    it('testHostnameTooShortForPattern', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 主机名太短无法匹配模式
      expect(verifier.verifyHostnamePattern('a.com', '*.example.com')).assertFalse()
      done()
    })

    it('testWildcardWithDifferentSuffix', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 主机名后缀不匹配
      expect(verifier.verifyHostnamePattern('www.other.com', '*.example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.example.org', '*.example.com')).assertFalse()
      done()
    })

    it('testLocalhost', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('localhost', 'localhost')).assertTrue()
      done()
    })

    it('testLongHostname', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const longHostname = 'a.b.c.d.e.f.g.h.i.j.example.com'
      expect(verifier.verifyHostnamePattern(longHostname, longHostname)).assertTrue()
      expect(verifier.verifyHostnamePattern(longHostname, '*.example.com')).assertFalse()
      done()
    })

    // ========== asciiToLowercase 测试（通过 verifyHostnamePattern 间接测试）==========

    it('testAsciiToLowercaseThroughPattern', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 模式会被转换为小写
      expect(verifier.verifyHostnamePattern('www.example.com', 'WWW.EXAMPLE.COM')).assertTrue()
      expect(verifier.verifyHostnamePattern('www.example.com', '*.EXAMPLE.COM')).assertTrue()
      done()
    })

    // ========== 特殊字符测试 ==========

    it('testHostnameWithNumbers', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('www123.example.com', 'www123.example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('www123.example.com', '*.example.com')).assertTrue()
      done()
    })

    it('testHostnameWithHyphens', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('my-host.example.com', 'my-host.example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('my-host.example.com', '*.example.com')).assertTrue()
      done()
    })

    // ========== RFC 2818 合规性测试 ==========

    it('testRfc2818WildcardExample1', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // *.example.com 匹配 test.example.com
      expect(verifier.verifyHostnamePattern('test.example.com', '*.example.com')).assertTrue()
      done()
    })

    it('testRfc2818WildcardExample2', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // *.example.com 不匹配 sub.test.example.com
      expect(verifier.verifyHostnamePattern('sub.test.example.com', '*.example.com')).assertFalse()
      done()
    })

    it('testRfc2818InvalidWildcardPatterns', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // *a.example.com 不允许
      expect(verifier.verifyHostnamePattern('testa.example.com', '*a.example.com')).assertFalse()
      // a*.example.com 不允许
      expect(verifier.verifyHostnamePattern('atest.example.com', 'a*.example.com')).assertFalse()
      // a*b.example.com 不允许
      expect(verifier.verifyHostnamePattern('atestb.example.com', 'a*b.example.com')).assertFalse()
      // a.*.example.com 不允许
      expect(verifier.verifyHostnamePattern('a.test.example.com', 'a.*.example.com')).assertFalse()
      done()
    })

    // ========== 真实场景测试 ==========

    it('testRealWorldGoogleWildcard', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      expect(verifier.verifyHostnamePattern('www.google.com', '*.google.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('mail.google.com', '*.google.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('drive.google.com', '*.google.com')).assertTrue()
      done()
    })

    it('testRealWorldSubdomains', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // api.v1.example.com 匹配精确模式
      expect(verifier.verifyHostnamePattern('api.v1.example.com', 'api.v1.example.com')).assertTrue()
      // api.v1.example.com 不匹配 *.example.com
      expect(verifier.verifyHostnamePattern('api.v1.example.com', '*.example.com')).assertFalse()
      // api.v1.example.com 匹配 *.v1.example.com
      expect(verifier.verifyHostnamePattern('api.v1.example.com', '*.v1.example.com')).assertTrue()
      done()
    })

    // ========== 国际化域名（IDN）测试 ==========

    it('testPunycodeHostname', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // Punycode 编码的国际化域名
      expect(verifier.verifyHostnamePattern('xn--n3h.example.com', 'xn--n3h.example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('xn--n3h.example.com', '*.example.com')).assertTrue()
      done()
    })

    // ========== 批量验证测试 ==========

    it('testBatchValidHostnames', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 注意：verifyHostnamePattern 期望 hostname 已经是小写的（在 verifyHostname 中会先转小写）

      // 测试有效的 hostname-pattern 对
      expect(verifier.verifyHostnamePattern('example.com', 'example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('www.example.com', '*.example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('test.example.com', '*.example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('foo.bar.example.com', '*.bar.example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('example.com', 'EXAMPLE.COM')).assertTrue()
      expect(verifier.verifyHostnamePattern('example.com.', 'example.com')).assertTrue()

      done()
    })

    it('testBatchInvalidHostnames', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE

      // 测试无效的 hostname-pattern 对
      expect(verifier.verifyHostnamePattern('example.com', 'other.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('sub.www.example.com', '*.example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('example.com', '*.example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('', 'example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('example.com', '')).assertFalse()
      expect(verifier.verifyHostnamePattern('.example.com', 'example.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('example.com', '.example.com')).assertFalse()

      done()
    })

    // ========== 诊断测试：打印证书 SAN 原始数据 ==========

    it('testDiagnosticPrintRawSanData', 0, async (done: Function) => {
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)
      const x509Cert = await cert.createX509Cert(certBlob)

      const subjectAltNames = x509Cert.getSubjectAltNames()
      console.info('[Diagnostic] SubjectAltNames raw data:')

      if (subjectAltNames && subjectAltNames.data) {
        console.info('[Diagnostic] Total entries:', subjectAltNames.data.length)

        for (let i = 0; i < subjectAltNames.data.length; i++) {
          const entry = subjectAltNames.data[i]
          const hexBytes: string[] = []
          for (let j = 0; j < entry.length; j++) {
            hexBytes.push(entry[j].toString(16).padStart(2, '0'))
          }
          console.info(`[Diagnostic] Entry ${i}: tag=0x${entry[0].toString(16)}, len=${entry.length}, hex=[${hexBytes.join(' ')}]`)

          // 尝试解码为字符串
          let strValue = ''
          for (let j = 0; j < entry.length; j++) {
            if (entry[j] >= 32 && entry[j] < 127) {
              strValue += String.fromCharCode(entry[j])
            } else {
              strValue += '.'
            }
          }
          console.info(`[Diagnostic] Entry ${i} as string: "${strValue}"`)
        }
      } else {
        console.info('[Diagnostic] No SubjectAltNames found')
      }

      // 尝试使用 getItem 获取扩展数据（可能包含完整的 SAN）
      try {
        const extensions = x509Cert.getItem(cert.CertItemType.CERT_ITEM_TYPE_EXTENSIONS)
        if (extensions && extensions.data) {
          console.info('[Diagnostic] Extensions data length:', extensions.data.length)
          // 打印前 100 字节
          const hexBytes: string[] = []
          for (let j = 0; j < Math.min(extensions.data.length, 100); j++) {
            hexBytes.push(extensions.data[j].toString(16).padStart(2, '0'))
          }
          console.info('[Diagnostic] Extensions first 100 bytes:', hexBytes.join(' '))
        }
      } catch (e) {
        console.info('[Diagnostic] getItem(EXTENSIONS) error:', e)
      }

      // 同时测试 allSubjectAltNames 方法
      const allNames = await OkHostnameVerifier.allSubjectAltNames(x509Cert)
      console.info('[Diagnostic] Parsed allSubjectAltNames:', JSON.stringify(allNames))

      expect(true).assertTrue()
      done()
    })

    // ========== verifyCertificate 测试（使用真实证书）==========

    it('testVerifyCertificateWithExactDnsMatch', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 先打印诊断信息
      try {
        const x509Cert = await cert.createX509Cert(certBlob)
        const subjectAltNames = x509Cert.getSubjectAltNames()
        console.info('[Debug] SubjectAltNames exists:', subjectAltNames !== null)

        if (subjectAltNames && subjectAltNames.data) {
          console.info('[Debug] Total SAN entries:', subjectAltNames.data.length)
          for (let i = 0; i < subjectAltNames.data.length; i++) {
            const entry = subjectAltNames.data[i]
            const hexBytes: string[] = []
            for (let j = 0; j < Math.min(entry.length, 20); j++) {
              hexBytes.push(entry[j].toString(16).padStart(2, '0'))
            }
            console.info(`[Debug] Entry ${i}: len=${entry.length}, first bytes=[${hexBytes.join(' ')}]`)
          }

          // 测试 allSubjectAltNames
          const allNames = await OkHostnameVerifier.allSubjectAltNames(x509Cert)
          console.info('[Debug] Parsed allSubjectAltNames:', JSON.stringify(allNames))
        }
      } catch (e) {
        console.error('[Debug] Error:', e)
      }

      // 证书包含 DNS:example.com，应该匹配
      const result = await verifier.verifyCertificate('example.com', certBlob)
      console.info('[Debug] verifyCertificate result:', result)
      expect(result).assertTrue()
      done()
    })

    it('testVerifyCertificateWithWwwDnsMatch', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书包含 DNS:www.example.com，应该匹配
      const result = await verifier.verifyCertificate('www.example.com', certBlob)
      expect(result).assertTrue()
      done()
    })

    it('testVerifyCertificateWithWildcardDnsMatch', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书包含 DNS:*.example.com，应该匹配 test.example.com
      const result = await verifier.verifyCertificate('test.example.com', certBlob)
      expect(result).assertTrue()
      done()
    })

    it('testVerifyCertificateWithWildcardDnsMatch2', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书包含 DNS:*.example.com，应该匹配 api.example.com
      const result = await verifier.verifyCertificate('api.example.com', certBlob)
      expect(result).assertTrue()
      done()
    })

    it('testVerifyCertificateWithIpAddressMatch', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书包含 IP:192.168.1.1，应该匹配
      const result = await verifier.verifyCertificate('192.168.1.1', certBlob)
      expect(result).assertTrue()
      done()
    })

    it('testVerifyCertificateWithIpAddressMatch2', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书包含 IP:10.0.0.1，应该匹配
      // 使用 getItem(EXTENSIONS) 解析完整数据，绕过 getSubjectAltNames() 的 bug
      const result = await verifier.verifyCertificate('10.0.0.1', certBlob)
      console.info('[Test] 10.0.0.1 verification result:', result)
      expect(result).assertTrue()
      done()
    })

    it('testVerifyCertificateWithNonMatchingHostname', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书不包含 malicious.com，不应该匹配
      const result = await verifier.verifyCertificate('malicious.com', certBlob)
      expect(result).assertFalse()
      done()
    })

    it('testVerifyCertificateWithNonMatchingIp', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书不包含 8.8.8.8，不应该匹配
      const result = await verifier.verifyCertificate('8.8.8.8', certBlob)
      expect(result).assertFalse()
      done()
    })

    it('testVerifyCertificateWildcardNotMatchSubdomain', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 通配符 *.example.com 不匹配 sub.test.example.com
      const result = await verifier.verifyCertificate('sub.test.example.com', certBlob)
      expect(result).assertFalse()
      done()
    })

    it('testVerifyCertificateWithDifferentDomain', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)

      // 证书不包含 other.com
      const result = await verifier.verifyCertificate('other.com', certBlob)
      expect(result).assertFalse()
      done()
    })

    // ========== allSubjectAltNames 测试（使用真实证书）==========

    it('testAllSubjectAltNamesReturnsAllNames', 0, async (done: Function) => {
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)
      const x509Cert = await cert.createX509Cert(certBlob)

      const allNames = await OkHostnameVerifier.allSubjectAltNames(x509Cert)

      // 应该返回数组
      expect(Array.isArray(allNames)).assertTrue()

      // 证书包含 5 个 SAN: 3 个 DNS + 2 个 IP
      // DNS: example.com, *.example.com, www.example.com
      // IP: 192.168.1.1, 10.0.0.1
      console.info('[Test] allSubjectAltNames result:', JSON.stringify(allNames))
      console.info('[Test] Total count:', allNames.length)

      // 使用 getItem(EXTENSIONS) 解析后，应该返回完整的 5 个条目
      expect(allNames.length).assertEqual(5)
      done()
    })

    it('testAllSubjectAltNamesContainsDnsNames', 0, async (done: Function) => {
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)
      const x509Cert = await cert.createX509Cert(certBlob)

      const allNames = await OkHostnameVerifier.allSubjectAltNames(x509Cert)

      // 检查是否包含 DNS 名称
      const containsExampleCom = allNames.some((name: string) => name === 'example.com')
      const containsWildcard = allNames.some((name: string) => name === '*.example.com')
      const containsWww = allNames.some((name: string) => name === 'www.example.com')

      console.info('[Test] DNS names check - example.com:', containsExampleCom,
        '*.example.com:', containsWildcard,
        'www.example.com:', containsWww)

      expect(containsExampleCom).assertTrue()
      expect(containsWildcard).assertTrue()
      expect(containsWww).assertTrue()
      done()
    })

    it('testAllSubjectAltNamesContainsIpAddresses', 0, async (done: Function) => {
      const certBlob = pemToEncodingBlob(TEST_CERT_PEM)
      const x509Cert = await cert.createX509Cert(certBlob)

      const allNames = await OkHostnameVerifier.allSubjectAltNames(x509Cert)

      // 检查是否包含 IP 地址
      const containsIp1 = allNames.some((name: string) => name === '192.168.1.1')
      const containsIp2 = allNames.some((name: string) => name === '10.0.0.1')

      console.info('[Test] IP addresses check - 192.168.1.1:', containsIp1, '10.0.0.1:', containsIp2)
      console.info('[Test] All parsed names:', JSON.stringify(allNames))

      // 使用 getItem(EXTENSIONS) 解析后，两个 IP 地址都应该存在
      expect(containsIp1).assertTrue()
      expect(containsIp2).assertTrue()
      done()
    })

    // ========== 使用真实域名格式的综合测试 ==========

    it('testVerifyHostnamePatternComprehensive', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE

      // 测试真实世界的域名模式
      expect(verifier.verifyHostnamePattern('www.google.com', '*.google.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('api.google.com', '*.google.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('google.com', '*.google.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('sub.www.google.com', '*.google.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.google.com', 'www.google.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('WWW.GOOGLE.COM', 'www.google.com')).assertFalse()
      expect(verifier.verifyHostnamePattern('www.google.com', 'WWW.GOOGLE.COM')).assertTrue()
      expect(verifier.verifyHostnamePattern('localhost', 'localhost')).assertTrue()
      expect(verifier.verifyHostnamePattern('192.168.1.1', '192.168.1.1')).assertTrue()
      expect(verifier.verifyHostnamePattern('api.v1.example.com', '*.v1.example.com')).assertTrue()
      expect(verifier.verifyHostnamePattern('api.v1.example.com', '*.example.com')).assertFalse()

      done()
    })

    // ========== IP 地址作为主机名测试 ==========

    it('testIpAddressAsHostname', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // IP 地址精确匹配
      expect(verifier.verifyHostnamePattern('192.168.1.1', '192.168.1.1')).assertTrue()
      expect(verifier.verifyHostnamePattern('10.0.0.1', '10.0.0.1')).assertTrue()
      expect(verifier.verifyHostnamePattern('127.0.0.1', '127.0.0.1')).assertTrue()

      // IP 地址不同
      expect(verifier.verifyHostnamePattern('192.168.1.1', '192.168.1.2')).assertFalse()
      expect(verifier.verifyHostnamePattern('192.168.1.1', '10.0.0.1')).assertFalse()

      done()
    })

    // ========== 边界长度测试 ==========

    it('testMinimalValidHostname', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 最短有效域名
      expect(verifier.verifyHostnamePattern('a.b', 'a.b')).assertTrue()
      expect(verifier.verifyHostnamePattern('x.y', '*.y')).assertTrue()
      done()
    })

    it('testVeryLongHostname', 0, async (done: Function) => {
      const verifier = OkHostnameVerifier.INSTANCE
      // 很长的域名
      const veryLong = 'a.b.c.d.e.f.g.h.i.j.k.l.m.n.o.p.q.r.s.t.u.v.w.x.y.z.example.com'
      expect(verifier.verifyHostnamePattern(veryLong, veryLong)).assertTrue()
      expect(verifier.verifyHostnamePattern(veryLong, '*.example.com')).assertFalse()
      done()
    })
  })
}
