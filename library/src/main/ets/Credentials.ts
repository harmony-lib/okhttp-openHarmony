
import { Charset } from "./utils/Charset"
import { buffer, util } from "@kit.ArkTS"

/** Factory for HTTP authorization credentials. */

export class Credentials{
  static basic(username: string, password: string, charset: Charset = Charset.forName("iso-8859-1")): string{
    let usernameAndPassword = `${username}:${password}`
    let encoded = new util.TextEncoder(charset.name()).encodeInto(usernameAndPassword)
    let base64ed = buffer.from(encoded).toString('base64')
    return `Basic ${base64ed}`
  }
}