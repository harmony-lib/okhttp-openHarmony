import { TaskRunner } from '../concurrent/TaskRunner'
import { IllegalStateException, IOException, NoSuchElementException } from '../Error/error'
import { blackholeSink } from '../io/blackholeSink'
import { FileSystem, joinPath } from '../io/FileSystem'
import { fileIo as fs } from '@kit.CoreFileKit';
import { kotlinCheck, kotlinCheckNotNull, kotlinRequire } from '../utils/Utils'
import { buffer, util } from '@kit.ArkTS'
import hilog from '@ohos.hilog'
import { FileReader } from '../io/FileReader'
import { FaultHidingSink } from './FaultHidingSink'
import { TaskQueue } from '../concurrent/TaskQueue'
import { Task } from '../concurrent/Task'


/**
 * A cache that uses a bounded amount of space on a filesystem. Each cache entry has a string key
 * and a fixed number of values. Each key must match the regex `[a-z0-9_-]{1,64}`. Values are byte
 * sequences, accessible as streams or files. Each value must be between `0` and `number.MAX_VALUE`
 * bytes in length.
 *
 * The cache stores its data in a directory on the filesystem. This directory must be exclusive to
 * the cache; the cache may delete or overwrite files from its directory. It is an error for
 * multiple processes to use the same cache directory at the same time.
 *
 * This cache limits the number of bytes that it will store on the filesystem. When the number of
 * stored bytes exceeds the limit, the cache will remove entries in the background until the limit
 * is satisfied. The limit is not strict: the cache may temporarily exceed it while waiting for
 * files to be deleted. The limit does not include filesystem overhead or the cache journal so
 * space-sensitive applications should set a conservative limit.
 *
 * Clients call [edit] to create or update the values of an entry. An entry may have only one editor
 * at one time; if a value is not available to be edited then [edit] will return null.
 *
 *  * When an entry is being **created** it is necessary to supply a full set of values; the empty
 *    value should be used as a placeholder if necessary.
 *
 *  * When an entry is being **edited**, it is not necessary to supply data for every value; values
 *    default to their previous value.
 *
 * Every [edit] call must be matched by a call to [Editor.commit] or [Editor.abort]. Committing is
 * atomic: a read observes the full set of values as they were before or after the commit, but never
 * a mix of values.
 *
 * Clients call [get] to read a snapshot of an entry. The read will observe the value at the time
 * that [get] was called. Updates and removals after the call do not impact ongoing reads.
 *
 * This class is tolerant of some I/O errors. If files are missing from the filesystem, the
 * corresponding entries will be dropped from the cache. If an error occurs while writing a cache
 * value, the edit will fail silently. Callers should handle other problems by catching
 * `IOException` and responding appropriately.
 *
 * @constructor Create a cache which will reside in [directory]. This cache is lazily initialized on
 *     first access and will be created if it does not exist.
 * @param directory a writable directory.
 * @param valueCount the number of values per cache entry. Must be positive.
 * @param maxSize the maximum number of bytes this cache should use to store.
 */
export class DiskLruCache {
  fileSystem: FileSystem
  directory: string
  appVersion: number
  valueCount: number
  _maxSize: number
  taskRunner: TaskRunner

  constructor(fileSystem: FileSystem, directory: string, appVersion: number, valueCount: number, maxSize: number, taskRunner: TaskRunner) {
    this.fileSystem = fileSystem
    this.directory = directory
    this.appVersion = appVersion
    this.valueCount = valueCount
    this._maxSize = maxSize
    this.taskRunner = taskRunner
    this.cleanupQueue = this.taskRunner.newQueue()
    this.init()
  }

  static JOURNAL_FILE = "journal"
  static JOURNAL_FILE_TEMP = "journal.tmp"
  static JOURNAL_FILE_BACKUP = "journal.bkp"
  static MAGIC = "libcore.io.DiskLruCache"
  static VERSION_1 = "1"
  static ANY_SEQUENCE_NUMBER: number = -1
  static LEGAL_KEY_PATTERN = /^[a-z0-9_-]{1,120}$/;
  static CLEAN = "CLEAN"
  static DIRTY = "DIRTY"
  static REMOVE = "REMOVE"
  static READ = "READ"

  /** The maximum number of bytes that this cache should use to store its data. */
  get maxSize(): number {
    return this._maxSize
  }

  set maxSize(maxSize) {
    this._maxSize = maxSize
    if (this.initialized) {
      this.cleanupTask.runOnce()
      // this.cleanupQueue.schedule(this.cleanupTask) // Trim the existing store if necessary.
    }
  }

