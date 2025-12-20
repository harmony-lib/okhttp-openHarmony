import { RealCall } from "../connection/RealCall"
import { Chain, Interceptor } from "../Interceptor"
import { Response } from "../Response"
import { EventListenerNONE } from '../EventListener'
import { Protocol } from "../Protocol"
import { http } from "@kit.NetworkKit"
import { HttpMethod } from "../http/HttpMethod"
import { Headers } from "../Headers"
import { EMPTY_RESPONSE } from "../utils/Utils"
import { promisesBody } from "../http/HttpHeaders"
import { Cache } from "../Cache"
import { CacheStrategy, Factory } from "./CacheStrategy"
import { RealResponseBody } from "../http/RealResponseBody"
import { CacheRequest } from "./CacheRequest"
import { Source } from "../okio/Source"
import { BufferedSource } from "../okio/BufferedSource"
import { DISCARD_STREAM_TIMEOUT_MILLIS } from "../http/ExchangeCodec"
import { gunzipSync } from "fflate"
import { buffer } from "@kit.ArkTS"
import { LogUtil } from "../utils/LogUtils"
import { Timeout } from "../okio/Timeout"

/** Serves requests from the cache and writes responses to the cache. */
export class CacheInterceptor implements Interceptor {
  cache: Cache | null
  constructor(cache?: Cache) {
    this.cache = cache
  }
  // @Throws(IOException::class)
  async intercept(chain: Chain): Promise<Response> {
    let call = chain.call()
    let cacheCandidate = this.cache ? this.cache.get(chain.request()) : null

    let now = Date.now()

    let strategy = new Factory(now, chain.request(), cacheCandidate).compute()
    let networkRequest = strategy._networkRequest
    let cacheResponse = strategy._cacheResponse

    this.cache?.trackResponse(strategy)
    let listener = (call as RealCall)?.eventListener ?? EventListenerNONE

    if (cacheCandidate !== null && cacheResponse === null) {
      // The cache candidate wasn't applicable. Close it.
      cacheCandidate.body?.close()
    }

    // If we're forbidden from using the network and the cache is insufficient, fail.
    if (networkRequest === null && cacheResponse === null) {
      let response = new Response.Builder()
        .request(chain.request())
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.GATEWAY_TIMEOUT)
        .message("Unsatisfiable Request (only-if-cached)")
        .body(EMPTY_RESPONSE)
        .sentRequestAtMillis(-1)
        .receivedResponseAtMillis(Date.now())
        .build()
      listener.satisfactionFailure(call, response)
      return response
    }

    // If we don't need the network, we're done.
    if (networkRequest === null) {
      LogUtil.log("命中Cache")
      let response = cacheResponse!!.newBuilder()
        .cacheResponse(CacheInterceptor.stripBody(cacheResponse))
        .build()
      listener.cacheHit(call, response)
      return response
    }

    if (cacheResponse !== null && cacheResponse !== undefined) {
      listener.cacheConditionalHit(call, cacheResponse)
    } else if (this.cache !== null && this.cache !== undefined) {
      listener.cacheMiss(call)
    }

    var networkResponse: Response | null = null
    try {
      networkResponse = await chain.proceed(networkRequest)
    } finally {
      // If we're crashing on I/O or otherwise, don't leak the cache body.
      if (networkResponse === null && cacheCandidate !== null) {
        cacheCandidate.body?.close()
      }
    }

    // If we have a cache response too, then we're doing a conditional get.
    if (cacheResponse !== null) {
      if (networkResponse?.code === http.ResponseCode.NOT_MODIFIED) {
        let response = cacheResponse.newBuilder()
          .headers(CacheInterceptor.combine(cacheResponse.headers, networkResponse.headers))
          .sentRequestAtMillis(networkResponse.sentRequestAtMillis)
          .receivedResponseAtMillis(networkResponse.receivedResponseAtMillis)
          .cacheResponse(CacheInterceptor.stripBody(cacheResponse))
          .networkResponse(CacheInterceptor.stripBody(networkResponse))
          .build()

        networkResponse.body!!.close()

        // Update the cache after combining headers but before stripping the
        // Content-Encoding header (as performed by initContentStream()).
        this.cache!!.trackConditionalCacheHit()
        this.cache.update(cacheResponse, response)
        listener.cacheHit(call, response)
        return response
      } else {
        cacheResponse.body?.close()
      }
    }

    let response = networkResponse!!.newBuilder()
      .cacheResponse(CacheInterceptor.stripBody(cacheResponse))
      .networkResponse(CacheInterceptor.stripBody(networkResponse))
      .build()

    if (this.cache !== null && this.cache !== undefined) {
      if (promisesBody(response) && CacheStrategy.isCacheable(response, networkRequest)) {
        // Offer this request to the cache.
        let cacheRequest = this.cache.put(response)
        let result = this.cacheWritingResponse(cacheRequest, response)
        if (cacheResponse !== null && cacheResponse !== undefined) {
          // This will log a conditional cache miss only.
          listener.cacheMiss(call)
        }
        return result
      }

      if (HttpMethod.invalidatesCache(networkRequest.method)) {
        try {
          this.cache.remove(networkRequest)
        } catch (_) { //IOException
          // The cache cannot be written.
        }
      }
    }

