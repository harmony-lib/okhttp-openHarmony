
import { HttpUrl } from "./HttpUrl"
import { List } from "@kit.ArkTS"
import { Cookie } from './Cookie'
/**
 * Provides **policy** and **persistence** for HTTP cookies.
 *
 * As policy, implementations of this interface are responsible for selecting which cookies to
 * accept and which to reject. A reasonable policy is to reject all cookies, though that may
 * interfere with session-based authentication schemes that require cookies.
 *
 * As persistence, implementations of this interface must also provide storage of cookies. Simple
 * implementations may store cookies in memory; sophisticated ones may use the file system or
 * database to hold accepted cookies. The [cookie storage model][rfc_6265_53] specifies policies for
 * updating and expiring cookies.
 *
 * [rfc_6265_53]: https://tools.ietf.org/html/rfc6265#section-5.3
 */
export interface CookieJar {
  /**
   * Saves [cookies] from an HTTP response to this store according to this jar's policy.
   *
   * Note that this method may be called a second time for a single HTTP response if the response
   * includes a trailer. For this obscure HTTP feature, [cookies] contains only the trailer's
   * cookies.
   */
  saveFromResponse(url: HttpUrl, cookies: List<Cookie>)

  /**
   * Load cookies from the jar for an HTTP request to [url]. This method returns a possibly
   * empty list of cookies for the network request.
   *
   * Simple implementations will return the accepted cookies that have not yet expired and that
   * [match][Cookie.matches] [url].
   */
  loadForRequest(url: HttpUrl): List<Cookie>
}

class NoCookies implements CookieJar {
  saveFromResponse(url: HttpUrl, cookies: List<Cookie>) {
  }

  loadForRequest(url: HttpUrl): List<Cookie> {
    return new List<Cookie>()
  }
}

export const NO_COOKIES: CookieJar = new NoCookies()