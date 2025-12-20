
import { Timeout } from "./Timeout";

export interface Sink {
  buffer(): Sink

  flush()

  write(data: Uint8Array | string, byteCount?: number)

  close()

  /**
   * 获取此 Sink 的超时对象
   */
  timeout(): Timeout
}

