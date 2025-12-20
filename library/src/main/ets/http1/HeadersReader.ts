
import { Headers } from '../Headers'
import { BufferedSource } from '../okio/BufferedSource'

/**
 * Parse all headers delimited by "\r\n" until an empty line. This throws if headers exceed 256 KiB.
 */
export class HeadersReader{
  source: BufferedSource
  private static HEADER_LIMIT = 256 * 1024
  constructor(source: BufferedSource) {
    this.source = source
  }

  private headerLimit = HeadersReader.HEADER_LIMIT

  /** Read a single line counted against the header size limit. */
  async readLine(): Promise<string> {
    let line: string = await this.source.readUtf8LineStrict(this.headerLimit)
    this.headerLimit -= line.length
    return line
  }

  /** Reads headers or trailers. */
  async readHeaders(): Promise<Headers> {
    let result = new Headers.Builder()
    while (true) {
      let line = await this.readLine()
      if (line === '') break
      result.addLenientWithLine(line)
    }
    return result.build()
  }

}
