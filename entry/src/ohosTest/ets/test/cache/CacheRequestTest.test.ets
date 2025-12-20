
import { Sink } from '@harmony-lib/okhttp';
import { CacheRequest } from '@harmony-lib/okhttp/src/main/ets/cache/CacheRequest';

import { describe, it, expect } from '@ohos/hypium';
import { fileIo as fs } from '@kit.CoreFileKit';
import { GlobalContext } from '../../testability/GlobalContext';
import { buffer } from '@kit.ArkTS';
import { Timeout } from '@harmony-lib/okhttp/src/main/ets/okio/Timeout';

// Mock implementation of CacheRequest for testing
class MockCacheRequest implements CacheRequest {
  private sink: Sink | null = null;
  private aborted: boolean = false;
  
  constructor(sink: Sink) {
    this.sink = sink;
  }
  
  body(): Sink {
    if (this.sink === null) {
      throw new Error('CacheRequest has been aborted');
    }
    return this.sink;
  }
  
  abort() {
    this.aborted = true;
    this.sink = null;
  }
  
  isAborted(): boolean {
    return this.aborted;
  }
}

// Mock Sink implementation for testing
class MockSink implements Sink {
  timeout(): Timeout {
    return new Timeout()
  }
  private data: Uint8Array[] = [];
  private closed: boolean = false;
  
  write(data: Uint8Array | string, byteCount?: number): number {
    if (this.closed) {
      throw new Error('Sink is closed');
    }
    
    let dataToWrite: Uint8Array;
    if (typeof data === 'string') {
      dataToWrite = new Uint8Array(buffer.from(data).buffer);
    } else {
      dataToWrite = data;
    }
    
    const bytesToWrite = byteCount !== undefined ? Math.min(byteCount, dataToWrite.length) : dataToWrite.length;
    const slice = dataToWrite.slice(0, bytesToWrite);
    this.data.push(slice);
    return bytesToWrite;
  }
  
  flush(): void {
    if (this.closed) {
      throw new Error('Sink is closed');
    }
    // Mock flush - do nothing
  }
  
  close(): void {
    this.closed = true;
  }
  
  buffer(): Sink {
    return this;
  }
  
  getData(): Uint8Array[] {
    return this.data;
  }
  
  getTotalBytes(): number {
    return this.data.reduce((sum, buf) => sum + buf.length, 0);
  }
  
  isClosed(): boolean {
    return this.closed;
  }
}

export default function CacheRequestTest() {
  describe('CacheRequestTest', () => {
    
    it('CacheRequest_body_returns_sink', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      expect(sink).assertEqual(mockSink);
      done();
    });

    it('CacheRequest_write_data_to_sink', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      const data = new Uint8Array(buffer.from('Test data').buffer);
      const bytesWritten: number = sink.write(data);
      
      expect(bytesWritten).assertLarger(0);
      expect(mockSink.getTotalBytes()).assertEqual(data.length);
      done();
    });

    it('CacheRequest_abort_invalidates_sink', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      cacheRequest.abort();
      
      try {
        cacheRequest.body();
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect(e.message).assertContain('aborted');
      }
      done();
    });

    it('CacheRequest_abort_can_be_called_multiple_times', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      cacheRequest.abort();
      cacheRequest.abort();
      cacheRequest.abort();
      
      expect((cacheRequest as MockCacheRequest).isAborted()).assertEqual(true);
      done();
    });

    it('CacheRequest_write_multiple_chunks', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      const data1 = buffer.from('First chunk');
      const data2 = buffer.from('Second chunk');
      const data3 = buffer.from('Third chunk');
      
      sink.write(new Uint8Array(data1.buffer));
      sink.write(new Uint8Array(data2.buffer));
      sink.write(new Uint8Array(data3.buffer));
      
      const totalBytes = data1.length + data2.length + data3.length;
      expect(mockSink.getTotalBytes()).assertEqual(totalBytes);
      done();
    });

    it('CacheRequest_flush_sink', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      const data = buffer.from('Data to flush');
      sink.write(new Uint8Array(data.buffer));
      
      // Should not throw
      sink.flush();
      
      expect(mockSink.getTotalBytes()).assertLarger(0);
      done();
    });

    it('CacheRequest_close_sink', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      const data = buffer.from('Data before close');
      sink.write(new Uint8Array(data.buffer));
      
      sink.close();
      
      expect(mockSink.isClosed()).assertEqual(true);
      done();
    });

    it('CacheRequest_write_after_close_throws', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      sink.close();
      
      try {
        const data = buffer.from('Should fail');
        sink.write(new Uint8Array(data.buffer));
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect(e.message).assertContain('closed');
      }
      done();
    });

    it('CacheRequest_flush_after_close_throws', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      sink.close();
      
      try {
        sink.flush();
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect(e.message).assertContain('closed');
      }
      done();
    });

    it('CacheRequest_large_data_write', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      const largeData = new Uint8Array(1024 * 1024); // 1MB
      const bytesWritten: number = sink.write(largeData);
      
      expect(bytesWritten).assertEqual(1024 * 1024);
      expect(mockSink.getTotalBytes()).assertEqual(1024 * 1024);
      done();
    });

    it('CacheRequest_empty_write', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      const emptyData = new Uint8Array(0);
      const bytesWritten: number = sink.write(emptyData);
      
      expect(bytesWritten).assertEqual(0);
      expect(mockSink.getTotalBytes()).assertEqual(0);
      done();
    });

    it('CacheRequest_body_called_multiple_times_returns_same_sink', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink1 = cacheRequest.body();
      const sink2 = cacheRequest.body();
      const sink3 = cacheRequest.body();
      
      expect(sink1).assertEqual(sink2);
      expect(sink2).assertEqual(sink3);
      done();
    });

    it('CacheRequest_write_and_flush_sequence', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      
      sink.write(new Uint8Array(buffer.from('chunk1').buffer));
      sink.flush();
      sink.write(new Uint8Array(buffer.from('chunk2').buffer));
      sink.flush();
      sink.write(new Uint8Array(buffer.from('chunk3').buffer));
      sink.flush();
      
      expect(mockSink.getTotalBytes()).assertLarger(0);
      done();
    });

    it('CacheRequest_abort_before_writing', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      cacheRequest.abort();
      
      try {
        const sink = cacheRequest.body();
        const data = buffer.from('Should not be written');
        sink.write(new Uint8Array(data.buffer));
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect(e.message).assertContain('aborted');
      }
      
      expect(mockSink.getTotalBytes()).assertEqual(0);
      done();
    });

    it('CacheRequest_abort_after_partial_write', 0, async (done: Function) => {
      const mockSink = new MockSink();
      const cacheRequest = new MockCacheRequest(mockSink);
      
      const sink = cacheRequest.body();
      const data1 = buffer.from('First write');
      sink.write(new Uint8Array(data1.buffer));
      
      const bytesBeforeAbort = mockSink.getTotalBytes();
      cacheRequest.abort();
      
      try {
        const data2 = buffer.from('Second write');
        cacheRequest.body().write(new Uint8Array(data2.buffer));
        expect(false).assertTrue(); // Should not reach here
      } catch (e) {
        expect(e.message).assertContain('aborted');
      }
      
      // Bytes written before abort should still be there
      expect(bytesBeforeAbort).assertLarger(0);
      done();
    });

  });
}

