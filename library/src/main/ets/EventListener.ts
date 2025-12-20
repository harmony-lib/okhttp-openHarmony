
import { Request } from './Request';
import { Response } from './Response';
import { Call } from './Call';
import { HttpUrl } from './HttpUrl';
import { Protocol } from './Protocol';
import { Connection } from './Connection';
import { Proxy } from './Socket/Proxy'
import { SocketAddress } from './Socket/SocketAddress'
import { List } from '@kit.ArkTS';
import { connection } from '@kit.NetworkKit';

/**
 * Listener for metrics events. Extend this class to monitor the quantity, size, and duration of
 * your application's HTTP calls.
 *
 * All start/connect/acquire events will eventually receive a matching end/release event, either
 * successful (non-null parameters), or failed (non-null throwable). The first common parameters of
 * each event pair are used to link the event in case of concurrent or repeated events e.g.
 * `dnsStart(call, domainName)` → `dnsEnd(call, domainName, inetAddressList)`.
 *
 * Events are typically nested with this structure:
 *
 *  * call ([callStart], [callEnd], [callFailed])
 *    * proxy selection ([proxySelectStart], [proxySelectEnd])
 *    * dns ([dnsStart], [dnsEnd])
 *    * connect ([connectStart], [connectEnd], [connectFailed])
 *      * secure connect ([secureConnectStart], [secureConnectEnd])
 *    * connection held ([connectionAcquired], [connectionReleased])
 *      * request ([requestFailed])
 *        * headers ([requestHeadersStart], [requestHeadersEnd])
 *        * body ([requestBodyStart], [requestBodyEnd])
 *      * response ([responseFailed])
 *        * headers ([responseHeadersStart], [responseHeadersEnd])
 *        * body ([responseBodyStart], [responseBodyEnd])
 *
 * This nesting is typical but not strict. For example, when calls use "Expect: continue" the
 * request body start and end events occur within the response header events. Similarly,
 * [duplex calls][RequestBody.isDuplex] interleave the request and response bodies.
 *
 * Since connections may be reused, the proxy selection, DNS, and connect events may not be present
 * for a call. In future releases of OkHttp these events may also occur concurrently to permit
 * multiple routes to be attempted simultaneously.
 *
 * Events and sequences of events may be repeated for retries and follow-ups.
 *
 * All event methods must execute fast, without external locking, cannot throw exceptions, attempt
 * to mutate the event parameters, or be re-entrant back into the client. Any IO - writing to files
 * or network should be done asynchronously.
 */
export abstract class EventListener {

  /**
   * Invoked as soon as a call is enqueued or executed by a client. In case of thread or stream
   * limits, this call may be executed well before processing the request is able to begin.
   *
   * This will be invoked only once for a single [Call]. Retries of different routes or redirects
   * will be handled within the boundaries of a single [callStart] and [callEnd]/[callFailed] pair.
   */
  callStart(call: Call): void { }

  /**
   * Invoked prior to a proxy selection.
   *
   * This will be invoked for route selection regardless of whether the client
   * is configured with a single proxy, a proxy selector, or neither.
   *
   * @param url a URL with only the scheme, hostname, and port specified.
   */
  proxySelectStart(call: Call, url: HttpUrl): void {}

  /**
   * Invoked after proxy selection.
   *
   * Note that the list of proxies is never null, but it may be a list containing
   * only [Proxy.NO_PROXY]. This comes up in several situations:
   *
   * * If neither a proxy nor proxy selector is configured.
   * * If the proxy is configured explicitly as [Proxy.NO_PROXY].
   * * If the proxy selector returns only [Proxy.NO_PROXY].
   * * If the proxy selector returns an empty list or null.
   *
   * Otherwise it lists the proxies in the order they will be attempted.
   *
   * @param url a URL with only the scheme, hostname, and port specified.
   */
  proxySelectEnd(call: Call,url: HttpUrl,proxies: List<Proxy>): void {}