  /*
   * This cache uses a journal file named "journal". A typical journal file looks like this:
   *
   *     libcore.io.DiskLruCache
   *     1
   *     100
   *     2
   *
   *     CLEAN 3400330d1dfc7f3f7f4b8d4d803dfcf6 832 21054
   *     DIRTY 335c4c6028171cfddfbaae1a9c313c52
   *     CLEAN 335c4c6028171cfddfbaae1a9c313c52 3934 2342
   *     REMOVE 335c4c6028171cfddfbaae1a9c313c52
   *     DIRTY 1ab96a171faeeee38496d8b330771a7a
   *     CLEAN 1ab96a171faeeee38496d8b330771a7a 1600 234
   *     READ 335c4c6028171cfddfbaae1a9c313c52
   *     READ 3400330d1dfc7f3f7f4b8d4d803dfcf6
   *
   * The first five lines of the journal form its header. They are the constant string
   * "libcore.io.DiskLruCache", the disk cache's version, the application's version, the value
   * count, and a blank line.
   *
   * Each of the subsequent lines in the file is a record of the state of a cache entry. Each line
   * contains space-separated values: a state, a key, and optional state-specific values.
   *
   *   o DIRTY lines track that an entry is actively being created or updated. Every successful
   *     DIRTY action should be followed by a CLEAN or REMOVE action. DIRTY lines without a matching
   *     CLEAN or REMOVE indicate that temporary files may need to be deleted.
   *
   *   o CLEAN lines track a cache entry that has been successfully published and may be read. A
   *     publish line is followed by the lengths of each of its values.
   *
   *   o READ lines track accesses for LRU.
   *
   *   o REMOVE lines track entries that have been deleted.
   *
   * The journal file is appended to as cache operations occur. The journal may occasionally be
   * compacted by dropping redundant lines. A temporary file named "journal.tmp" will be used during
   * compaction; that file should be deleted if it exists when the cache is opened.
   */

  private journalFile: string
  private journalFileTmp: string
  private journalFileBackup: string
  private _size: number = 0
  private journalWriter: fs.Stream | null = null
  lruEntries = new util.LRUCache<string, Entry>() // new LinkedHashMap<String, Entry>(0, 0.75, true)
  private redundantOpCount: number = 0
  private hasJournalErrors: boolean = false
  civilizedFileSystem: boolean = false

  // Must be read and written when synchronized on 'this'.
  private initialized: boolean = false
  closed: boolean = false
  private mostRecentTrimFailed: boolean = false
  private mostRecentRebuildFailed: boolean = false

  /**
   * To differentiate between old and current snapshots, each entry is given a sequence number each
   * time an edit is committed. A snapshot is stale if its sequence number is not equal to its
   * entry's sequence number.
   */
  private nextSequenceNumber: number = 0

  private cleanupQueue: TaskQueue
  private cleanupTask: Task = {
    name: '$okHttpName Cache',
    runOnce: (): number => {
      if (!this.initialized || this.closed){
        return -1
      }
      try{
        this.trimToSize()
      }catch (e){
        this.mostRecentTrimFailed = true
      }

      try {
        if (this.journalRebuildRequired()) {
          this.rebuildJournal()
          this.redundantOpCount = 0
        }
      } catch (_) {
        this.mostRecentRebuildFailed = true
        this.journalWriter = new blackholeSink()
      }
      return -1
    }
  }


  init() {
    kotlinRequire(this.maxSize > 0, "maxSize <= 0")
    kotlinRequire(this.valueCount > 0, "valueCount <= 0")

    this.journalFile = joinPath(this.directory, DiskLruCache.JOURNAL_FILE)
    this.journalFileTmp = joinPath(this.directory, DiskLruCache.JOURNAL_FILE_TEMP)
    this.journalFileBackup = joinPath(this.directory, DiskLruCache.JOURNAL_FILE_BACKUP)
  }

