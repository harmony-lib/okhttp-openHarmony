
import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium'
import {
  Cache,
  Request,
  Response,
  Headers,
  Protocol,
  HttpUrl,
  CacheStrategy,
  CacheStrategyFactory,
  RequestBody
} from '@harmony-lib/okhttp'
import { GlobalContext } from '../testability/GlobalContext'

export default function CacheTest() {
  describe('CacheTest', () => {
    let cache: Cache
    let cacheDir: string

    beforeEach(async () => {
      const context = GlobalContext.getContext().getValue('context') as Context
      // 为每个测试创建独立的缓存目录
      cacheDir = context.cacheDir + '/test_cache_' + Date.now()
      cache = new Cache(cacheDir, 10 * 1024 * 1024) // 10MB
    })

    afterEach(async () => {
      try {
        cache.delete()
      } catch (_) {
        // 忽略删除错误
      }
    })

    // ========== 基础功能测试 ==========

    it('testCacheConstruction', 0, async (done: Function) => {
      expect(cache !== null).assertTrue()
      expect(cache.maxSize()).assertEqual(10 * 1024 * 1024)
      expect(cache.isClosed).assertFalse()
      done()
    })

    it('testCacheDirectory', 0, async (done: Function) => {
      const dir = cache.directory
      expect(dir !== null).assertTrue()
      expect(dir).assertContain('test_cache_')
      done()
    })

    it('testCacheInitialize', 0, async (done: Function) => {
      // 初始化缓存
      cache.initialize()
      expect(cache.isClosed).assertFalse()
      done()
    })

    it('testCacheClose', 0, async (done: Function) => {
      cache.initialize()
      cache.close()
      expect(cache.isClosed).assertTrue()
      done()
    })

    // ========== 静态方法测试 ==========

    it('testCacheKey', 0, async (done: Function) => {
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/path')!
      const url2 = HttpUrl.StringToHttpUrl('https://example.com/path')!
      const url3 = HttpUrl.StringToHttpUrl('https://example.com/different')!

      const key1 = Cache.key(url1)
      const key2 = Cache.key(url2)
      const key3 = Cache.key(url3)

      // 相同 URL 应该生成相同的 key
      expect(key1).assertEqual(key2)
      // 不同 URL 应该生成不同的 key
      expect(key1 !== key3).assertTrue()
      // Key 应该是 MD5 hex 格式 (32 字符)
      expect(key1.length).assertEqual(32)
      done()
    })

    it('testCacheKeyDifferentSchemes', 0, async (done: Function) => {
      const httpUrl = HttpUrl.StringToHttpUrl('http://example.com/path')!
      const httpsUrl = HttpUrl.StringToHttpUrl('https://example.com/path')!

      const httpKey = Cache.key(httpUrl)
      const httpsKey = Cache.key(httpsUrl)

      // 不同协议应该生成不同的 key
      expect(httpKey !== httpsKey).assertTrue()
      done()
    })

    it('testCacheKeyWithQueryParams', 0, async (done: Function) => {
      const url1 = HttpUrl.StringToHttpUrl('https://example.com/path?a=1')!
      const url2 = HttpUrl.StringToHttpUrl('https://example.com/path?a=2')!

      const key1 = Cache.key(url1)
      const key2 = Cache.key(url2)

      // 不同查询参数应该生成不同的 key
      expect(key1 !== key2).assertTrue()
      done()
    })

    // ========== 统计计数测试 ==========

    it('testInitialCounts', 0, async (done: Function) => {
      expect(cache.requestCount()).assertEqual(0)
      expect(cache.networkCount()).assertEqual(0)
      expect(cache.hitCount()).assertEqual(0)
      expect(cache.writeSuccessCount()).assertEqual(0)
      expect(cache.writeAbortCount()).assertEqual(0)
      done()
    })

    it('testTrackResponseWithNetworkRequest', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://example.com/test')
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      // 创建一个有 networkRequest 的 CacheStrategy
      const strategy = new CacheStrategy(request, null)

      cache.trackResponse(strategy)

      expect(cache.requestCount()).assertEqual(1)
      expect(cache.networkCount()).assertEqual(1)
      expect(cache.hitCount()).assertEqual(0)
      done()
    })

    it('testTrackResponseWithCacheResponse', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://example.com/test')
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      // 创建一个有 cacheResponse 的 CacheStrategy
      const strategy = new CacheStrategy(null, response)

      cache.trackResponse(strategy)

      expect(cache.requestCount()).assertEqual(1)
      expect(cache.networkCount()).assertEqual(0)
      expect(cache.hitCount()).assertEqual(1)
      done()
    })

    it('testTrackConditionalCacheHit', 0, async (done: Function) => {
      cache.trackConditionalCacheHit()
      expect(cache.hitCount()).assertEqual(1)

      cache.trackConditionalCacheHit()
      expect(cache.hitCount()).assertEqual(2)
      done()
    })

    // ========== 缓存大小测试 ==========

    it('testCacheSize', 0, async (done: Function) => {
      cache.initialize()
      // 初始大小应该为 0 或很小
      const initialSize = cache.size()
      expect(initialSize >= 0).assertTrue()
      done()
    })

    it('testCacheMaxSize', 0, async (done: Function) => {
      expect(cache.maxSize()).assertEqual(10 * 1024 * 1024)

      // 创建一个更小的缓存
      const smallCacheDir = cacheDir + '_small'
      const smallCache = new Cache(smallCacheDir, 1024)
      expect(smallCache.maxSize()).assertEqual(1024)

      try {
        smallCache.delete()
      } catch (_) {}
      done()
    })

    // ========== 缓存操作测试 ==========

    it('testEvictAll', 0, async (done: Function) => {
      cache.initialize()
      cache.evictAll()
      // 清空后大小应该为 0
      expect(cache.size()).assertEqual(0)
      done()
    })

    it('testFlush', 0, async (done: Function) => {
      cache.initialize()
      // flush 不应该抛出异常
      try {
        cache.flush()
        expect(true).assertTrue()
      } catch (e) {
        expect(false).assertTrue()
      }
      done()
    })

    // ========== 常量测试 ==========

    it('testCacheConstants', 0, async (done: Function) => {
      expect(Cache.VERSION).assertEqual(201105)
      expect(Cache.ENTRY_METADATA).assertEqual(0)
      expect(Cache.ENTRY_BODY).assertEqual(1)
      expect(Cache.ENTRY_COUNT).assertEqual(2)
      done()
    })

    // ========== GET 请求缓存测试 ==========

    it('testGetReturnsNullForMissingEntry', 0, async (done: Function) => {
      cache.initialize()

      const request = new Request.Builder()
        .url('https://example.com/not-cached')
        .build()

      const response = cache.get(request)
      expect(response).assertNull()
      done()
    })

    // ========== PUT 请求测试 ==========

    it('testPutReturnsNullForNonGetRequest', 0, async (done: Function) => {
      cache.initialize()

      const emptyBody = RequestBody.StringToRequestBody('')
      const request = new Request.Builder()
        .url('https://example.com/test')
        .method('POST', emptyBody)
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      const cacheRequest = cache.put(response)
      // POST 请求不应该被缓存
      expect(cacheRequest).assertNull()
      done()
    })

    it('testPutReturnsNullForVaryAll', 0, async (done: Function) => {
      cache.initialize()

      const request = new Request.Builder()
        .url('https://example.com/test')
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .header('Vary', '*')  // Vary: * 表示不能缓存
        .build()

      const cacheRequest = cache.put(response)
      expect(cacheRequest).assertNull()
      done()
    })

    // ========== URL 迭代器测试 ==========

    it('testUrlsIteratorEmpty', 0, async (done: Function) => {
      cache.initialize()

      const iterator = cache.urls()
      expect(iterator.hasNext()).assertFalse()
      done()
    })

    it('testUrlsIteratorRemoveBeforeNextThrows', 0, async (done: Function) => {
      cache.initialize()

      const iterator = cache.urls()
      try {
        iterator.remove()
        expect(false).assertTrue() // Should not reach here
      } catch (e) {
        expect((e as Error).message).assertContain('remove() before next()')
      }
      done()
    })

    // ========== 缓存删除测试 ==========

    it('testDelete', 0, async (done: Function) => {
      cache.initialize()

      // 删除缓存
      cache.delete()

      // 删除后应该关闭
      expect(cache.isClosed).assertTrue()
      done()
    })

    // ========== 多次操作测试 ==========

    it('testMultipleTrackResponse', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://example.com/test')
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      // 模拟多次请求
      for (let i = 0; i < 5; i++) {
        const strategy = new CacheStrategy(request, null)
        cache.trackResponse(strategy)
      }

      expect(cache.requestCount()).assertEqual(5)
      expect(cache.networkCount()).assertEqual(5)
      done()
    })

    it('testMixedCacheHitsAndMisses', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://example.com/test')
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      // 3 次网络请求
      for (let i = 0; i < 3; i++) {
        const strategy = new CacheStrategy(request, null)
        cache.trackResponse(strategy)
      }

      // 2 次缓存命中
      for (let i = 0; i < 2; i++) {
        const strategy = new CacheStrategy(null, response)
        cache.trackResponse(strategy)
      }

      expect(cache.requestCount()).assertEqual(5)
      expect(cache.networkCount()).assertEqual(3)
      expect(cache.hitCount()).assertEqual(2)
      done()
    })

    // ========== 边界情况测试 ==========

    it('testCacheWithSmallMaxSize', 0, async (done: Function) => {
      const smallCacheDir = cacheDir + '_tiny'
      // maxSize 必须大于 0
      const smallCache = new Cache(smallCacheDir, 1)

      expect(smallCache.maxSize()).assertEqual(1)

      try {
        smallCache.delete()
      } catch (_) {}
      done()
    })

    it('testCacheWithLargeMaxSize', 0, async (done: Function) => {
      const largeCacheDir = cacheDir + '_large'
      const largeSize = 1024 * 1024 * 1024 // 1GB
      const largeCache = new Cache(largeCacheDir, largeSize)

      expect(largeCache.maxSize()).assertEqual(largeSize)

      try {
        largeCache.delete()
      } catch (_) {}
      done()
    })

    // ========== HttpMethod.invalidatesCache 相关测试 ==========

    it('testPutReturnsNullForDeleteRequest', 0, async (done: Function) => {
      cache.initialize()

      const emptyBody = RequestBody.StringToRequestBody('')
      const request = new Request.Builder()
        .url('https://example.com/test')
        .method('DELETE', emptyBody)
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      const cacheRequest = cache.put(response)
      // DELETE 请求会使缓存失效
      expect(cacheRequest).assertNull()
      done()
    })

    it('testPutReturnsNullForPatchRequest', 0, async (done: Function) => {
      cache.initialize()

      const emptyBody = RequestBody.StringToRequestBody('')
      const request = new Request.Builder()
        .url('https://example.com/test')
        .method('PATCH', emptyBody)
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      const cacheRequest = cache.put(response)
      // PATCH 请求会使缓存失效
      expect(cacheRequest).assertNull()
      done()
    })

    it('testPutReturnsNullForPutRequest', 0, async (done: Function) => {
      cache.initialize()

      const emptyBody = RequestBody.StringToRequestBody('')
      const request = new Request.Builder()
        .url('https://example.com/test')
        .method('PUT', emptyBody)
        .build()

      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(200)
        .message('OK')
        .build()

      const cacheRequest = cache.put(response)
      // PUT 请求会使缓存失效
      expect(cacheRequest).assertNull()
      done()
    })

    // ========== 缓存键一致性测试 ==========

    it('testCacheKeyConsistency', 0, async (done: Function) => {
      const url = HttpUrl.StringToHttpUrl('https://example.com/path/to/resource?query=value')!

      // 多次生成 key 应该一致
      const keys: string[] = []
      for (let i = 0; i < 10; i++) {
        keys.push(Cache.key(url))
      }

      // 所有 key 应该相同
      const firstKey = keys[0]
      for (const key of keys) {
        expect(key).assertEqual(firstKey)
      }
      done()
    })

    // ========== 重复操作测试 ==========

    it('testMultipleInitialize', 0, async (done: Function) => {
      // 多次初始化不应该抛出异常
      cache.initialize()
      cache.initialize()
      cache.initialize()

      expect(cache.isClosed).assertFalse()
      done()
    })

    it('testMultipleFlush', 0, async (done: Function) => {
      cache.initialize()

      // 多次 flush 不应该抛出异常
      cache.flush()
      cache.flush()
      cache.flush()

      expect(cache.isClosed).assertFalse()
      done()
    })

    it('testMultipleEvictAll', 0, async (done: Function) => {
      cache.initialize()

      // 多次清空不应该抛出异常
      cache.evictAll()
      cache.evictAll()
      cache.evictAll()

      expect(cache.size()).assertEqual(0)
      done()
    })
  })
}

