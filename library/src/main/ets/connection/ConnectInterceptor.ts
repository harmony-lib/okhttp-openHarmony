import { RealInterceptorChain } from "../http/RealInterceptorChain"
import { Chain, Interceptor } from "../Interceptor"
import { Response } from "../Response"
import { RealCall } from "./RealCall"

/**
 * Opens a connection to the target server and proceeds to the next interceptor. The network might
 * be used for the returned response, or to validate a cached response with a conditional GET.
 */
export class ConnectInterceptor implements Interceptor {
  // @Throws(IOException::class)
  async intercept(chain: Chain): Promise<Response> {
    let realChain = chain as RealInterceptorChain
    let call = realChain.call() as RealCall
    let exchange = await call.initExchange(realChain)
    let connectedChain = realChain.copy(undefined, exchange = exchange)
    return connectedChain.proceed(realChain.request())
  }
}
