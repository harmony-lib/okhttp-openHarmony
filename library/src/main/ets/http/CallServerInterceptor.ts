
import { ProtocolException } from "../Error/error"
import { Chain, Interceptor } from "../Interceptor"
import { Response, ResponseBuilder } from "../Response"
import { EMPTY_RESPONSE } from "../utils/Utils"
import { HttpMethod } from "./HttpMethod"
import { RealInterceptorChain } from "./RealInterceptorChain"


/** This is the last interceptor in the chain. It makes a network call to the server. */
export class CallServerInterceptor implements Interceptor {
  private forWebSocket: boolean
  constructor(forWebSocket: boolean) {
    this.forWebSocket = forWebSocket
  }

  // @Throws(IOException::class)
  async intercept(chain: Chain): Promise<Response> {
    let realChain = chain as RealInterceptorChain
    let exchange = realChain.exchange()
    let request = realChain.request()
    let requestBody = request.body
    let sentRequestMillis = Date.now()  // let sentRequestMillis = System.currentTimeMillis()
    exchange.writeRequestHeaders(request)
    let invokeStartEvent = true
    let responseBuilder: ResponseBuilder | null = null
    if (HttpMethod.permitsRequestBody(request.method) && requestBody !== null && requestBody !== undefined) {
      // If there's a "Expect: 100-continue" header on the request, wait for a "HTTP/1.1 100
      // Continue" response before transmitting the request body. If we don't get that, return
      // what we did get (such as a 4xx response) without ever transmitting the request body.
      if (request.header("Expect")?.toLowerCase() === "100-continue"){
        exchange.flushRequest()
        responseBuilder = await exchange.readResponseHeaders(true)
        exchange.responseHeadersStart()
        invokeStartEvent = false
      }

      if (responseBuilder === null || responseBuilder === undefined) {
        if (requestBody.isDuplex()) {
          // 不支持双向,暂不支持http2
          // Prepare a duplex body so that the application can send a request body later.
          // exchange.flushRequest()
          // let bufferedRequestBody = exchange.createRequestBody(request, true).buffer()
          // requestBody.writeTo(bufferedRequestBody)
        } else {
          // Write the request body if the "Expect: 100-continue" expectation was met.
          let bufferedRequestBody = await exchange.createRequestBody(request, false)
          await requestBody.writeTo(bufferedRequestBody)
          await bufferedRequestBody.close()
        }
      } else {
        exchange.noRequestBody()
        if (!exchange.connection.isMultiplexed) {
          // If the "Expect: 100-continue" expectation wasn't met, prevent the HTTP/1 connection
          // from being reused. Otherwise we're still obligated to transmit the request body to
          // leave the connection in a consistent state.
          exchange.noNewExchangesOnConnection()
        }
      }
    } else {
      exchange.noRequestBody()
    }

    if (requestBody === null || requestBody === undefined || !requestBody.isDuplex()) {
      await exchange.finishRequest()
    }
    if (responseBuilder === null || responseBuilder === undefined) {
      responseBuilder = await exchange.readResponseHeaders(false)
      if (invokeStartEvent) {
        exchange.responseHeadersStart()
        invokeStartEvent = false
      }
    }
    let response: Response = responseBuilder
      .request(request)
      .handshake(exchange.connection.handshake())
      .sentRequestAtMillis(sentRequestMillis)
      .receivedResponseAtMillis(Date.now())
      .build()
    let code = response.code
    if (code == 100) {
      // Server sent a 100-continue even though we did not request one. Try again to read the actual
      // response status.
      responseBuilder = await exchange.readResponseHeaders(false)!!
      if (invokeStartEvent) {
        exchange.responseHeadersStart()
      }
      response = responseBuilder
        .request(request)
        .handshake(exchange.connection.handshake())
        .sentRequestAtMillis(sentRequestMillis)
        .receivedResponseAtMillis(Date.now())
        .build()
      code = response.code
    }

    exchange.responseHeadersEnd(response)

    if (this.forWebSocket && code === 101){
      response = response.newBuilder()
        .body(EMPTY_RESPONSE)
        .build()
    }else{
      response = response.newBuilder()
        .body(exchange.openResponseBody(response))
        .build()
    }
    if (response.request.header("Connection")?.toLowerCase() === "close" ||
      response.header("Connection")?.toLowerCase() === "close"){
      exchange.noNewExchangesOnConnection()
    }
    if ((code == 204 || code == 205) ){//&& response.body?.contentLength() ?: -1L > 0L) {
      throw new ProtocolException(`HTTP ${code} had non-zero Content-Length: ${response.body?.contentLength()}`)
    }
    return response
  }
}
