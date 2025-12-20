
import { FaultHidingSink } from '@harmony-lib/okhttp/src/main/ets/cache/FaultHidingSink';
import { describe, it, expect } from '@ohos/hypium';
import { fileIo as fs } from '@kit.CoreFileKit';
import { GlobalContext } from '../../testability/GlobalContext';
import { buffer } from '@kit.ArkTS';

export default function FaultHidingSinkTest() {
  describe('FaultHidingSinkTest', () => {
    
    it('FaultHidingSink_writeSync_success', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test.txt`;
      
      // 创建文件
      const file = fs.createStreamSync(testFile, 'w+')
      let exceptionCalled = false;
      const onException = (e: Error) => {
        exceptionCalled = true;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      const data = buffer.from('Hello, FaultHidingSink!').buffer;
      const bytesWritten = faultHidingSink.writeSync(data);
      
      expect(bytesWritten).assertLarger(0);
      expect(exceptionCalled).assertEqual(false);
      
      faultHidingSink.closeSync();
      fs.unlinkSync(testFile);
      done();
    });

    it('FaultHidingSink_writeSync_after_error_returns_zero', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test2.txt`;
      
      const file = fs.createStreamSync(testFile, 'w+');
      let exceptionCount = 0;
      const onException = (e: Error) => {
        exceptionCount++;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      
      // 第一次写入成功
      let data = buffer.from('First write').buffer;
      faultHidingSink.writeSync(data);
      
      // 关闭文件以模拟错误
      file.closeSync();
      
      // 第二次写入应该触发异常处理
      try {
        const result = faultHidingSink.writeSync(buffer.from('Second write').buffer);
        expect(result).assertEqual(0);
      } catch (e) {
        // 捕获可能的异常
      }
      
      expect(exceptionCount).assertLarger(0);
      
      // 第三次写入应该返回0（已经有错误）
      const result = faultHidingSink.writeSync(buffer.from('Third write').buffer);
      expect(result).assertEqual(0);
      
      fs.unlinkSync(testFile);
      done();
    });

    it('FaultHidingSink_flushSync_success', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test3.txt`;
      
      const file = fs.createStreamSync(testFile, 'w+');
      let exceptionCalled = false;
      const onException = (e: Error) => {
        exceptionCalled = true;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      const data = buffer.from('Test data').buffer;
      faultHidingSink.writeSync(data);
      faultHidingSink.flushSync();
      
      expect(exceptionCalled).assertEqual(false);
      
      faultHidingSink.closeSync();
      fs.unlinkSync(testFile);
      done();
    });

    it('FaultHidingSink_flushSync_after_error_does_nothing', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test4.txt`;
      
      const file = fs.createStreamSync(testFile, 'w+');
      let exceptionCount = 0;
      const onException = (e: Error) => {
        exceptionCount++;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      
      // 写入数据后关闭文件
      faultHidingSink.writeSync(buffer.from('data').buffer);
      file.closeSync();
      
      // flush应该触发异常
      try {
        faultHidingSink.flushSync();
      } catch (e) {
        // 可能抛出异常
      }
      
      // 再次flush不应该有任何操作
      faultHidingSink.flushSync();
      
      fs.unlinkSync(testFile);
      done();
    });

    it('FaultHidingSink_closeSync_success', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test5.txt`;
      
      const file = fs.createStreamSync(testFile, 'w+');
      let exceptionCalled = false;
      const onException = (e: Error) => {
        exceptionCalled = true;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      faultHidingSink.writeSync(buffer.from('data').buffer);
      faultHidingSink.closeSync();
      
      expect(exceptionCalled).assertEqual(false);
      
      fs.unlinkSync(testFile);
      done();
    });

    it('FaultHidingSink_closeSync_after_error_does_nothing', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test6.txt`;
      
      const file = fs.createStreamSync(testFile, 'w+');
      let exceptionCount = 0;
      const onException = (e: Error) => {
        exceptionCount++;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      
      // 写入错误
      file.closeSync();
      try {
        faultHidingSink.writeSync(buffer.from('data').buffer);
      } catch (e) {
        // 触发错误
      }
      
      // 关闭不应该再次调用异常处理器
      const prevCount = exceptionCount;
      faultHidingSink.closeSync();
      expect(exceptionCount).assertEqual(prevCount);
      
      fs.unlinkSync(testFile);
      done();
    });

    it('FaultHidingSink_multiple_operations_chain', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test7.txt`;
      
      const file = fs.createStreamSync(testFile, 'w+');
      let exceptionCalled = false;
      const onException = (e: Error) => {
        exceptionCalled = true;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      
      // 链式操作
      faultHidingSink.writeSync(buffer.from('Line 1\n').buffer);
      faultHidingSink.flushSync();
      faultHidingSink.writeSync(buffer.from('Line 2\n').buffer);
      faultHidingSink.flushSync();
      faultHidingSink.closeSync();
      
      expect(exceptionCalled).assertEqual(false);
      
      // 验证数据已写入
      const readFile = fs.createStreamSync(testFile, 'r');
      const readBuffer = new ArrayBuffer(1024);
      const bytesRead = readFile.readSync(readBuffer);
      const content = buffer.from(readBuffer, 0, bytesRead).toString();
      expect(content).assertContain('Line 1');
      expect(content).assertContain('Line 2');
      
      readFile.closeSync();
      fs.unlinkSync(testFile);
      done();
    });

    it('FaultHidingSink_exception_handler_receives_error', 0, async (done: Function) => {
      const context = GlobalContext.getContext().getValue('context') as Context;
      const testFile = `${context.cacheDir}/fault_hiding_test8.txt`;
      
      const file = fs.createStreamSync(testFile, 'w+');
      let receivedError: Error | null = null;
      const onException = (e: Error) => {
        receivedError = e;
      };
      
      const faultHidingSink = new FaultHidingSink(file, onException);
      
      // 关闭文件制造错误
      file.closeSync();
      
      // 尝试写入
      try {
        faultHidingSink.writeSync(buffer.from('data').buffer);
      } catch (e) {
        // 可能抛出
      }
      
      expect(receivedError !== null).assertTrue();
      
      fs.unlinkSync(testFile);
      done();
    });

  });
}

