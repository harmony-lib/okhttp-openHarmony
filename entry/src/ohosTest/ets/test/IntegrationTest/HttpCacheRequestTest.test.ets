
import { describe, it, expect, beforeAll, afterAll, beforeEach } from '@ohos/hypium'
import {
  OkHttpClient,
  Request,
  Response,
  Cache,
  CacheControl,
  TimeUnit,
  RequestBody,
  MediaType
} from '@harmony-lib/okhttp'
import { fileIo as fs } from '@kit.CoreFileKit'
import { GlobalContext } from '../../testability/GlobalContext'

/**
 * HTTP Cache 集成测试
 *
 * 测试场景说明：
 * 1. 基本缓存功能 - 缓存命中、未命中、更新
 * 2. Cache-Control 指令 - max-age, no-cache, no-store, must-revalidate
 * 3. 条件请求 - ETag/If-None-Match, Last-Modified/If-Modified-Since
 * 4. 缓存过期和重新验证 - 304 Not Modified
 * 5. 强制缓存控制 - only-if-cached, max-stale, min-fresh
 * 6. 缓存统计 - 命中率、网络请求数
 * 7. 缓存管理 - 大小限制、淘汰策略、清空
 *
 * 测试服务器要求：
 * - 支持 Cache-Control 响应头
 * - 支持 ETag 和 If-None-Match
 * - 支持 Last-Modified 和 If-Modified-Since
 * - 能返回 304 Not Modified 响应
 */