  // @Synchronized @Throws(IOException::class)
  initialize() {
    // this.assertThreadHoldsLock()

    if (this.initialized) {
      return // Already initialized.
    }

    // If a bkp file exists, use it instead.
    if (this.fileSystem.exists(this.journalFileBackup)) {
      // If journal file also exists just delete backup file.
      if (this.fileSystem.exists(this.journalFile)) {
        this.fileSystem.delete(this.journalFileBackup)
      } else {
        this.fileSystem.rename(this.journalFileBackup, this.journalFile)
      }
    }

    this.civilizedFileSystem = this.fileSystem.isCivilized(this.journalFileBackup)

    // Prefer to pick up where we left off.
    if (this.fileSystem.exists(this.journalFile)) {
      try {
        this.readJournal()
        this.processJournal()
        this.initialized = true
        return
      } catch (journalIsCorrupt) {
        hilog.warn(1, '', `DiskLruCache ${this.directory} is corrupt: ${journalIsCorrupt.message}, removing`)
      }

      // The cache is corrupted, attempt to delete the contents of the directory. This can throw and
      // we'll let that propagate out as it likely means there is a severe filesystem problem.
      try {
        this.delete()
      } finally {
        this.closed = false
      }
    }

    this.rebuildJournal()

    this.initialized = true
  }

  // @Throws(IOException::class)
  private readJournal() {
    let source = this.fileSystem.source(this.journalFile)
    let magic: string = source.readLine()
    let version: string = source.readLine()
    let appVersionString: string = source.readLine()
    let valueCountString: string = source.readLine()
    let blank: string = source.readLine()
    if (DiskLruCache.MAGIC != magic ||
      DiskLruCache.VERSION_1 != version ||
      this.appVersion.toString() != appVersionString ||
      this.valueCount.toString() != valueCountString ||
      blank !== "") {
      throw new IOException(
        `unexpected journal header: [${magic}, ${version}, ${valueCountString}, ${blank}]`)
    }

    let lineCount = 0
    while (true) {
      try {
        this.readJournalLine(source.readLine())
        lineCount++
      } catch (_) {
        break // End of journal.
      }
    }

    this.redundantOpCount = lineCount - this.lruEntries.length

    // If we ended on a truncated line, rebuild the journal before appending to it.
    if (!source.isEnd()) { //!source.exhausted()
      this.rebuildJournal()
    } else {
      this.journalWriter = this.newJournalWriter()
    }
  }

  // @Throws(FileNotFoundException::class)
  private newJournalWriter(): fs.Stream {
    let fileSink = this.fileSystem.appendingSink(this.journalFile)
    let faultHidingSink = new FaultHidingSink(fileSink, (e: Error) => {
      this.hasJournalErrors = true
    })
    return faultHidingSink
  }

  // @Throws(IOException::class)
  private readJournalLine(line: string) {
    let firstSpace = line.indexOf(' ')
    if (firstSpace === -1) throw new IOException(`unexpected journal line: ${line}`)

    let keyBegin = firstSpace + 1
    let secondSpace = line.indexOf(' ', keyBegin)
    let key: string
    if (secondSpace == -1) {
      key = line.substring(keyBegin)
      if (firstSpace == DiskLruCache.REMOVE.length && line.startsWith(DiskLruCache.REMOVE)) {
        this.lruEntries.remove(key)
        return
      }
    } else {
      key = line.substring(keyBegin, secondSpace)
    }

    let entry: Entry | undefined = this.lruEntries.get(key)
    if (entry === undefined) {
      entry = new Entry(key, this)
      this.lruEntries.put(key,  entry)
    }

    if (secondSpace !== -1 && firstSpace === DiskLruCache.CLEAN.length && line.startsWith(DiskLruCache.CLEAN)){
      let parts = line.substring(secondSpace + 1).split(' ')
      entry.readable = true
      entry.currentEditor = null
      entry.setLengths(parts)
    }else if (secondSpace === -1 && firstSpace == DiskLruCache.DIRTY.length && line.startsWith(DiskLruCache.DIRTY)){
      entry.currentEditor = new Editor(entry, this)
    }else if (secondSpace === -1 && firstSpace == DiskLruCache.READ.length && line.startsWith(DiskLruCache.READ)) {
      // This work was already done by calling lruEntries.get().
    }else {
      throw new IOException(`unexpected journal line: ${line}`)
    }
  }

  /**
   * Computes the initial size and collects garbage as a part of opening the cache. Dirty entries
   * are assumed to be inconsistent and will be deleted.
   */
  // @Throws(IOException::class)
  private processJournal() {
    this.fileSystem.delete(this.journalFileTmp)
    for (let i of Array.from(this.lruEntries.keys())){
      let entry = this.lruEntries.get(i)
      if (entry.currentEditor === null || entry.currentEditor === undefined) {
        for (let t = 0; t < this.valueCount; t++){
          this._size += entry.lengths[t]
        }
      }else{
        entry.currentEditor = null
        for (let t = 0; t < this.valueCount; t++){
          this.fileSystem.delete(entry.cleanFiles[t])
          this.fileSystem.delete(entry.dirtyFiles[t])
        }
        this.lruEntries.remove(i)
      }
    }
  }

