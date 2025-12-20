import { fileIo as fs, ReadOptions, WriteOptions } from '@kit.CoreFileKit';
import { AsyncCallback } from '@ohos.base';


/** A sink that never throws IOExceptions, even if the underlying sink does. */
export class FaultHidingSink implements fs.Stream{
  delegate: fs.Stream
  onException: (e: Error) => void
  private hasErrors = false
  constructor(delegate: fs.Stream, onException: (e: Error) => void ){
    this.delegate = delegate
    this.onException = onException
  }

  close(): Promise<void>;

  close(callback: AsyncCallback<void, void>): void;

  close(callback?: unknown): void | Promise<void> {
    throw new Error('Method not implemented.');
  }

  closeSync(): void {
    if (this.hasErrors) {
      return
    }
    try {
      this.delegate.closeSync()
    } catch (e) {
      this.hasErrors = true
      this.onException(e)
    }
  }

  flush(): Promise<void>;

  flush(callback: AsyncCallback<void, void>): void;

  flush(callback?: unknown): void | Promise<void> {
    throw new Error('Method not implemented.');
  }

  flushSync(): void {
    if (this.hasErrors) {
      return
    }
    try {
      this.delegate.flushSync()
    } catch (e) {
      this.hasErrors = true
      this.onException(e)
    }
  }

  write(buffer: string | ArrayBuffer, options?: WriteOptions | undefined): Promise<number>;

  write(buffer: string | ArrayBuffer, callback: AsyncCallback<number, void>): void;

  write(buffer: string | ArrayBuffer, options: WriteOptions, callback: AsyncCallback<number, void>): void;

  write(buffer: unknown, options?: unknown, callback?: unknown): void | Promise<number> {
    throw new Error('Method not implemented.');
  }

  writeSync(buffer: string | ArrayBuffer, options?: WriteOptions | undefined): number {
    if (this.hasErrors) {
      return 0
    }
    try {
      return this.delegate.writeSync(buffer, options)
    } catch (e) {
      this.hasErrors = true
      this.onException(e)
      return 0
    }
  }

  read(buffer: ArrayBuffer, options?: ReadOptions | undefined): Promise<number>;

  read(buffer: ArrayBuffer, callback: AsyncCallback<number, void>): void;

  read(buffer: ArrayBuffer, options: ReadOptions, callback: AsyncCallback<number, void>): void;

  read(buffer: unknown, options?: unknown, callback?: unknown): void | Promise<number> {
    throw new Error('Method not implemented.');
  }

  readSync(buffer: ArrayBuffer, options?: ReadOptions | undefined): number {
    throw new Error('Method not implemented.');
  }

}
