
import { Charset } from "./utils/Charset"

/**
 * An [RFC 7235][rfc_7235] challenge.
 *
 * [rfc_7235]: https://tools.ietf.org/html/rfc7235
 */
export class Challenge{

  /** Returns the authentication scheme, like `Basic`. */
  _scheme: string
  get scheme(){
    return this._scheme
  }
  _authParams: Map<string | null, string>
  get authParams(){
    return this._authParams
  }

  constructor(scheme: string, authParams: Map<string | null, string>) {
    this._scheme = scheme
    // 转换键为小写
    this._authParams = new Map<string | null, string>()
    authParams.forEach((value, key) => {
      let newKey = key === null ? null : key.toLowerCase()
      this._authParams.set(newKey, value)
    })
  }

  /**
   * Convenience method to create a Challenge with just a realm.
   */
  static withRealm(scheme: string, realm: string): Challenge {
    let authParams = new Map<string | null, string>()
    authParams.set('realm', realm)
    return new Challenge(scheme, authParams)
  }

  /**
   * Returns the auth params, including [realm] and [charset] if present, but as
   * strings. The map's keys are lowercase and should be treated case-insensitively.
   */

  /** Returns the protection space. */
  get realm(): string | undefined {
    return this._authParams.get('realm')
  }

  /** The charset that should be used to encode the credentials. */
  get charset(): Charset {
    let charset = this._authParams.get('charset')
    if (charset !== null && charset !== undefined) {
      try {
        return Charset.forName(charset)
      } catch (ignore) {
      }
    }
    return Charset.forName('iso-8859-1')
  }

  /** Returns a copy of this Challenge that expects a credential encoded with [charset]. */
  withCharset(charset: Charset): Challenge {
    // 创建一个新的 Map 副本，不修改原始 authParams
    let newAuthParams = new Map<string | null, string>()
    this._authParams.forEach((value, key) => {
      newAuthParams.set(key, value)
    })
    newAuthParams.set('charset', charset.name())
    return new Challenge(this._scheme, newAuthParams)
  }

  equals(other?: unknown): boolean {
    if (other === null || other === undefined) return false
    if (!(other instanceof Challenge)) return false
    if (other.scheme !== this._scheme) return false
    // 比较 Map 内容
    return this.mapsEqual(this._authParams, other.authParams)
  }

  private mapsEqual(a: Map<string | null, string>, b: Map<string | null, string>): boolean {
    if (a.size !== b.size) return false
    for (const [key, value] of a) {
      if (!b.has(key) || b.get(key) !== value) return false
    }
    return true
  }


  toString(): string {
    return `${this._scheme} authParams=${JSON.stringify(Object.fromEntries(this._authParams))}`
  }
}
