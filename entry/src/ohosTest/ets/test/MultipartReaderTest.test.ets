
import { describe, it, expect, beforeEach } from '@ohos/hypium'
import { MultipartReader, Part } from '@harmony-lib/okhttp/src/main/ets/MultipartReader'
import { BufferedSource } from '@harmony-lib/okhttp/src/main/ets/okio/BufferedSource'
import { Headers } from '@harmony-lib/okhttp'
import { ProtocolException } from '@harmony-lib/okhttp/src/main/ets/Error/error'
import { util } from '@kit.ArkTS'

/**
 * 创建用于测试�?BufferedSource
 * 使用 BufferedSource.fromBytes() 静态方法创�?
 */
function createTestSource(data: string): BufferedSource {
  const encoder = new util.TextEncoder()
  const bytes = encoder.encode(data)
  return BufferedSource.fromBytes(bytes)
}

export default function MultipartReaderTest() {
  describe('MultipartReaderTest', () => {

    /**
     * 测试 MultipartReader 构造函�?- 使用 BufferedSource �?boundary
     */
    it('testConstructorWithSourceAndBoundary', 0, async (done: Function) => {
      const boundary = 'boundary123'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\nHello\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      expect(reader).not().assertNull()
      expect(reader.source).assertEqual(source)
      done()
    })

    /**
     * 测试读取单个 part
     */
    it('testReadSinglePart', 0, async (done: Function) => {
      const boundary = 'simple-boundary'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\nHello, World!\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
        if (part) {
          expect(part.headers.get('Content-Type')).assertEqual('text/plain')
        }

        const nextPart = await reader.nextPart()
        expect(nextPart).assertNull()
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试读取多个 parts
     */
    it('testReadMultipleParts', 0, async (done: Function) => {
      const boundary = 'multi-boundary'
      const body = [
        `--${boundary}\r\n`,
        'Content-Type: text/plain\r\n',
        '\r\n',
        'Part 1\r\n',
        `--${boundary}\r\n`,
        'Content-Type: text/html\r\n',
        '\r\n',
        '<p>Part 2</p>\r\n',
        `--${boundary}\r\n`,
        'Content-Type: application/json\r\n',
        '\r\n',
        '{"part": 3}\r\n',
        `--${boundary}--\r\n`
      ].join('')

      const source = createTestSource(body)
      const reader = new MultipartReader(source, boundary)

      try {
        const part1 = await reader.nextPart()
        expect(part1).not().assertNull()
        expect(part1?.headers.get('Content-Type')).assertEqual('text/plain')

        const part2 = await reader.nextPart()
        expect(part2).not().assertNull()
        expect(part2?.headers.get('Content-Type')).assertEqual('text/html')

        const part3 = await reader.nextPart()
        expect(part3).not().assertNull()
        expect(part3?.headers.get('Content-Type')).assertEqual('application/json')

        const noMoreParts = await reader.nextPart()
        expect(noMoreParts).assertNull()
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试关闭后再调用 nextPart 应该抛出异常
     */
    it('testNextPartAfterClose', 0, async (done: Function) => {
      const boundary = 'test-boundary'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\nHello\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)
      reader.close()

      try {
        await reader.nextPart()
        expect(false).assertTrue() // 应该不会执行到这�?
      } catch (e) {
        expect((e as Error).message).assertEqual('closed')
      }
      done()
    })

    /**
     * 测试多次调用 close 不会抛出异常
     */
    it('testMultipleCloseCalls', 0, async (done: Function) => {
      const boundary = 'test-boundary'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\nHello\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      // 多次调用 close 不应该抛出异�?
      reader.close()
      reader.close()
      reader.close()

      done()
    })

    /**
     * 测试 Part 类的 headers �?body 属�?
     */
    it('testPartProperties', 0, async (done: Function) => {
      const boundary = 'part-test'
      const body = [
        `--${boundary}\r\n`,
        'Content-Type: text/plain\r\n',
        'Content-Disposition: form-data; name="field1"\r\n',
        '\r\n',
        'value1\r\n',
        `--${boundary}--\r\n`
      ].join('')

      const source = createTestSource(body)
      const reader = new MultipartReader(source, boundary)

      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
        if (part) {
          expect(part.headers).not().assertNull()
          expect(part.body).not().assertNull()
          expect(part.headers.get('Content-Type')).assertEqual('text/plain')
          expect(part.headers.get('Content-Disposition')).assertContain('form-data')
        }
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试边界后有空白字符的情�?
     */
    it('testBoundaryWithWhitespace', 0, async (done: Function) => {
      const boundary = 'whitespace-test'
      // 边界后有空格和制表符
      const body = [
        `--${boundary} \t\r\n`,
        'Content-Type: text/plain\r\n',
        '\r\n',
        'content\r\n',
        `--${boundary}--\r\n`
      ].join('')

      const source = createTestSource(body)
      const reader = new MultipartReader(source, boundary)

      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试边界字符串包含特殊字�?
     */
    it('testBoundaryWithSpecialCharacters', 0, async (done: Function) => {
      const boundary = '----=_Part_123_456.789'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\nTest\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试 Part.close() 方法
     */
    it('testPartClose', 0, async (done: Function) => {
      const boundary = 'close-test'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\nHello\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
        if (part) {
          // 关闭 part 不应该抛出异�?
          part.close()
        }
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试没有任何 part 的情况（应该抛出异常�?
     */
    it('testNoPartsThrows', 0, async (done: Function) => {
      const boundary = 'empty-test'
      // 直接�?closing boundary 结束，没有任�?part
      const body = `--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      try {
        await reader.nextPart()
        expect(false).assertTrue() // 应该抛出异常
      } catch (e) {
        expect(e instanceof ProtocolException).assertTrue()
        expect((e as Error).message).assertContain('expected at least 1 part')
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试 noMoreParts 后再调用 nextPart 返回 null
     */
    it('testNextPartAfterNoMoreParts', 0, async (done: Function) => {
      const boundary = 'repeat-test'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\nHello\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      try {
        const part1 = await reader.nextPart()
        expect(part1).not().assertNull()

        const part2 = await reader.nextPart() // 返回 null，设�?noMoreParts
        expect(part2).assertNull()

        const part3 = await reader.nextPart() // 再次调用应该直接返回 null
        expect(part3).assertNull()
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试空的 part body
     */
    it('testEmptyPartBody', 0, async (done: Function) => {
      const boundary = 'empty-body'
      const body = `--${boundary}\r\nContent-Type: text/plain\r\n\r\n\r\n--${boundary}--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)

      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
        expect(part?.headers.get('Content-Type')).assertEqual('text/plain')
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试 Part headers 有多个�?
     */
    it('testPartWithMultipleHeaders', 0, async (done: Function) => {
      const boundary = 'multi-header'
      const body = [
        `--${boundary}\r\n`,
        'Content-Type: text/plain; charset=utf-8\r\n',
        'Content-Disposition: form-data; name="file"; filename="test.txt"\r\n',
        'Content-Transfer-Encoding: binary\r\n',
        'X-Custom-Header: custom-value\r\n',
        '\r\n',
        'file content\r\n',
        `--${boundary}--\r\n`
      ].join('')

      const source = createTestSource(body)
      const reader = new MultipartReader(source, boundary)

      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
        if (part) {
          expect(part.headers.get('Content-Type')).assertContain('text/plain')
          expect(part.headers.get('Content-Disposition')).assertContain('form-data')
          expect(part.headers.get('Content-Transfer-Encoding')).assertEqual('binary')
          expect(part.headers.get('X-Custom-Header')).assertEqual('custom-value')
        }
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试 dashDashBoundary 的正确构�?
     */
    it('testDashDashBoundaryConstruction', 0, async (done: Function) => {
      const boundary = 'test'
      const body = `--test\r\nContent-Type: text/plain\r\n\r\nHello\r\n--test--\r\n`
      const source = createTestSource(body)

      const reader = new MultipartReader(source, boundary)
      // 通过成功解析来验证边界构建正�?
      try {
        const part = await reader.nextPart()
        expect(part).not().assertNull()
      } finally {
        reader.close()
      }
      done()
    })

    /**
     * 测试 currentPart 在读取下一�?part 时被正确处理
     */
    it('testCurrentPartHandling', 0, async (done: Function) => {
      const boundary = 'current-part-test'
      const body = [
        `--${boundary}\r\n`,
        'Content-Type: text/plain\r\n',
        '\r\n',
        'Part 1 content\r\n',
        `--${boundary}\r\n`,
        'Content-Type: text/html\r\n',
        '\r\n',
        'Part 2 content\r\n',
        `--${boundary}--\r\n`
      ].join('')

      const source = createTestSource(body)
      const reader = new MultipartReader(source, boundary)

      try {
        const part1 = await reader.nextPart()
        expect(part1).not().assertNull()
        // 不读�?part1 的内容，直接获取下一�?part
        // nextPart 应该跳过 part1 的剩余内�?

        const part2 = await reader.nextPart()
        expect(part2).not().assertNull()
        expect(part2?.headers.get('Content-Type')).assertEqual('text/html')
      } finally {
        reader.close()
      }
      done()
    })

  })
}
