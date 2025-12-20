
import { DiskLruCache, SystemFileSystem, TaskRunner } from '@harmony-lib/okhttp';
import { joinPath } from '@harmony-lib/okhttp/src/main/ets/io/FileSystem';
import { describe, it, expect } from '@ohos/hypium';
import { GlobalContext } from '../../testability/GlobalContext';
import { buffer } from '@kit.ArkTS';

export default function DiskLruCacheTest() {
  describe('DiskLruCacheTest', () => {
    it('FDiskLruCache_init', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 1024 * 1024, taskRunner)
      expect(diskLruCache.appVersion).assertEqual(1)
      expect(diskLruCache.valueCount).assertEqual(1)
      expect(diskLruCache.directory).assertEqual(context.cacheDir)
      expect(diskLruCache.maxSize).assertEqual(1024 * 1024)
      expect(diskLruCache.closed).assertEqual(false)
      done()
    })

    it('DiskLruCache_write', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 1024 * 1024, taskRunner)
      let key = 'test_key_001';
      // Write
      let editor = diskLruCache.edit(key);
      let sink = editor!.newSink(0);
      sink.writeSync(buffer.from('Hello, DiskLruCache!').buffer);
      sink.closeSync();
      editor!.commit();
      // Read
      let snapshot = diskLruCache.get(key);
      let source = snapshot!.getSource(0);
      let data = source.readLine();
      expect(data).assertEqual('Hello, DiskLruCache!')
      snapshot!.close();
      done()
    })

    it('DiskLruCache_editor_abort', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 1024 * 1024, taskRunner)
      let key = 'test_key_001';
      const editor = diskLruCache.edit(key);
      const sink = editor!.newSink(0);
      sink.writeSync(buffer.from('should not appear').buffer);
      sink.closeSync();
      editor!.abort();
      expect(diskLruCache.get('key1')).assertEqual(null);
      done()
    })

    it('DiskLruCache_editor_multi_write', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 2, 1024 * 1024, taskRunner)
      let key = 'test_key_001';
      let editor = diskLruCache.edit(key);
      let sink1 = editor!.newSink(0)
      let sink2 = editor!.newSink(1)
      sink1.writeSync(buffer.from('A').buffer);
      sink2.writeSync(buffer.from('B').buffer);
      sink1.closeSync()
      sink2.closeSync()
      editor!.commit();
      let snap = diskLruCache.get(key);
      expect(snap!.getSource(0).readLine()).assertEqual('A');
      expect(snap!.getSource(1).readLine()).assertEqual('B');
      snap!.close();
      diskLruCache.close();
      done()
    })

    it('DiskLruCache_LRU_eviction_when_exceeding_maxSize', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10, taskRunner)
      // Put 1st entry (5 bytes)
      let e1 = diskLruCache.edit('key1')!;
      let sink1 = e1.newSink(0)
      sink1.writeSync(buffer.from('12345').buffer);
      sink1.closeSync()
      e1.commit();

      // Put 2nd entry (6 bytes) → total 11 > 10 → evict key1
      let e2 = diskLruCache.edit('key2')!;
      let sink2 = e2.newSink(0)
      sink2.writeSync(buffer.from('123456').buffer);
      sink2.closeSync()
      e2.commit();

      expect(diskLruCache.get('key1')).assertEqual(null); // evicted
      expect(diskLruCache.get('key2')?.getSource(0).readLine()).assertEqual('123456');
      diskLruCache.close();
      done();
    })

    it('DiskLruCache_cannot_edit_same_key_concurrently', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10, taskRunner)
      let e1 = diskLruCache.edit('key');
      let e2 = diskLruCache.edit('key')!;
      expect(e1 !== null).assertTrue()
      expect(e2).assertEqual(null); // evicted
      diskLruCache.close();
      done();
    })

    it('DiskLruCache_snapshot_edit_returns_null_if_stale', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10, taskRunner)
      let snap = diskLruCache.edit('key')!;
      let sink1 = snap.newSink(0)
      sink1.writeSync(buffer.from('v1').buffer);
      sink1.closeSync()
      snap.commit();
      let snapshot = diskLruCache.get('key')!;
      // Modify again
      const e2 = diskLruCache.edit('key')!;
      let sink2 = e2.newSink(0)
      sink2.writeSync(buffer.from('v2').buffer);
      sink2.closeSync()
      e2.commit();
      // Old snapshot should not allow edit
      expect(snapshot.edit()).assertEqual(null);
      snapshot.close();
      done();
    })

    it('DiskLruCache_illegal_key_throws', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10, taskRunner)
      try{
        diskLruCache.edit('KEY')
      }catch (e) {
        expect(e.message).assertContain('keys must match regex [a-z0-9_-]{1,120}')
      }
      try{
        diskLruCache.edit('key$')
      }catch (e) {
        expect(e.message).assertContain('keys must match regex [a-z0-9_-]{1,120}')
      }
      try{
        diskLruCache.edit('a'.repeat(121))
      }catch (e) {
        expect(e.message).assertContain('keys must match regex [a-z0-9_-]{1,120}')
      }
      done();
    })

    it('DiskLruCache_remove_entry', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10, taskRunner)
      let e = diskLruCache.edit('key')!;
      let sink = e.newSink(0)
      sink.writeSync(buffer.from('data').buffer);
      sink.closeSync()
      e.commit();

      expect(diskLruCache.get('key') !== null).assertTrue();
      expect(diskLruCache.remove('key')).assertEqual(true);
      expect(diskLruCache.get('key') === null).assertTrue();
      done();
    })

    it('DiskLruCache_evictAll_clears_cache', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10, taskRunner)
      let e1 = diskLruCache.edit('k1')
      let sink1 = e1!.newSink(0)
      sink1.writeSync(buffer.from('1').buffer)
      sink1.closeSync();
      e1?.commit()
      let e2 = diskLruCache.edit('k2')
      let sink2 = e2!.newSink(0)
      sink2.writeSync(buffer.from('2').buffer)
      sink2.closeSync();
      e2?.commit()
      diskLruCache.evictAll()
      expect(diskLruCache.get('k1')).assertEqual(null);
      expect(diskLruCache.get('k2')).assertEqual(null);
      done();
    })

    it('DiskLruCache_close_does_not_delete_files', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      let diskLruCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10, taskRunner)
      let e = diskLruCache.edit('keep1')!;
      let sink = e.newSink(0)
      sink.writeSync(buffer.from('keep me').buffer);
      sink.closeSync()
      e.commit();
      diskLruCache.close();
      // Reopen
      const newCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10000, taskRunner);
      const snap = newCache.get('keep1');
      expect(snap !== null).assertTrue();
      expect(snap!.getSource(0).readLine()).assertEqual('keep me');
      snap!.close();
      newCache.close();
      done();
    })

    it('DiskLruCache_journal_recovery_after_crash_DIRTY_without_CLEAN', 0, async (done: Function) => {
      let taskRunner: TaskRunner = new TaskRunner()
      let systemFileSystem = new SystemFileSystem()
      let context = GlobalContext.getContext().getValue('context') as Context
      let directory = context.cacheDir
      // Simulate partial write: DIRTY but no CLEAN
      let journal = joinPath(context.cacheDir, 'journal')
      let sink = systemFileSystem.sink(journal)
      sink.writeSync(buffer.from(`libcore.io.DiskLruCache\n1\n1\n1\n\nDIRTY broken\n`).buffer);
      sink.closeSync();

      // Reopen → should clean up broken entry
      let newCache = new DiskLruCache(systemFileSystem, directory, 1, 1, 10000, taskRunner);
      expect(newCache.get('broken')).assertEqual(null);
      newCache.close();
      done();
    })

  })
}