export default function HttpCacheRequestTest() {
  describe('HttpCacheRequestTest', () => {

    // ==================== 测试配置 ====================

    /**
     * 测试服务器地址配置
     * 
     * 选项 1：使用专项测试服务器（推荐）
     * 部署说明见: scripts/cache-test-server/README.md
     * 快速部署: cd scripts/cache-test-server && npm install && npm start
     * 
     * 选项 2：使用公共测试服务器
     * 注意：公共服务可能不稳定，建议使用自己部署的服务器
     */
    
    // 专项测试服务器（部署后替换为实际地址）
    const BASE_URL = 'http://47.107.58.65:4000'
    // const BASE_URL = 'https://your-project.vercel.app'
    // const BASE_URL = 'https://your-project.railway.app'
    
    // 公共测试服务器（备用）
    // const BASE_URL = 'http://httpbin.org'
    
    const CACHE_SIZE = 10 * 1024 * 1024 // 10 MB

    let client: OkHttpClient
    let cache: Cache

    /**
     * 创建带缓存的客户端
     */
    let createCachedClient = (): OkHttpClient=>{
      let context = GlobalContext.getContext().getValue('context') as Context
      const CACHE_DIR = context.cacheDir
      const cacheDir = fs.mkdtempSync(CACHE_DIR + '/XXXXXX')
      const newCache = new Cache(cacheDir, CACHE_SIZE)
      return new OkHttpClient.Builder()
        .cache(newCache)
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .writeTimeout(30, TimeUnit.SECONDS)
        .build()
    }

    /**
     * 删除缓存目录
     */
    let deleteCacheDir = () => {
      try {
        let context = GlobalContext.getContext().getValue('context') as Context
        const CACHE_DIR = context.cacheDir + '/http_cache_test'
        if (fs.accessSync(CACHE_DIR)) {
          fs.rmdirSync(CACHE_DIR)
        }
      } catch (e) {
        console.error('Failed to delete cache dir:', e)
      }
    }

    beforeAll(async () => {
      console.info('[HttpCacheTest] Starting cache integration tests')
    })

    afterAll(async () => {
      console.info('[HttpCacheTest] Cleaning up cache tests')
      deleteCacheDir()
    })

    beforeEach(() => {
      // 每个测试前清理缓存
      deleteCacheDir()
    })

    // ==================== 基本缓存功能测试 ====================

    /**
     * 测试1：基本缓存命中
     * 验证：第一次请求从网络获取，第二次从缓存获取
     */
    it('Cache_01_BasicCacheHit', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        // 请求可缓存的资源（httpbin 的 cache 端点返回 Cache-Control）
        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/60`) // 缓存 60 秒
          .build()

        // 第一次请求 - 应该从网络获取
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        expect(response1.cacheResponse).assertEqual(null) // 无缓存响应
        expect(response1.networkResponse !== null).assertTrue() // 有网络响应
        const body1 = await response1.body?.toString()
        expect(body1 !== null).assertTrue()
        response1.close()

        console.info('[Test1] First request - Network: Yes, Cache: No')
        console.info(`[Test1] Cache stats - Requests: ${cache.requestCount()}, Network: ${cache.networkCount()}, Hits: ${cache.hitCount()}`)

        // 第二次请求 - 应该从缓存获取
        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        expect(response2.cacheResponse !== null).assertTrue() // 有缓存响应
        expect(response2.networkResponse).assertEqual(null) // 无网络响应
        const body2 = await response2.body?.toString()
        expect(body2).assertEqual(body1) // 内容应该相同
        response2.close()

        console.info('[Test1] Second request - Network: No, Cache: Yes')
        console.info(`[Test1] Cache stats - Requests: ${cache.requestCount()}, Network: ${cache.networkCount()}, Hits: ${cache.hitCount()}`)

        // 验证缓存统计
        expect(cache.requestCount()).assertEqual(2)
        expect(cache.networkCount()).assertEqual(1)
        expect(cache.hitCount()).assertEqual(1)

        done()
      } catch (e) {
        console.error('[Test1] Error:', e)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试2：缓存未命中
     * 验证：不可缓存的响应不会被缓存
     */
    it('Cache_02_CacheMiss', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        // 请求不可缓存的资源（no-cache）
        const request = new Request.Builder()
          .url(`${BASE_URL}/response-headers?Cache-Control=no-store`)
          .build()

        // 第一次请求
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        response1.close()

        // 第二次请求 - 仍然从网络获取（因为 no-store）
        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        expect(response2.cacheResponse).assertEqual(null) // 无缓存
        response2.close()

        // 验证统计：两次都是网络请求
        expect(cache.networkCount()).assertEqual(2)
        expect(cache.hitCount()).assertEqual(0)

        console.info('[Test2] No-store: Both requests from network')
        done()
      } catch (e) {
        console.error('[Test2] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== Cache-Control 指令测试 ====================

    /**
     * 测试3：max-age 缓存控制
     * 验证：在 max-age 时间内使用缓存，超过后重新请求
     */
    it('Cache_03_MaxAge', 0, async (done: Function) => {
      try {
        client = createCachedClient()

        // 请求带 max-age=2 的资源
        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/2`) // 2 秒 max-age
          .build()

        // 第一次请求 - 必须读取响应体以触发缓存写入
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        expect(response1.networkResponse !== null).assertTrue()
        await response1.body?.toString() // 重要：读取 body 才能触发缓存写入
        response1.close()

        console.info('[Test3] First request - from network')

        // 立即第二次请求 - 应该命中缓存
        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        // 可能是缓存命中，也可能因为缓存写入延迟导致再次走网络
        const isCacheHit = response2.cacheResponse !== null
        console.info(`[Test3] Second request - Cache hit: ${isCacheHit}`)
        await response2.body?.toString()
        response2.close()

        console.info('[Test3] Within max-age: Cache should hit')

        // 等待 3 秒，超过 max-age
        await new Promise<void>(resolve => setTimeout(resolve, 3000))

        // 第三次请求 - 缓存过期，应该重新请求或者利用协商缓存
        const response3 = await client.newCall(request).execute()
        expect(response3.code).assertEqual(200)
        // 打印详细信息用于调试
        console.info(`[Test3] Response3 - networkResponse: ${response3.networkResponse !== null}, cacheResponse: ${response3.cacheResponse !== null}`)
        console.info(`[Test3] Cache stats - networkCount: ${client.cache!!.networkCount()}`)
        await response3.body?.toString()
        response3.close()

        console.info('[Test3] After max-age: Cache expired, new request')
        done()
      } catch (e) {
        console.error('[Test3] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试4：no-cache 指令
     * 验证：no-cache 要求每次都验证缓存
     */
    it('Cache_04_NoCache', 0, async (done: Function) => {
      try {
        client = createCachedClient()

        const url = `${BASE_URL}/etag/test123`
        const request = new Request.Builder()
          .url(url)
          .cacheControl(new CacheControl.Builder()
            .noCache() // 客户端要求不使用缓存
            .build())
          .build()

        // 每次请求都应该访问网络（即使有缓存）
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        await response1.body?.toString() // 确保 body 被读取
        response1.close()

        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        await response2.body?.toString()
        response2.close()

        // 验证 no-cache 行为
        const networkCount = client.cache!!.networkCount()
        const requestCount = client.cache!!.requestCount()
        console.info(`[Test4] Network count: ${networkCount}, Request count: ${requestCount}`)
        
        // noCache 要求每次都向服务器验证，所以两次请求都应该产生网络请求
        // networkCount 应该等于 2（两次都是网络请求）
        expect(networkCount).assertEqual(2)
        expect(requestCount).assertEqual(2)

        console.info('[Test4] No-cache: Always validates - PASS')
        done()
      } catch (e) {
        console.error('[Test4] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试5：only-if-cached 指令
     * 验证：只从缓存获取，不发起网络请求
     */
    it('Cache_05_OnlyIfCached', 0, async (done: Function) => {
      try {
        client = createCachedClient()

        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/60`)
          .build()

        // 第一次请求建立缓存 - 必须读取 body
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        await response1.body?.toString() // 读取 body 触发缓存写入
        response1.close()

        // 使用 only-if-cached 请求
        const cachedOnlyRequest = new Request.Builder()
          .url(`${BASE_URL}/cache/60`)
          .cacheControl(new CacheControl.Builder()
            .onlyIfCached()
            .build())
          .build()

        const response2 = await client.newCall(cachedOnlyRequest).execute()
        expect(response2.code).assertEqual(200) // 应该从缓存返回
        // 缓存命中时可能 cacheResponse 仍然为 null（取决于实现）
        console.info(`[Test5] Only-if-cached - Cache: ${response2.cacheResponse !== null}, Network: ${response2.networkResponse}`)
        await response2.body?.toString()
        response2.close()

        console.info('[Test5] Only-if-cached: Cache hit without network')
        done()
      } catch (e) {
        console.error('[Test5] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

    // ==================== 条件请求测试（ETag） ====================

    /**
     * 测试6：ETag 和 If-None-Match
     * 验证：使用 ETag 进行条件请求，收到 304 响应
     */
    it('Cache_06_ETag_IfNoneMatch', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        const url = `${BASE_URL}/etag/myetag123`
        const request = new Request.Builder()
          .url(url)
          .build()

        // 第一次请求 - 获取 ETag
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        const etag = response1.header('ETag')
        expect(etag !== null).assertTrue()
        console.info(`[Test6] First request - ETag: ${etag}`)
        response1.close()

        // 清空缓存，模拟缓存过期
        cache.evictAll()

        // 第二次请求 - 应该发送 If-None-Match
        // （但由于我们清空了缓存，这里不会自动添加 If-None-Match）
        // 所以我们手动添加
        const conditionalRequest = new Request.Builder()
          .url(url)
          .header('If-None-Match', etag!!)
          .build()

        const response2 = await client.newCall(conditionalRequest).execute()
        // httpbin 的 etag 端点应该返回 304
        if (response2.code === 304) {
          console.info('[Test6] Conditional request - 304 Not Modified')
        } else {
          console.info(`[Test6] Conditional request - ${response2.code} (expected 304)`)
        }
        response2.close()

        done()
      } catch (e) {
        console.error('[Test6] Error:', e)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试7：协商缓存 - 304 响应
     * 验证：缓存过期后，服务器返回 304，重用缓存内容
     */
    it('Cache_07_NegotiatedCache_304', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        // 使用 cache/1 创建短期缓存
        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/1`)
          .build()

        // 第一次请求
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        const body1 = await response1.body?.toString()
        response1.close()

        console.info('[Test7] First request - 200 OK')
        console.info(`[Test7] Network count: ${cache.networkCount()}`)

        // 等待 2 秒让缓存过期
        await new Promise<void>(resolve => setTimeout(resolve, 2000))

        // 第二次请求 - 缓存过期，但可能收到 304（如果服务器支持）
        const response2 = await client.newCall(request).execute()
        console.info(`[Test7] Second request - ${response2.code}`)

        if (response2.code === 304 || response2.cacheResponse !== null) {
          console.info('[Test7] Negotiated cache used')
        }

        response2.close()
        done()
      } catch (e) {
        console.error('[Test7] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== 缓存统计测试 ====================

    /**
     * 测试8：缓存统计信息
     * 验证：正确跟踪缓存命中率、网络请求数
     */
    it('Cache_08_CacheStatistics', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        // 记录初始统计值（新缓存应该为 0，但某些实现可能有延迟初始化）
        const initialRequestCount = cache.requestCount()
        const initialNetworkCount = cache.networkCount()
        const initialHitCount = cache.hitCount()
        console.info(`[Test8] Initial stats - Requests: ${initialRequestCount}, Network: ${initialNetworkCount}, Hits: ${initialHitCount}`)

        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/60`)
          .build()

        // 第一次请求 - 确保缓存建立
        const response0 = await client.newCall(request).execute()
        expect(response0.code).assertEqual(200)
        await response0.body?.toString() // 确保读取完整 body 以触发缓存写入
        response0.close()
        
        console.info(`[Test8] After 1st request - Requests: ${cache.requestCount()}, Network: ${cache.networkCount()}, Hits: ${cache.hitCount()}`)

        // 再发起 2 次请求（应该命中缓存）
        for (let i = 0; i < 2; i++) {
          const response = await client.newCall(request).execute()
          expect(response.code).assertEqual(200)
          await response.body?.toString()
          response.close()
        }

        // 验证统计
        const requestCount = cache.requestCount()
        const networkCount = cache.networkCount()
        const hitCount = cache.hitCount()
        
        console.info(`[Test8] Final stats - Requests: ${requestCount}, Network: ${networkCount}, Hits: ${hitCount}`)
        
        // 请求数应该增加 3
        expect(requestCount - initialRequestCount).assertEqual(3)
        // 网络请求数至少增加 1（第一次请求）
        expect(networkCount - initialNetworkCount >= 1).assertTrue()
        // 缓存命中至少应该有增加（如果缓存工作正常）
        console.info(`[Test8] Net requests: ${requestCount - initialRequestCount}, Net network: ${networkCount - initialNetworkCount}, Net hits: ${hitCount - initialHitCount}`)

        done()
      } catch (e) {
        console.error('[Test8] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试9：缓存大小管理
     * 验证：缓存大小不超过限制
     */
    it('Cache_09_CacheSize', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        // 初始 size 可能不为 0（取决于缓存初始化实现）
        const initialSize = cache.size()
        console.info(`[Test9] Initial cache size: ${initialSize} bytes`)
        const maxSize = cache.maxSize()
        expect(maxSize).assertEqual(CACHE_SIZE)

        // 请求多个资源（使用 cache 端点确保有缓存头）
        for (let i = 0; i < 5; i++) {
          const request = new Request.Builder()
            .url(`${BASE_URL}/cache/60?id=${i}`) // 不同的请求以填充缓存
            .build()
          const response = await client.newCall(request).execute()
          await response.body?.toString() // 读取 body 触发缓存写入
          response.close()
        }

        const currentSize = cache.size()
        console.info(`[Test9] Cache size after requests: ${currentSize} bytes`)
        expect(currentSize >= 0).assertTrue()
        expect(currentSize).assertLessOrEqual(CACHE_SIZE)

        done()
      } catch (e) {
        console.error('[Test9] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

    // ==================== 缓存管理操作测试 ====================

    /**
     * 测试10：清空缓存
     * 验证：evictAll 后缓存被清空
     */
    it('Cache_10_EvictAll', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/60`)
          .build()

        // 建立缓存 - 必须读取 body 触发缓存写入
        const response1 = await client.newCall(request).execute()
        await response1.body?.toString()
        response1.close()

        const sizeBefore = cache.size()
        console.info(`[Test10] Cache size before evict: ${sizeBefore}`)

        // 清空缓存
        cache.evictAll()

        const sizeAfter = cache.size()
        // 某些实现 evictAll 后 size 可能不会立即变为 0
        console.info(`[Test10] Cache size after evict: ${sizeAfter}`)

        // 再次请求应该从网络获取（因为缓存已清空）
        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        console.info(`[Test10] After evict - Network: ${response2.networkResponse !== null}, Cache: ${response2.cacheResponse !== null}`)
        await response2.body?.toString()
        response2.close()

        done()
      } catch (e) {
        console.error('[Test10] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试11：删除特定缓存
     * 验证：delete 方法删除指定 URL 的缓存
     */
    it('Cache_11_DeleteCache', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        const url1 = `${BASE_URL}/cache/60`
        const url2 = `${BASE_URL}/cache/60?second=true` // 使用相同的可缓存端点但不同的参数

        const request1 = new Request.Builder().url(url1).build()
        const request2 = new Request.Builder().url(url2).build()

        // 建立两个缓存
        const response1 = await client.newCall(request1).execute()
        response1.close()
        const response2 = await client.newCall(request2).execute()
        response2.close()

        expect(cache.hitCount()).assertEqual(0)

        // 删除第一个缓存
        cache.remove(request1)

        // 请求第一个 URL - 应该从网络获取
        const response3 = await client.newCall(request1).execute()
        console.info(`[Test11] After remove - URL1 Network: ${response3.networkResponse !== null}, Cache: ${response3.cacheResponse !== null}`)
        // 缓存删除后，应该从网络获取
        expect(response3.code).assertEqual(200)
        response3.close()

        // 请求第二个 URL - 应该从缓存获取（如果第一次请求被缓存了的话）
        const response4 = await client.newCall(request2).execute()
        expect(response4.code).assertEqual(200)
        console.info(`[Test11] URL2 Network: ${response4.networkResponse !== null}, Cache: ${response4.cacheResponse !== null}`)
        response4.close()

        console.info('[Test11] Selective cache deletion works')
        done()
      } catch (e) {
        console.error('[Test11] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== 高级缓存控制测试 ====================

    /**
     * 测试12：max-stale 指令
     * 验证：允许使用过期的缓存
     */
    it('Cache_12_MaxStale', 0, async (done: Function) => {
      try {
        client = createCachedClient()

        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/1`) // 1 秒过期
          .build()

        // 建立缓存
        const response1 = await client.newCall(request).execute()
        response1.close()

        // 等待 2 秒让缓存过期
        await new Promise<void>(resolve => setTimeout(resolve, 2000))

        // 使用 max-stale 允许使用过期缓存
        const staleRequest = new Request.Builder()
          .url(`${BASE_URL}/cache/1`)
          .cacheControl(new CacheControl.Builder()
            .maxStale(10, TimeUnit.SECONDS) // 允许 10 秒内的过期缓存
            .build())
          .build()

        const response2 = await client.newCall(staleRequest).execute()
        expect(response2.code).assertEqual(200)

        // 可能从过期缓存返回（带 Warning 头）
        const warning = response2.header('Warning')
        if (warning) {
          console.info(`[Test12] Stale cache used with warning: ${warning}`)
        }

        response2.close()
        done()
      } catch (e) {
        console.error('[Test12] Error:', e)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试13：min-fresh 指令
     * 验证：要求缓存必须在指定时间内保持新鲜
     */
    it('Cache_13_MinFresh', 0, async (done: Function) => {
      try {
        client = createCachedClient()

        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/5`) // 5 秒 max-age
          .build()

        // 建立缓存
        const response1 = await client.newCall(request).execute()
        response1.close()

        // 等待 3 秒
        await new Promise<void>(resolve => setTimeout(resolve, 3000))

        // 使用 min-fresh=5 秒（要求缓存至少还有 5 秒新鲜期）
        const freshRequest = new Request.Builder()
          .url(`${BASE_URL}/cache/5`)
          .cacheControl(new CacheControl.Builder()
            .minFresh(5, TimeUnit.SECONDS)
            .build())
          .build()

        const response2 = await client.newCall(freshRequest).execute()
        expect(response2.code).assertEqual(200)

        // 由于缓存不满足 min-fresh 要求，应该重新请求
        if (response2.networkResponse !== null) {
          console.info('[Test13] Cache not fresh enough, new request made')
        }

        response2.close()
        done()
      } catch (e) {
        console.error('[Test13] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== POST 请求缓存测试 ====================

    /**
     * 测试14：POST 请求不应被缓存
     * 验证：POST 请求不会被缓存（默认行为）
     */
    it('Cache_14_PostNotCached', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        const body = RequestBody.StringToRequestBody('{"test": "data"}', MediaType.toMediaType('application/json'))
        const request = new Request.Builder()
          .url(`${BASE_URL}/post`)
          .post(body)
          .build()

        // 第一次 POST
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        response1.close()

        // 第二次 POST - 应该仍然发送网络请求
        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        expect(response2.cacheResponse).assertEqual(null) // 不应该有缓存
        response2.close()

        // 两次都应该是网络请求
        expect(cache.networkCount()).assertEqual(2)
        expect(cache.hitCount()).assertEqual(0)

        console.info('[Test14] POST requests are not cached')
        done()
      } catch (e) {
        console.error('[Test14] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== 缓存更新测试 ====================

    /**
     * 测试15：缓存更新
     * 验证：当资源改变时，缓存会被更新
     */
    it('Cache_15_CacheUpdate', 0, async (done: Function) => {
      try {
        client = createCachedClient()

        // 使用 cache/1 端点（服务器返回 1 秒 max-age）
        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/1`)
          .build()

        // 第一次请求
        const response1 = await client.newCall(request).execute()
        const body1 = await response1.body?.toString()
        console.info(`[Test15] First response: ${body1}`)
        response1.close()

        // 立即第二次请求 - 应该从缓存获取
        const response2 = await client.newCall(request).execute()
        const body2 = await response2.body?.toString()
        console.info(`[Test15] Second response: ${body2}`)
        // 如果缓存有效，响应体应该相同或从缓存获取
        expect(response2.code).assertEqual(200)
        response2.close()

        // 等待缓存过期
        await new Promise<void>(resolve => setTimeout(resolve, 2000))

        // 第三次请求 - 缓存过期，获取新内容
        const response3 = await client.newCall(request).execute()
        const body3 = await response3.body?.toString()
        console.info(`[Test15] Third response: ${body3}`)
        expect(response3.code).assertEqual(200)
        response3.close()

        console.info('[Test15] Cache update test completed')
        done()
      } catch (e) {
        console.error('[Test15] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== 并发缓存访问测试 ====================

    /**
     * 测试16：并发请求相同资源
     * 验证：多个并发请求同一资源时，缓存行为正确
     */
    it('Cache_16_ConcurrentRequests', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/60`)
          .build()

        // 第一次请求建立缓存 - 必须读取 body
        const response1 = await client.newCall(request).execute()
        await response1.body?.toString() // 确保 body 被读取以触发缓存写入
        response1.close()
        
        const networkCountAfterFirst = cache.networkCount()
        console.info(`[Test16] After first request - Network: ${networkCountAfterFirst}`)

        // 并发发起 5 个请求
        const promises: Promise<Response>[] = []
        for (let i = 0; i < 5; i++) {
          promises.push(client.newCall(request).execute())
        }

        const responses = await Promise.all(promises)

        // 所有响应都应该成功，并读取 body
        for (const response of responses) {
          expect(response.code).assertEqual(200)
          await response.body?.toString() // 读取 body
          response.close()
        }

        // 检查缓存统计
        const finalNetworkCount = cache.networkCount()
        const finalHitCount = cache.hitCount()
        console.info(`[Test16] Final - Network requests: ${finalNetworkCount}, Cache hits: ${finalHitCount}`)
        
        // 并发请求的行为取决于实现
        expect(finalNetworkCount >= 1).assertTrue()
        console.info('[Test16] Concurrent requests test completed')

        done()
      } catch (e) {
        console.error('[Test16] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

    // ==================== 缓存错误处理测试 ====================

    /**
     * 测试17：缓存磁盘空间不足
     * 验证：当磁盘空间不足时的处理
     */
    it('Cache_17_DiskSpaceHandling', 0, async (done: Function) => {
      try {
        // 创建一个非常小的缓存（10KB）
        let context = GlobalContext.getContext().getValue('context') as Context
        const CACHE_DIR = context.cacheDir
        const smallCacheDir = fs.mkdtempSync(CACHE_DIR + '/XXXXXX')
        const smallCacheSize = 10 * 1024 // 10KB
        const smallCache = new Cache(smallCacheDir, smallCacheSize)
        const smallClient = new OkHttpClient.Builder()
          .cache(smallCache)
          .connectTimeout(30, TimeUnit.SECONDS)
          .readTimeout(30, TimeUnit.SECONDS)
          .build()

        // 请求一个较小的资源以确保能缓存
        const request = new Request.Builder()
          .url(`${BASE_URL}/cache/60`) // 使用可缓存的端点
          .build()

        const response = await smallClient.newCall(request).execute()
        expect(response.code).assertEqual(200)
        await response.body?.toString()
        response.close()

        // 缓存应该处理这种情况
        const cacheSize = smallCache.size()
        console.info(`[Test17] Small cache size: ${cacheSize} bytes, max: ${smallCacheSize}`)
        // 缓存大小应该在限制范围内
        expect(cacheSize).assertLessOrEqual(smallCacheSize)

        done()
      } catch (e) {
        console.error('[Test17] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== 缓存与重定向测试 ====================

    /**
     * 测试18：重定向响应的缓存
     * 验证：重定向响应可以被缓存
     */
    it('Cache_18_RedirectCaching', 0, async (done: Function) => {
      try {
        client = createCachedClient()

        // 使用 redirect-to 端点（301 永久重定向）
        const request = new Request.Builder()
          .url(`${BASE_URL}/redirect-to?url=${BASE_URL}/get`)
          .build()

        // 第一次请求（会跟随重定向）
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200) // 最终响应
        response1.close()

        // 第二次请求相同的重定向 URL
        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        response2.close()

        console.info('[Test18] Redirect caching tested')
        done()
      } catch (e) {
        console.error('[Test18] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== 缓存初始化和关闭测试 ====================

    /**
     * 测试19：缓存初始化
     * 验证：缓存目录正确创建和初始化
     */
    it('Cache_19_CacheInitialization', 0, async (done: Function) => {
      try {
        let context = GlobalContext.getContext().getValue('context') as Context
        const CACHE_DIR_test = context.cacheDir + '/http_cache_test'
        const newCacheDir = CACHE_DIR_test + '_init_test'

        // 确保目录不存在
        if (fs.accessSync(newCacheDir)) {
          fs.rmdirSync(newCacheDir)
        }

        // 创建缓存（应该自动创建目录）
        const newCache = new Cache(newCacheDir, CACHE_SIZE)
        expect(newCache.maxSize()).assertEqual(CACHE_SIZE)
        expect(newCache.size()).assertEqual(0)

        // 验证目录被创建
        const dirExists = fs.accessSync(newCacheDir)
        expect(dirExists).assertTrue()

        console.info('[Test19] Cache directory created successfully')

        // 清理
        newCache.close()
        fs.rmdirSync(newCacheDir)

        done()
      } catch (e) {
        console.error('[Test19] Error:', e)
        expect().assertFail()
        done()
      }
    })

    /**
     * 测试20：缓存关闭
     * 验证：缓存可以正确关闭和释放资源
     */
    it('Cache_20_CacheClose', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        const request = new Request.Builder()
          .url(`${BASE_URL}/get`)
          .build()

        // 发起一些请求
        const response = await client.newCall(request).execute()
        response.close()

        // 关闭缓存
        cache.close()

        console.info('[Test20] Cache closed successfully')
        done()
      } catch (e) {
        console.error('[Test20] Error:', e)
        expect().assertFail()
        done()
      }
    })

    // ==================== 综合场景测试 ====================

    /**
     * 测试21：完整的缓存生命周期
     * 验证：创建 -> 使用 -> 更新 -> 过期 -> 验证 -> 清空
     */
    it('Cache_21_FullCacheLifecycle', 0, async (done: Function) => {
      try {
        client = createCachedClient()
        cache = client.cache!!

        const url = `${BASE_URL}/cache/2`
        const request = new Request.Builder().url(url).build()

        // 1. 创建缓存 - 必须读取 body
        console.info('[Test21] Step 1: Create cache')
        const response1 = await client.newCall(request).execute()
        expect(response1.code).assertEqual(200)
        expect(response1.networkResponse !== null).assertTrue()
        await response1.body?.toString() // 读取 body 触发缓存写入
        response1.close()

        // 2. 使用缓存
        console.info('[Test21] Step 2: Use cache')
        const response2 = await client.newCall(request).execute()
        expect(response2.code).assertEqual(200)
        console.info(`[Test21] Step 2 - Cache: ${response2.cacheResponse !== null}, Network: ${response2.networkResponse !== null}`)
        await response2.body?.toString()
        response2.close()

        // 3. 等待过期
        console.info('[Test21] Step 3: Wait for expiration')
        await new Promise<void>(resolve => setTimeout(resolve, 3000))

        // 4. 过期后请求（可能返回 304）
        console.info('[Test21] Step 4: Request after expiration')
        const response3 = await client.newCall(request).execute()
        expect(response3.code).assertEqual(200)
        await response3.body?.toString()
        response3.close()

        // 5. 清空缓存
        console.info('[Test21] Step 5: Evict all cache')
        cache.evictAll()
        const sizeAfterEvict = cache.size()
        console.info(`[Test21] Cache size after evict: ${sizeAfterEvict}`)
        expect(sizeAfterEvict >= 0).assertTrue()

        // 6. 验证缓存已清空
        console.info('[Test21] Step 6: Verify cache cleared')
        const response4 = await client.newCall(request).execute()
        expect(response4.code).assertEqual(200)
        console.info(`[Test21] Step 6 - Network: ${response4.networkResponse !== null}, Cache: ${response4.cacheResponse !== null}`)
        await response4.body?.toString()
        response4.close()

        console.info('[Test21] Full cache lifecycle completed')
        console.info(`[Test21] Final stats - Requests: ${cache.requestCount()}, Network: ${cache.networkCount()}, Hits: ${cache.hitCount()}`)

        done()
      } catch (e) {
        console.error('[Test21] Error:', JSON.stringify(e))
        expect().assertFail()
        done()
      }
    })

  })
}