  /**
   * Creates a new journal that omits redundant information. This replaces the current journal if it
   * exists.
   */
  // @Synchronized @Throws(IOException::class)
  rebuildJournal() {
    this.journalWriter?.closeSync()
    let sink = this.fileSystem.sink(this.journalFileTmp)
    sink.writeSync(buffer.from(DiskLruCache.MAGIC + '\n').buffer)
    sink.writeSync(buffer.from(DiskLruCache.VERSION_1 + '\n').buffer)
    sink.writeSync(buffer.from(this.appVersion.toString() + '\n').buffer)
    sink.writeSync(buffer.from(this.valueCount.toString() + '\n').buffer)
    sink.writeSync(buffer.from('\n').buffer)
    for (let entry of this.lruEntries.values()) {
      if (entry.currentEditor !== null && entry.currentEditor !== undefined) {
        sink.writeSync(buffer.from(DiskLruCache.DIRTY + ' ' + entry.key + '\n').buffer)
      } else {
        sink.writeSync(buffer.from(DiskLruCache.CLEAN + ' ' + entry.key).buffer)
        entry.writeLengths(sink)
        sink.writeSync(buffer.from('\n').buffer)
      }
    }
    sink.flushSync()
    sink.closeSync()
    if (this.fileSystem.exists(this.journalFile)) {
      this.fileSystem.rename(this.journalFile, this.journalFileBackup)
    }
    this.fileSystem.rename(this.journalFileTmp, this.journalFile)
    this.fileSystem.delete(this.journalFileBackup)

    this.journalWriter = this.newJournalWriter()
    this.hasJournalErrors = false
    this.mostRecentRebuildFailed = false
  }

  /**
   * Returns a snapshot of the entry named [key], or null if it doesn't exist is not currently
   * readable. If a value is returned, it is moved to the head of the LRU queue.
   */
  // @Synchronized @Throws(IOException::class) operator fun
  get(key: string): Snapshot | null {
    this.initialize()
    this.checkNotClosed()
    this.validateKey(key)
    let entry = this.lruEntries.get(key)
    if (entry === undefined){
      return null
    }
    let snapshot = entry.snapshot()
    if (snapshot === null){
      return null
    }
    this.redundantOpCount++
    this.journalWriter?.writeSync(buffer.from(DiskLruCache.READ + ' ' + key + '\n').buffer)
    if (this.journalRebuildRequired()) {
      this.cleanupTask.runOnce()
      // this.cleanupQueue.schedule(this.cleanupTask)
    }
    return snapshot
  }

  /** Returns an editor for the entry named [key], or null if another edit is in progress. */
  // @Synchronized @Throws(IOException::class)
  // @JvmOverloads
  edit(key: string, expectedSequenceNumber: number = DiskLruCache.ANY_SEQUENCE_NUMBER): Editor | null {
    this.initialize()

    this.checkNotClosed()
    this.validateKey(key)
    let entry: Entry = this.lruEntries.get(key)
    if (expectedSequenceNumber !== DiskLruCache.ANY_SEQUENCE_NUMBER &&
      (entry === undefined || entry.sequenceNumber !== expectedSequenceNumber)) {
      return null // Snapshot is stale.
    }

    if (entry !== undefined && entry?.currentEditor !== null && entry?.currentEditor !== undefined) {
      return null // Another edit is in progress.
    }

    if (entry !== undefined && entry.lockingSourceCount !== 0) {
      return null // We can't write this file because a reader is still reading it.
    }

    if (this.mostRecentTrimFailed || this.mostRecentRebuildFailed) {
      // The OS has become our enemy! If the trim job failed, it means we are storing more data than
      // requested by the user. Do not allow edits so we do not go over that limit any further. If
      // the journal rebuild failed, the journal writer will not be active, meaning we will not be
      // able to record the edit, causing file leaks. In both cases, we want to retry the clean up
      // so we can get out of this state!
      this.cleanupTask.runOnce()
      // this.cleanupQueue.schedule(this.cleanupTask)
      return null
    }

    // Flush the journal before creating files to prevent file leaks.
    let journalWriter = this.journalWriter
    journalWriter?.writeSync(buffer.from(DiskLruCache.DIRTY + ' ' + key + '\n').buffer)
    journalWriter?.flushSync()

    if (this.hasJournalErrors) {
      return null // Don't edit; the journal can't be written.
    }

    if (entry === undefined) {
      entry = new Entry(key, this)
      this.lruEntries.put(key, entry)
    }
    let editor = new Editor(entry, this)
    entry.currentEditor = editor
    return editor
  }

