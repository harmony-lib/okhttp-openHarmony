/**
 * Type declarations for native library
 */
declare module 'liblibrary.so' {
  /**
   * Convert internationalized domain name (IDN) to ASCII-compatible encoding (Punycode)
   * using ICU4C library.
   *
   * @param domain - The internationalized domain name to convert
   * @returns The ASCII-compatible encoding (Punycode) of the domain name
   * @throws Error if the conversion fails
   *
   * @example
   * idnToASCII('例え.jp') // returns 'xn--r8jz45g.jp'
   * idnToASCII('中国.cn') // returns 'xn--fiqs8s.cn'
   */
  export function idnToASCII(domain: string): string;
}
