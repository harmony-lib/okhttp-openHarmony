
import { BufferedSource } from '../okio/BufferedSource';
import { BufferedSink } from '../okio/BufferedSink';
import { LogUtil } from '../utils/LogUtils';

/**
 * WebSocket 流管理类
 * 封装 BufferedSource 和 BufferedSink
 */
export class Streams {
  readonly source: BufferedSource;
  readonly sink: BufferedSink;

  constructor(source: BufferedSource, sink: BufferedSink) {
    this.source = source;
    this.sink = sink;
  }

  /**
   * 关闭所有流
   */
  async close(): Promise<void> {
    try {
      this.source.close();
    } catch (e) {
      LogUtil.error('Error closing source:' + JSON.stringify(e));
    }

    try {
      this.sink.close();
    } catch (e) {
      LogUtil.error('Error closing sink:' + JSON.stringify(e));
    }
  }
}
