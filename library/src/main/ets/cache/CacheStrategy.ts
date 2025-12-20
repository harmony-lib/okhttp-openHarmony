import { Request } from '../Request'
import { Response } from '../Response'
import { http } from '@kit.NetworkKit'
import { maxOf, minOf } from '../utils/NumberUtils'
import { TimeUnit } from '../utils/TimeUnit'
import { StatusLine } from '../http/StatusLine'

export class CacheStrategy {
  _networkRequest: Request | null
  _cacheResponse: Response | null

  constructor(networkRequest: Request | null, cacheResponse: Response | null) {
    this._networkRequest = networkRequest
    this._cacheResponse = cacheResponse
  }

  static isCacheable(response: Response, request: Request): boolean {
    let responseCode = -1
    responseCode = response.code
    switch (responseCode) {
      case http.ResponseCode.OK: //HTTP_OK
      case http.ResponseCode.NOT_AUTHORITATIVE: //HTTP_NOT_AUTHORITATIVE
      case http.ResponseCode.NO_CONTENT: //HTTP_NO_CONTENT
      case http.ResponseCode.MULT_CHOICE: //HTTP_MULT_CHOICE
      case http.ResponseCode.MOVED_PERM: //HTTP_MOVED_PERM
      case http.ResponseCode.NOT_FOUND: //HTTP_NOT_FOUND
      case http.ResponseCode.BAD_METHOD: //HTTP_BAD_METHOD
      case http.ResponseCode.GONE: //HTTP_GONE
      case http.ResponseCode.REQ_TOO_LONG: //HTTP_REQ_TOO_LONG
      case http.ResponseCode.NOT_IMPLEMENTED: //HTTP_NOT_IMPLEMENTED
      case StatusLine.HTTP_PERM_REDIRECT: //HTTP_PERM_REDIRECT
        // These codes can be cached unless headers forbid it.
        break

      case http.ResponseCode.MOVED_TEMP:
      case StatusLine.HTTP_TEMP_REDIRECT:
        if (response.header("Expires") === null &&
          response.cacheControl.maxAgeSeconds === -1 &&
          !response.cacheControl.isPublic &&
          !response.cacheControl.isPrivate) {
          return false
        }
        break
      default:
        return false
    }

    return !response.cacheControl.noStore && !request.cacheControl.noStore
  }
}

export class Factory {
  nowMillis: number
  request: Request
  cacheResponse: Response | null
  requestHeader: string
  /** The server's time when the cached response was served, if known. */
  private servedDate: number | null = null
  private servedDateString: string | null = null
  /** The last modified date of the cached response, if known. */
  private lastModified: number | null = null
  private lastModifiedString: string | null = null
  /**
   * The expiration date of the cached response, if known. If both this field and the max age are
   * set, the max age is preferred.
   */
  private expires: number | null = null
  /**
   * Extension header set by HttpClient specifying the timestamp when the cached HTTP request was
   * first initiated.
   */
  private sentRequestMillis = 0
  /**
   * Extension header set by HttpClient specifying the timestamp when the cached HTTP response was
   * first received.
   */
  private receivedResponseMillis = 0
  /** Etag of the cached response. */
  private etag: string | null = null
  /** Age of the cached response. */
  private ageSeconds = -1

  constructor(nowMillis: number, _request: Request, cacheResponse: Response | null) {
    this.nowMillis = nowMillis
    this.request = _request
    this.cacheResponse = cacheResponse

    if (cacheResponse !== null && cacheResponse !== undefined) {
      this.sentRequestMillis = cacheResponse.sentRequestAtMillis
      this.receivedResponseMillis = cacheResponse.receivedResponseAtMillis
      let headers = cacheResponse.headers
      for (let i = 0; i < headers.size; i++) {
        let fieldName = headers.name(i)
        let value = headers.value(i)
        if ("Date".toLowerCase() === fieldName.toLowerCase()) {
          this.servedDate = Date.parse(value)
          this.servedDateString = value
        } else if ("Expires".toLowerCase() === fieldName.toLowerCase()) {
          this.expires = Date.parse(value)
        } else if ("Last-Modified".toLowerCase() === fieldName.toLowerCase()) {
          const parsed = Date.parse(value)
          this.lastModified = isNaN(parsed) ? null : parsed  // 解析失败时设置为 null
          this.lastModifiedString = value
        } else if ("ETag".toLowerCase() === fieldName.toLowerCase()) {
          this.etag = value
        } else if ("Age".toLowerCase() === fieldName.toLowerCase()) {
          this.ageSeconds = this.toNonNegativeInt(value, -1)
        }
      }
    }
  }

  /** Returns a strategy to satisfy [request] using [cacheResponse]. */
  compute(): CacheStrategy {
    let candidate = this.computeCandidate()
    // We're forbidden from using the network and the cache is insufficient.
    if ((candidate._networkRequest !== null && candidate._networkRequest !== undefined) && this.request.cacheControl.onlyIfCached) {
      return new CacheStrategy(null, null)
    }
    return candidate
  }

  /**
   * Returns true if computeFreshnessLifetime used a heuristic. If we used a heuristic to serve a
   * cached response older than 24 hours, we are required to attach a warning.
   */
  private isFreshnessLifetimeHeuristic(): boolean {
    return this.cacheResponse?.cacheControl.maxAgeSeconds  === -1 && (this.expires === null || this.expires === undefined)
  }

  /**
   * Parses a string to a non-negative integer, returning defaultValue if parsing fails or result is negative.
   */
  private toNonNegativeInt(value: string, defaultValue: number): number {
    try {
      const result = Number(value)
      return (result >= 0 && !isNaN(result)) ? Math.floor(result) : defaultValue
    } catch (e) {
      return defaultValue
    }
  }