  /**
   * Returns the number of bytes currently being used to store the values in this cache. This may be
   * greater than the max size if a background deletion is pending.
   */
  // @Synchronized @Throws(IOException::class)
  size(): number {
    this.initialize()
    return this._size
  }

  // @Synchronized @Throws(IOException::class)
  completeEdit(editor: Editor, success: boolean) {
    let entry = editor.entry
    kotlinCheck(entry.currentEditor === editor, "")

    // If this edit is creating the entry for the first time, every index must have a value.
    if (success && !entry.readable) {
      for (let i = 0; i < this.valueCount; i++){
        if (!editor.written!![i]) {
          editor.abort()
          throw new IllegalStateException("Newly created entry didn't create value for index $i")
        }
        if (!this.fileSystem.exists(entry.dirtyFiles[i])) {
          editor.abort()
          return
        }
      }
    }

    for (let i = 0; i < this.valueCount; i++){
      let dirty = entry.dirtyFiles[i]
      if (success && !entry.zombie) {
        if (this.fileSystem.exists(dirty)) {
          let clean = entry.cleanFiles[i]
          this.fileSystem.rename(dirty, clean)
          let oldLength = entry.lengths[i]
          let newLength = this.fileSystem.size(clean)
          entry.lengths[i] = newLength
          this._size = this._size - oldLength + newLength
        }
      } else {
        this.fileSystem.delete(dirty)
      }
    }

    entry.currentEditor = null
    if (entry.zombie) {
      this.removeEntry(entry)
      return
    }

    this.redundantOpCount++
    if (entry.readable || success){
      entry.readable = true
      this.journalWriter?.writeSync(buffer.from(DiskLruCache.CLEAN + ' ' + entry.key).buffer)
      entry.writeLengths(this.journalWriter)
      this.journalWriter?.writeSync(buffer.from('\n').buffer)
      if (success) {
        entry.sequenceNumber = this.nextSequenceNumber++
      }
    } else {
      this.lruEntries.remove(entry.key)
      this.journalWriter?.writeSync(buffer.from(DiskLruCache.REMOVE + ' ' + entry.key + '\n').buffer)
    }
    this.journalWriter?.flushSync()
    if (this._size > this._maxSize || this.journalRebuildRequired()) {
      this.cleanupTask.runOnce()
      // this.cleanupQueue.schedule(this.cleanupTask)
    }
  }

  /**
   * We only rebuild the journal when it will halve the size of the journal and eliminate at least
   * 2000 ops.
   */
  private journalRebuildRequired(): boolean {
    let redundantOpCompactThreshold = 2000
    return this.redundantOpCount >= redundantOpCompactThreshold &&
      this.redundantOpCount >= this.lruEntries.length
  }

  /**
   * Drops the entry for [key] if it exists and can be removed. If the entry for [key] is currently
   * being edited, that edit will complete normally but its value will not be stored.
   *
   * @return true if an entry was removed.
   */
  // @Synchronized @Throws(IOException::class)
  remove(key: string): boolean {
    this.initialize()

    this.checkNotClosed()
    this.validateKey(key)
    let entry = this.lruEntries.get(key)
    if (entry === undefined){
      return false
    }
    let removed = this.removeEntry(entry)
    if (removed && this._size <= this.maxSize) this.mostRecentTrimFailed = false
    return removed
  }

  // @Throws(IOException::class)
  removeEntry(entry: Entry): boolean {
    // If we can't delete files that are still open, mark this entry as a zombie so its files will
    // be deleted when those files are closed.
    if (!this.civilizedFileSystem) {
      if (entry.lockingSourceCount > 0) {
        // Mark this entry as 'DIRTY' so that if the process crashes this entry won't be used.
        this.journalWriter?.writeSync(buffer.from(DiskLruCache.DIRTY + ' ' + entry.key + '\n').buffer)
        this.journalWriter?.flushSync()
      }
      if (entry.lockingSourceCount > 0 || (entry.currentEditor !== null && entry.currentEditor !== undefined)) {
        entry.zombie = true
        return true
      }
    }

    entry.currentEditor?.detach() // Prevent the edit from completing normally.

    for (let i = 0; i < this.valueCount; i++){
      this.fileSystem.delete(entry.cleanFiles[i])
      this._size -= entry.lengths[i]
      entry.lengths[i] = 0
    }

    this.redundantOpCount++
    this.journalWriter?.writeSync(buffer.from(DiskLruCache.REMOVE + ' ' + entry.key + '\n').buffer)
    this.lruEntries.remove(entry.key)

    if (this.journalRebuildRequired()) {
      this.cleanupTask.runOnce()
      // this.cleanupQueue.schedule(this.cleanupTask)
    }

    return true
  }

