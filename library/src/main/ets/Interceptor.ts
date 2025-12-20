
import { Request } from './Request';
import { Response } from './Response';
import { TimeUnit } from './utils/TimeUnit';
import { Connection } from './Connection';
import { Call } from './Call';


export interface Interceptor {
    intercept(chain: Chain): Promise<Response>
    /**
      * Constructs an interceptor for a lambda. This compact syntax is most useful for inline
      * interceptors.
      *
      * ```
      * val interceptor = Interceptor { chain: Interceptor.Chain ->
      *     chain.proceed(chain.request())
      * }
      * ```
      */
    // inline operator fun invoke(crossinline block: (chain: Chain) -> Response): Interceptor =
    //     Interceptor { block(it) }
}

export interface Chain {
    request(): Request

    proceed(request: Request): Promise<Response>
    /**
     * Returns the connection the request will be executed on. This is only available in the chains
     * of network interceptors; for application interceptors this is always null.
     */
    connection(): Connection | null

    call(): Call

    connectTimeoutMillis(): number

    withConnectTimeout(timeout: number, unit: TimeUnit): Chain

    readTimeoutMillis(): number

    withReadTimeout(timeout: number, unit: TimeUnit): Chain

    writeTimeoutMillis(): number

    withWriteTimeout(timeout: number, unit: TimeUnit): Chain
}