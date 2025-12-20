
import { HttpUrl } from '../HttpUrl'
import { Request } from '../Request'
import { ProxyType } from '../Socket/Proxy'

export class RequestLine {

  /**
   * Returns the request status line, like "GET / HTTP/1.1". This is exposed to the application by
   * [HttpURLConnection.getHeaderFields], so it needs to be set even if the transport is
   * HTTP/2.
   */
  static get(request: Request, proxyType: ProxyType): string{
    let res = ''
    res += request.method
    res += ' '

    if (this.includeAuthorityInRequestLine(request, proxyType)) {
      res += request.url
    } else {
      res += this.requestPath(request.url)
    }
    res += " HTTP/1.1"
    return res
  }

  /**
   * Returns true if the request line should contain the full URL with host and port (like "GET
   * http://android.com/foo HTTP/1.1") or only the path (like "GET /foo HTTP/1.1").
   */
  private static includeAuthorityInRequestLine(request: Request, proxyType: ProxyType): boolean {
    return !request.isHttps && proxyType == ProxyType.HTTP
  }

  /**
   * Returns the path to request, like the '/' in 'GET / HTTP/1.1'. Never empty, even if the request
   * URL is. Includes the query component if it exists.
   */
  static requestPath(url: HttpUrl): string {
    let path = url.encodedPath
    let query = url.encodedQuery
    if (query !== null && query !== undefined){
      return `${path}?${query}`
    }
    return path
  }
}
