
import { ProxySelector } from "../ProxySelector";
import { Proxy } from '../Socket/Proxy'
import { List, uri } from '@kit.ArkTS'
import { SocketAddress } from "../Socket/SocketAddress";
import { IllegalStateException } from "../Error/error";

/**
 * A proxy selector that always returns a direct connection (no proxy).
 * This is used when the OkHttpClient has a specific proxy configured,
 * or when no proxy should be used at all.
 */
export class NullProxySelectorClass extends ProxySelector {
  /**
   * Returns a list containing only the direct connection (NO_PROXY).
   * @param uri - The target URI (must not be null)
   * @returns A list with a single direct connection proxy
   * @throws Error if uri is null
   */
  select(uri?: uri.URI): List<Proxy> {
    if (uri === undefined) {
      throw new IllegalStateException("uri must not be null");
    }
    let list: List<Proxy> = new List<Proxy>();
    list.add(Proxy.NO_PROXY)
    return list;
  }

  /**
   * No-op implementation since this selector never provides proxies that can fail.
   */
  connectFailed(uri: uri.URI, sa: SocketAddress, error: Error): void {
    // No-op: We don't track failures for direct connections
  }
}

// 🔥 创建并导出单例实例（相当于 Kotlin 的 object）
export const NullProxySelector = new NullProxySelectorClass();