  /**
   * Invoked just prior to a DNS lookup. See [Dns.lookup].
   *
   * This can be invoked more than 1 time for a single [Call]. For example, if the response to the
   * [Call.request] is a redirect to a different host.
   *
   * If the [Call] is able to reuse an existing pooled connection, this method will not be invoked.
   * See [ConnectionPool].
   */
  dnsStart(call: Call, domainName: string): void { }

  /**
   * Invoked immediately after a DNS lookup.
   *
   * This method is invoked after [dnsStart].
   */
  dnsEnd(call: Call, domainName: string, inetAddressList: connection.NetAddress[]): void {}

  /**
   * Invoked just prior to initiating a socket connection.
   *
   * This method will be invoked if no existing connection in the [ConnectionPool] can be reused.
   *
   * This can be invoked more than 1 time for a single [Call]. For example, if the response to the
   * [Call.request] is a redirect to a different address, or a connection is retried.
   */
  connectStart(call: Call, inetSocketAddress: SocketAddress, proxy: Proxy): void {}

  /**
   * Invoked just prior to initiating a TLS connection.
   *
   * This method is invoked if the following conditions are met:
   *
   *  * The [Call.request] requires TLS.
   *
   *  * No existing connection from the [ConnectionPool] can be reused.
   *
   * This can be invoked more than 1 time for a single [Call]. For example, if the response to the
   * [Call.request] is a redirect to a different address, or a connection is retried.
   */
  secureConnectStart(call: Call): void {}

  /**
   * Invoked immediately after a TLS connection was attempted.
   *
   * This method is invoked after [secureConnectStart].
   */
  secureConnectEnd(call: Call, handshake?: any): void {}

  /**
   * Invoked immediately after a socket connection was attempted.
   *
   * If the `call` uses HTTPS, this will be invoked after [secureConnectEnd], otherwise it will
   * invoked after [connectStart].
   */
  connectEnd(call: Call, inetSocketAddress: SocketAddress, proxy: Proxy, protocol?: Protocol): void {}

  /**
   * Invoked when a connection attempt fails. This failure is not terminal if further routes are
   * available and failure recovery is enabled.
   *
   * If the `call` uses HTTPS, this will be invoked after [secureConnectEnd], otherwise it will
   * invoked after [connectStart].
   */
  connectFailed(call: Call, inetSocketAddress: SocketAddress, proxy: Proxy, protocol: Protocol | null, ioe: Error): void {}

  /**
   * Invoked after a connection has been acquired for the `call`.
   *
   * This can be invoked more than 1 time for a single [Call]. For example, if the response
   * to the [Call.request] is a redirect to a different address.
   */
  connectionAcquired(call: Call, connection: Connection): void {}

  /**
   * Invoked after a connection has been released for the `call`.
   *
   * This method is always invoked after [connectionAcquired].
   *
   * This can be invoked more than 1 time for a single [Call]. For example, if the response to the
   * [Call.request] is a redirect to a different address.
   */
  connectionReleased(call: Call, connection: Connection): void {}

  /**
   * Invoked just prior to sending request headers.
   *
   * The connection is implicit, and will generally relate to the last [connectionAcquired] event.
   *
   * This can be invoked more than 1 time for a single [Call]. For example, if the response to the
   * [Call.request] is a redirect to a different address.
   */
  requestHeadersStart(call: Call): void {}

  /**
   * Invoked immediately after sending request headers.
   *
   * This method is always invoked after [requestHeadersStart].
   *
   * @param request the request sent over the network. It is an error to access the body of this
   *     request.
   */
  requestHeadersEnd(call: Call, request: Request): void {}

  /**
   * Invoked just prior to sending a request body.  Will only be invoked for request allowing and
   * having a request body to send.
   *
   * The connection is implicit, and will generally relate to the last [connectionAcquired] event.
   *
   * This can be invoked more than 1 time for a single [Call]. For example, if the response to the
   * [Call.request] is a redirect to a different address.
   */
  requestBodyStart(call: Call): void {}

  /**
   * Invoked immediately after sending a request body.
   *
   * This method is always invoked after [requestBodyStart].
   */
  requestBodyEnd(call: Call, byteCount: number): void {}