  //检查缓存候选响应，如果需要的话讲修改原始请求的报头
  private computeCandidate(): CacheStrategy {
    // No cached response.
    if (this.cacheResponse === null || this.cacheResponse === undefined) {
      return new CacheStrategy(this.request, null)
    }

    // Drop the cached response if it's missing a required handshake.
    if (this.request.isHttps && (this.cacheResponse.handshake === null || this.cacheResponse.handshake === undefined)) {
      return new CacheStrategy(this.request, null)
    }

    // If this response shouldn't have been stored, it should never be used as a response source.
    // This check should be redundant as long as the persistence store is well-behaved and the
    // rules are constant.
    if (!CacheStrategy.isCacheable(this.cacheResponse, this.request)) {
      return new CacheStrategy(this.request, null)
    }

    let requestCaching = this.request.cacheControl
    if (requestCaching.noCache || this.hasConditions(this.request)) {
      return new CacheStrategy(this.request, null)
    }

    let responseCaching = this.cacheResponse.cacheControl

    let ageMillis = this.cacheResponseAge()
    let freshMillis = this.computeFreshnessLifetime()

    if (requestCaching.maxAgeSeconds != -1) {
      freshMillis = minOf(freshMillis, TimeUnit.SECONDS.toMillis(requestCaching.maxAgeSeconds))
    }

    let minFreshMillis: number = 0
    if (requestCaching.minFreshSeconds != -1) {
      minFreshMillis = TimeUnit.SECONDS.toMillis(requestCaching.minFreshSeconds)
    }

    let maxStaleMillis: number = 0
    if (!responseCaching.mustRevalidate && requestCaching.maxStaleSeconds != -1) {
      maxStaleMillis = TimeUnit.SECONDS.toMillis(requestCaching.maxStaleSeconds)
    }

    if (!responseCaching.noCache && ageMillis + minFreshMillis < freshMillis + maxStaleMillis) {
      let builder = this.cacheResponse.newBuilder()
      if (ageMillis + minFreshMillis >= freshMillis) {
        builder.addHeader("Warning", "110 HttpURLConnection \"Response is stale\"")
      }
      let oneDayMillis = 24 * 60 * 60 * 1000
      if (ageMillis > oneDayMillis && this.isFreshnessLifetimeHeuristic()) {
        builder.addHeader("Warning", "113 HttpURLConnection \"Heuristic expiration\"")
      }
      return new CacheStrategy(null, builder.build())
    }

    // Find a condition to add to the request. If the condition is satisfied, the response body
    // will not be transmitted.
    let conditionName: string
    let conditionValue: string | null
    
    if (this.etag !== null){
      conditionName = "If-None-Match"
      conditionValue = this.etag
    }else if (this.lastModified !== null){
      conditionName = "If-Modified-Since"
      conditionValue = this.lastModifiedString
    }else if (this.servedDate !== null){
      conditionName = "If-Modified-Since"
      conditionValue = this.servedDateString
    }else{
      return new CacheStrategy(this.request, null) // No condition! Make a regular request.
    }

    let conditionalRequestHeaders = this.request.headers.newBuilder()
    conditionalRequestHeaders.addLenient(conditionName, conditionValue!!)

    let conditionalRequest = this.request.newBuilder()
      .headers(conditionalRequestHeaders.build())
      .build()
    return new CacheStrategy(conditionalRequest, this.cacheResponse)
  }

  /**
   * Returns the number of milliseconds that the response was fresh for, starting from the served
   * date.
   */
  private computeFreshnessLifetime(): number {
    let responseCaching = this.cacheResponse.cacheControl
    if (responseCaching.maxAgeSeconds != -1) {
      return TimeUnit.SECONDS.toMillis(responseCaching.maxAgeSeconds)
    }

    let expires = this.expires
    if (expires !== null && expires !== undefined) {
      let servedMillis = this.servedDate ?? this.receivedResponseMillis
      let delta = expires - servedMillis
      return delta > 0 ? delta : 0
    }

    if (this.lastModified !== null && this.cacheResponse.request.url.query === null) {
      // As recommended by the HTTP RFC and implemented in Firefox, the max age of a document
      // should be defaulted to 10% of the document's age at the time it was served. Default
      // expiration dates aren't used for URIs containing a query.
      let servedMillis = this.servedDate ?? this.sentRequestMillis
      let delta = servedMillis - this.lastModified
      return delta > 0 ? delta / 10 : 0
    }

    return 0
  }

  /**
   * Returns the current age of the response, in milliseconds. The calculation is specified by RFC
   * 7234, 4.2.3 Calculating Age.
   */
  private cacheResponseAge(): number {
    let servedDate = this.servedDate
    let apparentReceivedAge: number = 0
    if (servedDate !== null && servedDate !== undefined) {
      apparentReceivedAge = maxOf(0, this.receivedResponseMillis - servedDate)
    }
    let receivedAge: number = apparentReceivedAge
    if (this.ageSeconds !== -1) {

      receivedAge = maxOf(apparentReceivedAge, TimeUnit.SECONDS.toMillis(this.ageSeconds))
    }

    let responseDuration = this.receivedResponseMillis - this.sentRequestMillis
    let residentDuration = this.nowMillis - this.receivedResponseMillis
    return receivedAge + responseDuration + residentDuration
  }

  /**
   * Returns true if the request contains conditions that save the server from sending a response
   * that the client has locally. When a request is enqueued with its own conditions, the built-in
   * response cache won't be used.
   */
  private hasConditions(request: Request): boolean {
    return request.header("If-Modified-Since") !== null || request.header("If-None-Match") !== null
  }
}