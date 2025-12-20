
import { SystemFileSystem } from '@harmony-lib/okhttp';
import { joinPath, getParentPath, getFileName, isDirectory } from '@harmony-lib/okhttp/src/main/ets/io/FileSystem';

import { describe, it, expect } from '@ohos/hypium';
import { fileIo as fs } from '@kit.CoreFileKit';
import { GlobalContext } from '../../testability/GlobalContext';
import { buffer } from '@kit.ArkTS';

export default function FileSystemTest() {
  describe('FileSystemTest', () => {
    const fileSystem = new SystemFileSystem()
    it('FileSystem_source', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      let content1 = 'hello FileSystem_source1\n'
      let content2 = 'hello FileSystem_source2\n'
      // 测试前准备: 创建文件并写入
      let filePath = joinPath(context.cacheDir, 'FileSystem_source.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.writeSync(fd.fd, content1);
      fs.writeSync(fd.fd, content2);
      fs.closeSync(fd)
      // 开始测试
      let source = fileSystem.source(filePath);
      let line1 = source.readLine()
      let line2 = source.readLine()
      expect(line1 + '\n').assertEqual(content1)
      expect(line2 + '\n').assertEqual(content2)
      source.close()
      done()
    })

    it('FileSystem_sink', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      let content = 'hello FileSystem_sink'
      // 测试前准备: 创建文件并写入
      let filePath = joinPath(context.cacheDir, 'FileSystem_sink.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.closeSync(fd)
      // 开始测试
      let sink = fileSystem.sink(filePath);
      let writeLen = sink.writeSync(content)
      expect(writeLen).assertEqual(buffer.from(content).length)
      sink.closeSync()
      done()
    })

    it('FileSystem_appendingSink', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      let content = 'hello FileSystem_appendingSink'
      // 测试前准备: 创建文件并写入
      let filePath = joinPath(context.cacheDir, 'FileSystem_appendingSink.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.writeSync(fd.fd, content);
      fs.closeSync(fd)
      // 开始测试
      let appendingSink = fileSystem.appendingSink(filePath);
      let writeLen = appendingSink.writeSync(content)
      appendingSink.flushSync()
      expect(writeLen).assertEqual(buffer.from(content).length)
      let size = fileSystem.size(filePath)
      expect(size).assertEqual(buffer.from(content).length * 2)
      appendingSink.closeSync()
      done()
    })

    it('FileSystem_exist', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      // 测试前准备: 创建文件并写入
      let filePath = joinPath(context.cacheDir, 'FileSystem_exist.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.closeSync(fd)
      // 开始测试
      let exist = fileSystem.exists(filePath)
      expect(exist).assertEqual(true)
      fileSystem.delete(filePath)
      exist = fileSystem.exists(filePath)
      expect(exist).assertEqual(false)
      done()
    })

    it('FileSystem_size', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      let content = 'hello FileSystem_size'
      // 测试前准备: 创建文件并写入
      let filePath = joinPath(context.cacheDir, 'FileSystem_size.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.writeSync(fd.fd, content);
      fs.closeSync(fd)
      // 开始测试
      let size = fileSystem.size(filePath)
      expect(size).assertEqual(buffer.from(content).length)
      done()
    })

    it('FileSystem_rename', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      let content = 'hello FileSystem_rename'
      // 测试前准备: 创建文件并写入
      let filePath = joinPath(context.cacheDir, 'FileSystem_rename.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.writeSync(fd.fd, content);
      fs.closeSync(fd)
      // 开始测试
      let newFilePath = joinPath(context.cacheDir, 'FileSystem_rename_new.txt')
      let exist = fileSystem.exists(filePath)
      expect(exist).assertEqual(true)
      fileSystem.rename(filePath, newFilePath)
      exist = fileSystem.exists(filePath)
      expect(exist).assertEqual(false)
      exist = fileSystem.exists(newFilePath)
      expect(exist).assertEqual(true)
      done()
    })

    it('FileSystem_delete', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      let content = 'hello FileSystem_delete'
      // 测试前准备: 创建文件并写入
      let filePath = joinPath(context.cacheDir, 'FileSystem_delete.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.writeSync(fd.fd, content);
      fs.closeSync(fd)
      // 开始测试
      let exist = fileSystem.exists(filePath)
      expect(exist).assertEqual(true)
      fileSystem.delete(filePath)
      exist = fileSystem.exists(filePath)
      expect(exist).assertEqual(false)
      done()
    })

    it('FileSystem_deleteContents', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      let content = 'hello FileSystem_deleteContents'
      // 测试前准备: 创建文件并写入
      let dirPath = joinPath(context.cacheDir, 'FileSystem')
      fs.mkdirSync(dirPath)
      let file1Path = joinPath(dirPath, 'FileSystem_deleteContents1.txt')
      let file2Path = joinPath(dirPath, 'FileSystem_deleteContents2.txt')
      let fd1 = fs.openSync(file1Path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.writeSync(fd1.fd, content);
      fs.closeSync(fd1)
      let fd2 = fs.openSync(file2Path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.writeSync(fd2.fd, content);
      fs.closeSync(fd2)
      // 开始测试
      let exist = fileSystem.exists(file1Path)
      expect(exist).assertEqual(true)
      exist = fileSystem.exists(file2Path)
      expect(exist).assertEqual(true)
      fileSystem.deleteContents(dirPath)
      exist = fileSystem.exists(file1Path)
      expect(exist).assertEqual(false)
      exist = fileSystem.exists(file2Path)
      expect(exist).assertEqual(false)
      done()
    })

    // ==================== 工具函数测试 ====================

    it('FileSystem_joinPath', 0, async (done: Function) => {
      // 测试基本路径拼接
      expect(joinPath('/data/cache', 'test.txt')).assertEqual('/data/cache/test.txt')
      // 测试自动处理斜杠
      expect(joinPath('/data/cache/', 'test.txt')).assertEqual('/data/cache/test.txt')
      expect(joinPath('/data/cache', '/test.txt')).assertEqual('/data/cache/test.txt')
      expect(joinPath('/data/cache/', '/test.txt')).assertEqual('/data/cache/test.txt')
      // 测试多层路径
      expect(joinPath('/data', 'cache/test.txt')).assertEqual('/data/cache/test.txt')
      done()
    })

    it('FileSystem_getParentPath', 0, async (done: Function) => {
      // 测试获取父目录
      expect(getParentPath('/data/cache/test.txt')).assertEqual('/data/cache')
      expect(getParentPath('/data/cache')).assertEqual('/data')
      expect(getParentPath('/data')).assertEqual(null)
      // 测试根目录
      expect(getParentPath('/')).assertEqual(null)
      // 测试相对路径
      expect(getParentPath('test.txt')).assertEqual(null)
      done()
    })

    it('FileSystem_getFileName', 0, async (done: Function) => {
      // 测试获取文件名
      expect(getFileName('/data/cache/test.txt')).assertEqual('test.txt')
      expect(getFileName('/data/cache/journal')).assertEqual('journal')
      expect(getFileName('test.txt')).assertEqual('test.txt')
      // 测试没有扩展名
      expect(getFileName('/data/cache/journal')).assertEqual('journal')
      // 测试路径末尾有斜杠
      expect(getFileName('/data/cache/')).assertEqual('')
      done()
    })

    it('FileSystem_isDirectory', 0, async (done: Function) => {
      let context = GlobalContext.getContext().getValue('context') as Context
      // 测试目录
      expect(isDirectory(context.cacheDir)).assertEqual(true)
      // 测试文件
      let filePath = joinPath(context.cacheDir, 'FileSystem_isDirectory_test.txt')
      let fd = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE)
      fs.closeSync(fd)
      expect(isDirectory(filePath)).assertEqual(false)
      // 测试不存在的路径
      expect(isDirectory('/non/existent/path')).assertEqual(false)
      // 清理
      fileSystem.delete(filePath)
      done()
    })

  })
}