  /**
   * Invoked when a request fails to be written.
   *
   * This method is invoked after [requestHeadersStart] or [requestBodyStart]. Note that request
   * failures do not necessarily fail the entire call.
   */
  requestFailed(call: Call, ioe: Error): void {}

  /**
   * 在接收响应头之前调用。
   * */
  responseHeadersStart(call: Call): void {}

  /**
   * 接收到响应头后立即调用。
   * <p>此方法总是在{@link #responseHeadersStart}之后调用
   * */
  responseHeadersEnd(call: Call, response: Response): void {}

  /**
   * 在接收响应体之前调用。
   * <p>对于单个{@link Call}通常只会调用1次
   * */
  responseBodyStart(call: Call): void {}

  /**
   * 接收到响应体并完成读取后立即调用。
   * <p>此方法总是在{@link #responseBodyStart}之后调用
   * */
  responseBodyEnd(call: Call, byteCount: number): void {}

  /**
   * 读取响应失败时调用。
   * <p>此方法总是在{@link #responseHeadersStart}或{@link #responseBodyStart}之后调用
   * 请注意，响应失败不一定会导致整个呼叫失败
   * */
  responseFailed(call: Call, ioe: Error): void {}

  /**
   * Invoked immediately after a call has completely ended.  This includes delayed consumption
   * of response body by the caller.
   *
   * This method is always invoked after [callStart].
   */
  callEnd(call: Call): void {}

  /**
   * Invoked when a call fails permanently.
   *
   * This method is always invoked after [callStart].
   */
  callFailed(call: Call, ioe: Error): void {}

  /**
   * Invoked when a call is canceled.
   *
   * Like all methods in this interface, this is invoked on the thread that triggered the event. But
   * while other events occur sequentially; cancels may occur concurrently with other events. For
   * example, thread A may be executing [responseBodyStart] while thread B executes [canceled].
   * Implementations must support such concurrent calls.
   *
   * Note that cancellation is best-effort and that a call may proceed normally after it has been
   * canceled. For example, happy-path events like [requestHeadersStart] and [requestHeadersEnd] may
   * occur after a call is canceled. Typically cancellation takes effect when an expensive I/O
   * operation is required.
   *
   * This is invoked at most once, even if [Call.cancel] is invoked multiple times. It may be
   * invoked at any point in a call's life, including before [callStart] and after [callEnd].
   */
  canceled(call: Call): void {}

  /**
   * Invoked when a call fails due to cache rules.
   * For example, we're forbidden from using the network and the cache is insufficient
   */
  satisfactionFailure(call: Call, response: Response): void {}

  /**
   * Invoked when a result is served from the cache. The Response provided is the top level
   * Response and normal event sequences will not be received.
   *
   * This event will only be received when a Cache is configured for the client.
   */
  cacheHit(call: Call, response: Response): void {}

  /**
   * Invoked when a response will be served from the network. The Response will be
   * available from normal event sequences.
   *
   * This event will only be received when a Cache is configured for the client.
   */
  cacheMiss(call: Call): void {}

  /**
   * Invoked when a response will be served from the cache or network based on validating the
   * cached Response freshness. Will be followed by cacheHit or cacheMiss after the network
   * Response is available.
   *
   * This event will only be received when a Cache is configured for the client.
   */
  cacheConditionalHit(call: Call, cachedResponse: Response): void {}

  asFactory(): Factory {
    return {
      create: (call: Call) => this
    };
  }
}

/**
 * Factory interface for creating EventListener instances.
 * This is a SAM (Single Abstract Method) interface.
 */
export interface Factory {
  /**
   * Creates an instance of the [EventListener] for a particular [Call]. The returned
   * [EventListener] instance will be used during the lifecycle of [call].
   *
   * This method is invoked after [call] is created. See [OkHttpClient.newCall].
   *
   * **It is an error for implementations to issue any mutating operations on the [call] instance
   * from this method.**
   */
  create(call: Call): EventListener
}

/**
 * A no-op EventListener implementation.
 */
class NoOpEventListener extends EventListener {
  // Inherits all default implementations from EventListener
}

export const EventListenerNONE: EventListener = new NoOpEventListener()