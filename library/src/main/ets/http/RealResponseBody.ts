
import { MediaType } from "../MediaType"
import { Source } from "../okio/Source"
import { ResponseBody } from "../ResponseBody"

export class RealResponseBody extends ResponseBody{ // : ResponseBody()
  /**
   * Use a string to avoid parsing the content type until needed. This also defers problems caused
   * by malformed content types.
   */
  private _contentTypeString?: string
  private _contentLength: number
  private _source: Source
  constructor(contentTypeString: string, contentLength: number, source: Source) {
    super()
    this._contentTypeString = contentTypeString
    this._contentLength = contentLength
    this._source = source
  }

  contentLength(): number {
    return this._contentLength
  }

  contentType(): MediaType | null{
    if (this._contentTypeString === null || this._contentTypeString === undefined) {
      return null
    }
    return MediaType.toMediaTypeOrNull(this._contentTypeString)
  }

  source(): Source {
    return this._source
  }
}
