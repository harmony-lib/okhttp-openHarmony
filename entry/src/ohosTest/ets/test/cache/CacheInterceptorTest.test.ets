
import { CacheInterceptor} from '@harmony-lib/okhttp/src/main/ets/cache/CacheInterceptor';
import { describe, it, expect } from '@ohos/hypium';
import { Request, Response, Headers, Protocol } from '@harmony-lib/okhttp';

import { http } from '@kit.NetworkKit';

export default function CacheInterceptorTest() {
  describe('CacheInterceptorTest', () => {
    
    it('CacheInterceptor_constructor_without_cache', 0, async (done: Function) => {
      const interceptor = new CacheInterceptor();
      expect(interceptor.cache).assertEqual(undefined);
      done();
    });

    it('CacheInterceptor_stripBody_null_response', 0, async (done: Function) => {
      const result = CacheInterceptor.stripBody(null);
      expect(result).assertEqual(null);
      done();
    });

    it('CacheInterceptor_stripBody_with_body', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://example.com')
        .build();
      const response = new Response.Builder()
        .request(request)
        .protocol(Protocol.HTTP_1_1)
        .code(http.ResponseCode.OK)
        .message('OK')
        .build();
      
      const stripped = CacheInterceptor.stripBody(response);
      expect(stripped !== null).assertTrue();
      expect(stripped?.body).assertEqual(null);
      done();
    });

    it('CacheInterceptor_combine_headers', 0, async (done: Function) => {
      const cachedHeaders = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .add('Cache-Control', 'max-age=3600')
        .add('Warning', '110 - "Response is stale"')
        .build();
      
      const networkHeaders = new Headers.Builder()
        .add('Content-Length', '1234')
        .add('Date', 'Wed, 21 Oct 2025 07:28:00 GMT')
        .build();
      
      const combined = CacheInterceptor.combine(cachedHeaders, networkHeaders);
      
      expect(combined.get('Content-Type')).assertEqual('application/json');
      expect(combined.get('Cache-Control')).assertEqual('max-age=3600');
      expect(combined.get('Date')).assertEqual('Wed, 21 Oct 2025 07:28:00 GMT');
      // Warning with 1xx should be dropped
      expect(combined.get('Warning')).assertEqual(null);
      done();
    });

    it('CacheInterceptor_combine_headers_network_overrides', 0, async (done: Function) => {
      const cachedHeaders = new Headers.Builder()
        .add('Date', 'Tue, 20 Oct 2025 07:28:00 GMT')
        .add('Expires', 'Thu, 22 Oct 2025 07:28:00 GMT')
        .build();
      
      const networkHeaders = new Headers.Builder()
        .add('Date', 'Wed, 21 Oct 2025 07:28:00 GMT')
        .add('Expires', 'Fri, 23 Oct 2025 07:28:00 GMT')
        .build();
      
      const combined = CacheInterceptor.combine(cachedHeaders, networkHeaders);
      
      // Network headers should override for end-to-end headers
      expect(combined.get('Date')).assertEqual('Wed, 21 Oct 2025 07:28:00 GMT');
      expect(combined.get('Expires')).assertEqual('Fri, 23 Oct 2025 07:28:00 GMT');
      done();
    });

    it('CacheInterceptor_isEndToEnd_true', 0, async (done: Function) => {
      expect(CacheInterceptor.isEndToEnd('Content-Type')).assertEqual(true);
      expect(CacheInterceptor.isEndToEnd('Cache-Control')).assertEqual(true);
      expect(CacheInterceptor.isEndToEnd('Date')).assertEqual(true);
      expect(CacheInterceptor.isEndToEnd('Expires')).assertEqual(true);
      expect(CacheInterceptor.isEndToEnd('ETag')).assertEqual(true);
      done();
    });

    it('CacheInterceptor_isEndToEnd_false', 0, async (done: Function) => {
      expect(CacheInterceptor.isEndToEnd('Connection')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('Keep-Alive')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('Proxy-Authenticate')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('Proxy-Authorization')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('TE')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('Trailers')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('Transfer-Encoding')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('Upgrade')).assertEqual(false);
      done();
    });

    it('CacheInterceptor_isEndToEnd_case_insensitive', 0, async (done: Function) => {
      expect(CacheInterceptor.isEndToEnd('connection')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('CONNECTION')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('CoNnEcTiOn')).assertEqual(false);
      expect(CacheInterceptor.isEndToEnd('content-type')).assertEqual(true);
      expect(CacheInterceptor.isEndToEnd('CONTENT-TYPE')).assertEqual(true);
      done();
    });

    it('CacheInterceptor_isContentSpecificHeader_true', 0, async (done: Function) => {
      expect(CacheInterceptor.isContentSpecificHeader('Content-Length')).assertEqual(true);
      expect(CacheInterceptor.isContentSpecificHeader('Content-Encoding')).assertEqual(true);
      expect(CacheInterceptor.isContentSpecificHeader('Content-Type')).assertEqual(true);
      done();
    });

    it('CacheInterceptor_isContentSpecificHeader_false', 0, async (done: Function) => {
      expect(CacheInterceptor.isContentSpecificHeader('Content-Language')).assertEqual(false);
      expect(CacheInterceptor.isContentSpecificHeader('Date')).assertEqual(false);
      expect(CacheInterceptor.isContentSpecificHeader('Cache-Control')).assertEqual(false);
      done();
    });

    it('CacheInterceptor_isContentSpecificHeader_case_insensitive', 0, async (done: Function) => {
      expect(CacheInterceptor.isContentSpecificHeader('content-length')).assertEqual(true);
      expect(CacheInterceptor.isContentSpecificHeader('CONTENT-LENGTH')).assertEqual(true);
      expect(CacheInterceptor.isContentSpecificHeader('CoNtEnT-lEnGtH')).assertEqual(true);
      expect(CacheInterceptor.isContentSpecificHeader('content-encoding')).assertEqual(true);
      expect(CacheInterceptor.isContentSpecificHeader('content-type')).assertEqual(true);
      done();
    });

    it('CacheInterceptor_combine_preserves_content_specific_headers', 0, async (done: Function) => {
      const cachedHeaders = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .add('Content-Length', '1000')
        .add('Content-Encoding', 'gzip')
        .add('Date', 'Tue, 20 Oct 2025 07:28:00 GMT')
        .build();
      
      const networkHeaders = new Headers.Builder()
        .add('Content-Type', 'text/html')
        .add('Content-Length', '2000')
        .add('Date', 'Wed, 21 Oct 2025 07:28:00 GMT')
        .build();
      
      const combined = CacheInterceptor.combine(cachedHeaders, networkHeaders);
      
      // Content-specific headers from cache should be preserved
      expect(combined.get('Content-Type')).assertEqual('application/json');
      expect(combined.get('Content-Length')).assertEqual('1000');
      expect(combined.get('Content-Encoding')).assertEqual('gzip');
      // Non-content-specific headers should come from network
      expect(combined.get('Date')).assertEqual('Wed, 21 Oct 2025 07:28:00 GMT');
      done();
    });

    it('CacheInterceptor_combine_drops_1xx_warnings', 0, async (done: Function) => {
      const cachedHeaders = new Headers.Builder()
        .add('Warning', '110 - "Response is stale"')
        .add('Warning', '111 - "Revalidation failed"')
        .add('Warning', '112 - "Disconnected operation"')
        .add('Warning', '113 - "Heuristic expiration"')
        .add('Warning', '199 - "Miscellaneous warning"')
        .add('Warning', '214 - "Transformation applied"')
        .add('Content-Type', 'application/json')
        .build();
      
      const networkHeaders = new Headers.Builder()
        .add('Date', 'Wed, 21 Oct 2025 07:28:00 GMT')
        .build();
      
      const combined = CacheInterceptor.combine(cachedHeaders, networkHeaders);
      
      // All 1xx warnings should be dropped
      const warningValues = combined.values('Warning');
      for (let warning of warningValues) {
        expect(warning.startsWith('1')).assertEqual(false);
      }
      // 2xx warnings should be preserved
      expect(warningValues.some((w: string) => w.startsWith('2'))).assertEqual(true);
      done();
    });

    it('CacheInterceptor_combine_empty_headers', 0, async (done: Function) => {
      const cachedHeaders = new Headers.Builder().build();
      const networkHeaders = new Headers.Builder().build();
      
      const combined = CacheInterceptor.combine(cachedHeaders, networkHeaders);
      
      expect(combined.size).assertEqual(0);
      done();
    });

    it('CacheInterceptor_combine_only_cached_headers', 0, async (done: Function) => {
      const cachedHeaders = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .add('Cache-Control', 'max-age=3600')
        .build();
      const networkHeaders = new Headers.Builder().build();
      
      const combined = CacheInterceptor.combine(cachedHeaders, networkHeaders);
      
      expect(combined.get('Content-Type')).assertEqual('application/json');
      expect(combined.get('Cache-Control')).assertEqual('max-age=3600');
      done();
    });

    it('CacheInterceptor_combine_only_network_headers', 0, async (done: Function) => {
      const cachedHeaders = new Headers.Builder().build();
      const networkHeaders = new Headers.Builder()
        .add('Date', 'Wed, 21 Oct 2025 07:28:00 GMT')
        .add('Server', 'nginx/1.18.0')
        .build();
      
      const combined = CacheInterceptor.combine(cachedHeaders, networkHeaders);
      
      expect(combined.get('Date')).assertEqual('Wed, 21 Oct 2025 07:28:00 GMT');
      expect(combined.get('Server')).assertEqual('nginx/1.18.0');
      done();
    });

  });
}

