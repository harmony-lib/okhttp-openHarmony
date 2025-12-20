
import { CacheStrategy, Request, Response, Protocol} from '@harmony-lib/okhttp';
import { Factory } from '@harmony-lib/okhttp/src/main/ets/cache/CacheStrategy';

import { describe, it, expect } from '@ohos/hypium';
import { http } from '@kit.NetworkKit';

export default function CacheStrategyTest() {
  describe('CacheStrategyTest', () => {
    
    it('CacheStrategy_constructor', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .build();
      
      const strategy = new CacheStrategy(request, response);
      expect(strategy._networkRequest).assertEqual(request);
      expect(strategy._cacheResponse).assertEqual(response);
      done();
    });

    it('CacheStrategy_isCacheable_OK_response', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .build();
      
      const cacheable = CacheStrategy.isCacheable(response, request);
      expect(cacheable).assertEqual(true);
      done();
    });

    it('CacheStrategy_isCacheable_with_noStore_in_response', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'no-store')
        .build();
      
      const cacheable = CacheStrategy.isCacheable(response, request);
      expect(cacheable).assertEqual(false);
      done();
    });

    it('CacheStrategy_isCacheable_with_noStore_in_request', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .header('Cache-Control', 'no-store')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .build();
      
      const cacheable = CacheStrategy.isCacheable(response, request);
      expect(cacheable).assertEqual(false);
      done();
    });

    it('CacheStrategy_isCacheable_NOT_FOUND', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.NOT_FOUND)
        .message('Not Found')
        .build();
      
      const cacheable = CacheStrategy.isCacheable(response, request);
      expect(cacheable).assertEqual(true);
      done();
    });

    it('CacheStrategy_isCacheable_MOVED_TEMP_without_Expires', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.MOVED_TEMP)
        .message('Moved Temporarily')
        .build();
      
      const cacheable = CacheStrategy.isCacheable(response, request);
      expect(cacheable).assertEqual(false);
      done();
    });

    it('CacheStrategy_isCacheable_MOVED_TEMP_with_Expires', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.MOVED_TEMP)
        .message('Moved Temporarily')
        .header('Expires', 'Wed, 21 Oct 2025 07:28:00 GMT')
        .build();
      
      const cacheable = CacheStrategy.isCacheable(response, request);
      expect(cacheable).assertEqual(true);
      done();
    });

    it('CacheStrategy_isCacheable_with_max_age', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.MOVED_TEMP)
        .message('Moved Temporarily')
        .header('Cache-Control', 'max-age=3600')
        .build();
      
      const cacheable = CacheStrategy.isCacheable(response, request);
      expect(cacheable).assertEqual(true);
      done();
    });

    it('Factory_compute_no_cache', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('http://example.com')
        .build();

      const factory = new Factory(nowMillis, request, null);
      const strategy = factory.compute();
      
      expect(strategy._networkRequest).assertEqual(request);
      expect(strategy._cacheResponse).assertEqual(null);
      done();
    });

    it('Factory_compute_with_noCache_in_request', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('http://example.com')
        .header('Cache-Control', 'no-cache')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=3600')
        .sentRequestAtMillis(nowMillis - 1000)
        .receivedResponseAtMillis(nowMillis - 900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      expect(strategy._networkRequest).assertEqual(request);
      expect(strategy._cacheResponse).assertEqual(null);
      done();
    });

    it('Factory_compute_fresh_cache', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=3600')
        .header('Date', new Date(nowMillis - 1000).toUTCString())
        .sentRequestAtMillis(nowMillis - 1000)
        .receivedResponseAtMillis(nowMillis - 900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      expect(strategy._networkRequest).assertEqual(null);
      expect(strategy._cacheResponse !== null).assertTrue();
      done();
    });

    it('Factory_compute_stale_cache', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=1')
        .header('Date', new Date(nowMillis - 5000).toUTCString())
        .sentRequestAtMillis(nowMillis - 5000)
        .receivedResponseAtMillis(nowMillis - 4900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      expect(strategy._networkRequest !== null).assertTrue();
      expect(strategy._cacheResponse !== null).assertTrue();
      done();
    });

    it('Factory_compute_with_ETag', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=1')
        .header('ETag', '"123456"')
        .header('Date', new Date(nowMillis - 5000).toUTCString())
        .sentRequestAtMillis(nowMillis - 5000)
        .receivedResponseAtMillis(nowMillis - 4900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      expect(strategy._networkRequest !== null).assertTrue();
      expect(strategy._networkRequest?.header('If-None-Match')).assertEqual('"123456"');
      done();
    });

    it('Factory_compute_with_Last_Modified', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const lastModified = new Date(nowMillis - 10000).toUTCString();
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=1')
        .header('Last-Modified', lastModified)
        .header('Date', new Date(nowMillis - 5000).toUTCString())
        .sentRequestAtMillis(nowMillis - 5000)
        .receivedResponseAtMillis(nowMillis - 4900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      expect(strategy._networkRequest !== null).assertTrue();
      expect(strategy._networkRequest?.header('If-Modified-Since')).assertEqual(lastModified);
      done();
    });

    it('Factory_compute_onlyIfCached_forbidden', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('http://example.com')
        .header('Cache-Control', 'only-if-cached')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=1')
        .header('Date', new Date(nowMillis - 5000).toUTCString())
        .sentRequestAtMillis(nowMillis - 5000)
        .receivedResponseAtMillis(nowMillis - 4900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      // Should return null for both when onlyIfCached but cache is stale
      expect(strategy._networkRequest).assertEqual(null);
      expect(strategy._cacheResponse).assertEqual(null);
      done();
    });

    it('Factory_compute_with_max_stale', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('http://example.com')
        .header('Cache-Control', 'max-stale=10')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=1')
        .header('Date', new Date(nowMillis - 5000).toUTCString())
        .sentRequestAtMillis(nowMillis - 5000)
        .receivedResponseAtMillis(nowMillis - 4900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      // Should use cache because max-stale allows it
      expect(strategy._networkRequest).assertEqual(null);
      expect(strategy._cacheResponse !== null).assertTrue();
      done();
    });

    it('Factory_compute_https_without_handshake', 0, async (done: Function) => {
      const nowMillis = Date.now();
      const request = new Request.Builder()
        .url('https://example.com')
        .build();
      const cacheResponse = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .header('Cache-Control', 'max-age=3600')
        .sentRequestAtMillis(nowMillis - 1000)
        .receivedResponseAtMillis(nowMillis - 900)
        .build();
      
      const factory = new Factory(nowMillis, request, cacheResponse);
      const strategy = factory.compute();
      
      // HTTPS without handshake should not use cache
      expect(strategy._networkRequest).assertEqual(request);
      expect(strategy._cacheResponse).assertEqual(null);
      done();
    });

  });
}

