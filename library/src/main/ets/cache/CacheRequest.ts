import { Sink } from "../okio/Sink"

export interface CacheRequest {
    // @Throws(IOException::class)
    body(): Sink

    abort()
}