  // @Synchronized
  private checkNotClosed() {
    kotlinCheck(!this.closed, "cache is closed")
  }

  /** Force buffered operations to the filesystem. */
  // @Synchronized @Throws(IOException::class)
  flush() {
    if (!this.initialized) return

    this.checkNotClosed()
    this.trimToSize()
    this.journalWriter?.flushSync()
  }

  // @Synchronized
  isClosed(): boolean {
    return this.closed
  }

  /** Closes this cache. Stored values will remain on the filesystem. */
  // @Synchronized @Throws(IOException::class)
  close() {
    if (!this.initialized || this.closed) {
      this.closed = true
      return
    }

    // Copying for concurrent iteration.
    for (let entry of this.lruEntries.values()) {
      if (entry.currentEditor !== null && entry.currentEditor !== undefined) {
        entry.currentEditor?.detach() // Prevent the edit from completing normally.
      }
    }

    this.trimToSize()
    this.journalWriter?.closeSync()
    this.journalWriter = null
    this.closed = true
  }

  // @Throws(IOException::class)
  trimToSize() {
    while (this._size > this.maxSize) {
      if (!this.removeOldestEntry()) return
    }
    this.mostRecentTrimFailed = false
  }

  /** Returns true if an entry was removed. This will return false if all entries are zombies. */
  private removeOldestEntry(): boolean {
    for (let toEvict of this.lruEntries.values()) {
      if (!toEvict.zombie) {
        this.removeEntry(toEvict)
        return true
      }
    }
    return false
  }

  /**
   * Closes the cache and deletes all of its stored values. This will delete all files in the cache
   * directory including files that weren't created by the cache.
   */
  // @Throws(IOException::class)
  delete() {
    this.close()
    this.fileSystem.deleteContents(this.directory)
  }

  /**
   * Deletes all stored values from the cache. In-flight edits will complete normally but their
   * values will not be stored.
   */
  // @Synchronized @Throws(IOException::class)
  evictAll() {
    this.initialize()
    // Copying for concurrent iteration.
    for (let entry of this.lruEntries.values()) {
      this.removeEntry(entry)
    }
    this.mostRecentTrimFailed = false
  }

  private validateKey(key: string) {
    kotlinRequire(DiskLruCache.LEGAL_KEY_PATTERN.test(key), `keys must match regex [a-z0-9_-]{1,120}: "${key}"`)
  }

  /**
   * Returns an iterator over the cache's current entries. This iterator doesn't throw
   * `ConcurrentModificationException`, but if new entries are added while iterating, those new
   * entries will not be returned by the iterator. If existing entries are removed during iteration,
   * they will be absent (unless they were already returned).
   *
   * If there are I/O problems during iteration, this iterator fails silently. For example, if the
   * hosting filesystem becomes unreachable, the iterator will omit elements rather than throwing
   * exceptions.
   *
   * **The caller must [close][Snapshot.close]** each snapshot returned by [Iterator.next]. Failing
   * to do so leaks open files!
   */
  // @Synchronized @Throws(IOException::class)
  snapshots(): MutableIterator<Snapshot> {
    this.initialize()
    let delegate = Array.from(this.lruEntries.values())
    let delegateIndex = 0;
    let nextSnapshot: Snapshot | null = null;
    let removeSnapshot: Snapshot | null = null;

    let hasNext = (): boolean=> {
      if (nextSnapshot !== null) return true;
      if (this.closed) return false;
      while (delegateIndex < delegate.length) {
        const entry = delegate[delegateIndex++];
        let tempSnapshot = entry.snapshot();
        nextSnapshot = tempSnapshot
        if (nextSnapshot === null){
          continue
        }
        return true;
      }
      return false;
    }

    let next = (): Snapshot =>{
      if (!hasNext()) {
        throw new NoSuchElementException('');
      }
      removeSnapshot = nextSnapshot;
      nextSnapshot = null;
      return removeSnapshot!;
    }

    let remove = ():void => {
      kotlinCheckNotNull(removeSnapshot, "remove() before next()")
      const key = removeSnapshot.key();
      try {
        this.remove(key); // 从原始 lruEntries 删除
      } catch (e) {
        // 忽略 IO 异常（静默失败）
      } finally {
        removeSnapshot = null;
      }
    }
    return {hasNext: hasNext, next: next, remove: remove} as MutableIterator<Snapshot>;
  }
}