    return response
  }

  /**
   * Returns a new source that writes bytes to [cacheRequest] as they are read by the source
   * consumer. This is careful to discard bytes left over when the stream is closed; otherwise we
   * may never exhaust the source stream and therefore not complete the cached response.
   */
  // @Throws(IOException::class)
  private cacheWritingResponse(cacheRequest: CacheRequest | null, response: Response): Response {
    // Some apps return a null body; for compatibility we treat that like a null cache request.
    if (cacheRequest === null) return response
    let cacheBodyUnbuffered = cacheRequest.body()

    let source = response.body.source()
    let cacheBody = cacheBodyUnbuffered
    class temp implements Source{
      timeout(): Timeout {
        return source.timeout()
      }
      private cacheRequestClosed = false
      _isGzip: boolean = false
      async read(sink: Uint8Array, byteCount: number): Promise<number> {
        let bytesRead: number
        try {
          bytesRead = await source.read(sink, byteCount)
        } catch (e) {
          if (!this.cacheRequestClosed) {
            this.cacheRequestClosed = true
            cacheRequest.abort() // Failed to write a complete cache response.
          }
          throw e
        }

        if (bytesRead == -1) {
          if (!this.cacheRequestClosed) {
            this.cacheRequestClosed = true
            cacheBody.close() // The cache response is complete!
          }
          return -1
        }
        cacheBody.write(sink.slice(0, bytesRead), bytesRead)
        // sink.copyTo(cacheBody.buffer, sink.size - bytesRead, bytesRead)
        // cacheBody.emitCompleteSegments()
        cacheBody.flush()
        return bytesRead
      }

      close(): void {
        if (!this.cacheRequestClosed &&
          !this.discard(DISCARD_STREAM_TIMEOUT_MILLIS)) {
          this.cacheRequestClosed = true
          cacheRequest.abort()
        }
        source.close()
      }

      private discard(timeout: number): boolean {
        this.skipAll()
        return true;
      }


      set isGzip(value: boolean) {
        this._isGzip = value
      }

      Stream(callback: (chunk: Uint8Array, complete?: boolean | undefined, error?: Error | undefined) => void): void {
        throw new Error("Method not implemented.")
      }

      readBytes(): Promise<Uint8Array> {
        throw new Error("Method not implemented.")
      }

      async readString(): Promise<string> {
        let resString: Uint8Array[] = []
        let temp = new Uint8Array(8192);
        while (true){
          let bytesRead = await this.read(temp,8192)
          if (bytesRead === -1) {
            break
          }
          resString.push(temp.slice(0,bytesRead))
          temp = new Uint8Array(8192);
        }
        let res = new Uint8Array(buffer.concat(resString).buffer)
        if (this._isGzip) {
          res = gunzipSync(res) as Uint8Array
        }
        return buffer.from(res).toString()
      }

      buffer(): BufferedSource {
        throw new Error("Method not implemented.")
      }

      skipAll(): void {
        return
      }
    }
    let cacheWritingSource = new temp()
    let contentType = response.header("Content-Type")
    let contentLength = response.body.contentLength()
    return response.newBuilder()
      .body(new RealResponseBody(contentType, contentLength, cacheWritingSource))
      .build()
  }

  static stripBody(response: Response | null): Response | null {
    if ((response !== null && response !== undefined) && (response?.body !== null && response?.body !== undefined)){
      return response.newBuilder().body(null).build()
    }else{
      return response
    }
  }

  static combine(cachedHeaders: Headers, networkHeaders: Headers): Headers {
    let result = new Headers.Builder()

    for (let index = 0; index < cachedHeaders.size; index++) {
      let fieldName = cachedHeaders.name(index)
      let value = cachedHeaders.value(index)
      if ("Warning".toLowerCase() === fieldName.toLowerCase() && value.startsWith("1")) {
        // Drop 100-level freshness warnings.
        continue
      }
      if (CacheInterceptor.isContentSpecificHeader(fieldName) ||
        !CacheInterceptor.isEndToEnd(fieldName) ||
        networkHeaders.get(fieldName) === null || networkHeaders.get(fieldName) === undefined) {
        result.addLenient(fieldName, value)
      }
    }

    for (let index = 0; index < networkHeaders.size; index++) {
      let fieldName = networkHeaders.name(index)
      if (!CacheInterceptor.isContentSpecificHeader(fieldName) && CacheInterceptor.isEndToEnd(fieldName)) {
        result.addLenient(fieldName, networkHeaders.value(index))
      }
    }

    return result.build()
  }

  static isEndToEnd(fieldName: string): boolean {
    return !("Connection".toLowerCase() === fieldName.toLowerCase()) &&
      !("Keep-Alive".toLowerCase() === fieldName.toLowerCase()) &&
      !("Proxy-Authenticate".toLowerCase() === fieldName.toLowerCase()) &&
      !("Proxy-Authorization".toLowerCase() === fieldName.toLowerCase()) &&
      !("TE".toLowerCase() === fieldName.toLowerCase()) &&
      !("Trailers".toLowerCase() === fieldName.toLowerCase()) &&
      !("Transfer-Encoding".toLowerCase() === fieldName.toLowerCase()) &&
      !("Upgrade".toLowerCase() === fieldName.toLowerCase())
  }

  static isContentSpecificHeader(fieldName: string): boolean {
    return "Content-Length".toLowerCase() === fieldName.toLowerCase() ||
      "Content-Encoding".toLowerCase() === fieldName.toLowerCase() ||
      "Content-Type".toLowerCase() === fieldName.toLowerCase()
  }

}