/** A snapshot of the values for an entry. */
export class Snapshot{
  private _key: string
  private sequenceNumber: number
  private sources: Array<FileReader>
  private lengths: Array<number>
  constructor(key: string, sequenceNumber: number, sources: Array<FileReader>, lengths: Array<number>, private diskLruCache: DiskLruCache) {
    this._key = key
    this.sequenceNumber = sequenceNumber
    this.sources = sources
    this.lengths = lengths
  }
  key(): string {
    return this._key
  }

  /**
   * Returns an editor for this snapshot's entry, or null if either the entry has changed since
   * this snapshot was created or if another edit is in progress.
   */
  // @Throws(IOException::class)
  edit(): Editor | null{
    return this.diskLruCache.edit(this._key, this.sequenceNumber)
  }

  /** Returns the unbuffered stream with the value for [index]. */
  getSource(index: number): FileReader{
    return this.sources[index]
  }

  /** Returns the byte length of the value for [index]. */
  getLength(index: number): number{
    return this.lengths[index]
  }

  close() {
    for (let source of this.sources) {
      source.close()
    }
  }
}



/** Edits the values for an entry. */
export class Editor{
  constructor(public entry: Entry, private diskLruCache: DiskLruCache) {
    if (!entry.readable){
      this.written = new Array<boolean>(this.diskLruCache.valueCount).fill(false)
    }
  }
  written: Array<boolean> | null = null
  private done: boolean = false

  /**
   * Prevents this editor from completing normally. This is necessary either when the edit causes
   * an I/O error, or if the target entry is evicted while this editor is active. In either case
   * we delete the editor's created files and prevent new files from being created. Note that once
   * an editor has been detached it is possible for another editor to edit the entry.
   */
  detach() {
    if (this.entry.currentEditor === this) {
      if (this.diskLruCache.civilizedFileSystem) {
        this.diskLruCache.completeEdit(this, false) // Delete it now.
      } else {
        this.entry.zombie = true // We can't delete it until the current edit completes.
      }
    }
  }

  /**
   * Returns an unbuffered input stream to read the last committed value, or null if no value has
   * been committed.
   */
  newSource(index: number): FileReader | null {
  //   synchronized(this@DiskLruCache) {
    kotlinCheck(!this.done, "")
    if (!this.entry.readable || this.entry.currentEditor != this || this.entry.zombie) {
      return null
    }
    try{
      return this.diskLruCache.fileSystem.source(this.entry.dirtyFiles[index])
    }catch (e) {
      return null
    }
  // }
  }

  /**
   * Returns a new unbuffered output stream to write the value at [index]. If the underlying
   * output stream encounters errors when writing to the filesystem, this edit will be aborted
   * when [commit] is called. The returned output stream does not throw IOExceptions.
   */
  newSink(index: number): fs.Stream {
    // synchronized(this@DiskLruCache) {
    kotlinCheck(!this.done, "")
    if (this.entry.currentEditor !== this) {
      return new blackholeSink()
    }
    if (!this.entry.readable) {
      this.written[index] = true
    }
    let dirtyFile = this.entry.dirtyFiles[index]
    let sink: fs.Stream
    try {
      sink = this.diskLruCache.fileSystem.sink(dirtyFile)
    } catch (_) {
      return new blackholeSink()
    }

    return new FaultHidingSink(sink, (e: Error) => {
      this.detach()
    })
}

  /**
   * Commits this edit so it is visible to readers. This releases the edit lock so another edit
   * may be started on the same key.
   */
  // @Throws(IOException::class)
  commit() {
    // synchronized(this@DiskLruCache) {
    kotlinCheck(!this.done, "")
    if (this.entry.currentEditor === this) {
      this.diskLruCache.completeEdit(this, true)
    }
    this.done = true
    // }
  }

  /**
   * Aborts this edit. This releases the edit lock so another edit may be started on the same
   * key.
   */
  // @Throws(IOException::class)
  abort() {
    // synchronized(this@DiskLruCache) {
    kotlinCheck(!this.done, "")
    if (this.entry.currentEditor == this) {
      this.diskLruCache.completeEdit(this, false)
    }
    this.done = true
  }
  // }
}


export class Entry{
  key: string
  constructor(key: string, private diskLruCache: DiskLruCache) {
    this.key = key
    this.lengths = new Array<number>(diskLruCache.valueCount).fill(0)
    this.init()
  }
  /** Lengths of this entry's files. */
  lengths: number[]
  cleanFiles = new Array<string>()
  dirtyFiles = new Array<string>()

  /** True if this entry has ever been published. */
  readable: boolean = false

  /** True if this entry must be deleted when the current edit or read completes. */
  zombie: boolean = false

  /**
   * The ongoing edit or null if this entry is not being edited. When setting this to null the
   * entry must be removed if it is a zombie.
   */
  currentEditor: Editor | null = null

  /**
   * Sources currently reading this entry before a write or delete can proceed. When decrementing
   * this to zero, the entry must be removed if it is a zombie.
   */
  lockingSourceCount = 0

  /** The sequence number of the most recently committed edit to this entry. */
  sequenceNumber: number = 0
  init(){
    // The names are repetitive so re-use the same builder to avoid allocations.
    let fileBuilder = this.key + '.'
    let truncateTo = fileBuilder.length
    for (let i = 0; i < this.diskLruCache.valueCount; i++){
      fileBuilder += i;
      this.cleanFiles.push(joinPath(this.diskLruCache.directory, fileBuilder))
      fileBuilder += ".tmp"
      this.dirtyFiles.push(joinPath(this.diskLruCache.directory, fileBuilder))
      fileBuilder = fileBuilder.slice(0, truncateTo)
    }
  }

  /** Set lengths using decimal numbers like "10123". */
  // @Throws(IOException::class)
  setLengths(strings: Array<string>) {
    if (strings.length != this.diskLruCache.valueCount) {
      throw this.invalidLengths(strings)
    }

    try {
      for (let i = 0; i < strings.length; i++){
        this.lengths[i] = parseInt(strings[i], 10)
      }
    } catch (_) {
      throw this.invalidLengths(strings)
    }
  }

  /** Append space-prefixed lengths to [writer]. */
  // @Throws(IOException::class)
  writeLengths(writer: fs.Stream) {
    for (const length of this.lengths){
      writer.writeSync(buffer.from(' '+length.toString()).buffer)
    }
  }

  // @Throws(IOException::class)
  private invalidLengths(strings: Array<string>) {
    throw new IOException(`unexpected journal line: ${strings.toString()}`)
  }

  /**
   * Returns a snapshot of this entry. This opens all streams eagerly to guarantee that we see a
   * single published snapshot. If we opened streams lazily then the streams could come from
   * different edits.
   */
  snapshot(): Snapshot | null {
    // this@DiskLruCache.assertThreadHoldsLock()
    if (!this.readable) return null
    if (!this.diskLruCache.civilizedFileSystem && ((this.currentEditor !== null && this.currentEditor !== undefined) || this.zombie)) return null

    let sources = new Array<FileReader>()
    let lengths = Array.from(this.lengths) // Defensive copy since these can be zeroed out.
    try {
      for (let i = 0; i < this.diskLruCache.valueCount; i++) {
        sources.push(this.newSource(i))
      }
      return new Snapshot(this.key, this.sequenceNumber, sources, lengths, this.diskLruCache)
    } catch (_) {
      // A file must have been deleted manually!
      for (let source of sources) {
        source.close()
      }
      // Since the entry is no longer valid, remove it so the metadata is accurate (i.e. the cache
      // size.)
      try {
        this.diskLruCache.removeEntry(this)
      } catch (_) {
      }
      return null
    }
  }

  private newSource(index: number): FileReader {
    let fileSource = this.diskLruCache.fileSystem.source(this.cleanFiles[index])
    if (this.diskLruCache.civilizedFileSystem) return fileSource

    this.lockingSourceCount++
    let that = this
    class ForwardingSource extends FileReader{
      private closed = false
      override close(): void {
        if (!this.closed){
          this.closed = true
          // synchronized(this@DiskLruCache) {
          that.lockingSourceCount--
          if (that.lockingSourceCount == 0 && that.zombie) {
            that.diskLruCache.removeEntry(that) //(this@Entry)
          }
          // }
        }
      }
    }
    return new ForwardingSource(fileSource)
  }
}

export interface MutableIterator<T> {
  hasNext(): boolean;
  next(): T;
  remove(): void;
}