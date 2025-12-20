
import { describe, it, expect } from '@ohos/hypium';
import { Request, RequestBody, MediaType, HttpUrl, Headers, CacheControl } from '@harmony-lib/okhttp';

export default function RequestTest() {
  describe('RequestTest', () => {

    // ==================== Request.Builder Basic Tests ====================

    it('should_build_a_simple_GET_request', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com/path')
        .build();

      expect(request.method).assertEqual('GET');
      expect(request.url.toString()).assertEqual('https://www.example.com/path');
      expect(request.body).assertEqual(null);
      expect(request.isHttps).assertTrue();
      done();
    });

    it('should_build_a_POST_request_with_body', 0, async (done: Function) => {
      const body = RequestBody.StringToRequestBody('test data', MediaType.toMediaTypeOrNull('text/plain'));
      const request = new Request.Builder()
        .url('https://api.example.com/submit')
        .post(body)
        .build();

      expect(request.method).assertEqual('POST');
      expect(request.body !== null).assertTrue();
      done();
    });

    it('should_build_a_PUT_request_with_body', 0, async (done: Function) => {
      const body = RequestBody.StringToRequestBody('{"key":"value"}', MediaType.toMediaTypeOrNull('application/json'));
      const request = new Request.Builder()
        .url('https://api.example.com/update')
        .put(body)
        .build();

      expect(request.method).assertEqual('PUT');
      expect(request.body !== null).assertTrue();
      done();
    });

    it('should_build_a_DELETE_request_without_body', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://api.example.com/delete/123')
        .delete()
        .build();

      expect(request.method).assertEqual('DELETE');
      expect(request.body).assertEqual(null);
      done();
    });

    it('should_build_a_DELETE_request_with_body', 0, async (done: Function) => {
      const body = RequestBody.StringToRequestBody('{"id":123}', MediaType.toMediaTypeOrNull('application/json'));
      const request = new Request.Builder()
        .url('https://api.example.com/delete')
        .delete(body)
        .build();

      expect(request.method).assertEqual('DELETE');
      expect(request.body !== null).assertTrue();
      done();
    });

    it('should_build_a_PATCH_request_with_body', 0, async (done: Function) => {
      const body = RequestBody.StringToRequestBody('{"field":"newValue"}', MediaType.toMediaTypeOrNull('application/json'));
      const request = new Request.Builder()
        .url('https://api.example.com/patch')
        .patch(body)
        .build();

      expect(request.method).assertEqual('PATCH');
      expect(request.body !== null).assertTrue();
      done();
    });

    it('should_build_a_HEAD_request', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .head()
        .build();

      expect(request.method).assertEqual('HEAD');
      expect(request.body).assertEqual(null);
      done();
    });

    // ==================== URL Tests ====================

    it('should_accept_HttpUrl_object', 0, async (done: Function) => {
      const httpUrl = HttpUrl.StringToHttpUrl('https://www.example.com/test');
      const request = new Request.Builder()
        .url(httpUrl)
        .build();

      expect(request.url).assertEqual(httpUrl);
      done();
    });

    it('should_convert_ws_to_http', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('ws://echo.websocket.org')
        .build();

      expect(request.url.scheme).assertEqual('http');
      done();
    });

    it('should_convert_wss_to_https', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('wss://echo.websocket.org')
        .build();

      expect(request.url.scheme).assertEqual('https');
      done();
    });

    it('should_throw_error_when_URL_is_null', 0, async (done: Function) => {
      try {
        const request = new Request.Builder().build();
        expect().assertFail();
      } catch (error) {
        expect(error.message).assertEqual('url == null');
      }
      done();
    });

    // ==================== Headers Tests ====================

    it('should_set_a_header', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .header('Content-Type', 'application/json')
        .build();

      expect(request.header('Content-Type')).assertEqual('application/json');
      done();
    });

    it('should_replace_existing_header_with_set', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .header('Authorization', 'Bearer token1')
        .header('Authorization', 'Bearer token2')
        .build();

      expect(request.header('Authorization')).assertEqual('Bearer token2');
      done();
    });

    it('should_add_multiple_values_for_same_header', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .addHeader('Accept', 'text/html')
        .addHeader('Accept', 'application/json')
        .build();

      const accepts = request.getHeaders('Accept');
      expect(accepts.length).assertEqual(2);
      done();
    });

    it('should_remove_all_headers_with_given_name', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .addHeader('Cookie', 'session=abc')
        .addHeader('Cookie', 'user=xyz')
        .removeHeader('Cookie')
        .build();

      expect(request.header('Cookie')).assertEqual(null);
      done();
    });

    it('should_set_headers_from_Headers_object', 0, async (done: Function) => {
      const headers = new Headers.Builder()
        .add('Content-Type', 'application/json')
        .add('Accept', 'application/json')
        .build();

      const request = new Request.Builder()
        .url('https://www.example.com')
        .headers(headers)
        .build();

      expect(request.header('Content-Type')).assertEqual('application/json');
      expect(request.header('Accept')).assertEqual('application/json');
      done();
    });

    it('should_get_headers_by_name', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .addHeader('X-Custom', 'value1')
        .addHeader('X-Custom', 'value2')
        .build();

      const values = request.headersByName('X-Custom');
      expect(values.length).assertEqual(2);
      done();
    });

    // ==================== Cache Control Tests ====================

    it('should_set_cache_control_header', 0, async (done: Function) => {
      const cacheControl = new CacheControl.Builder()
        .noCache()
        .build();

      const request = new Request.Builder()
        .url('https://www.example.com')
        .cacheControl(cacheControl)
        .build();

      expect(request.header('Cache-Control') !== null).assertTrue();
      done();
    });

    it('should_parse_cache_control_from_headers', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .header('Cache-Control', 'no-cache')
        .build();

      const cacheControl = request.cacheControl;
      expect(cacheControl.noCache).assertTrue();
      done();
    });

    it('should_remove_cache_control_when_empty', 0, async (done: Function) => {
      const emptyCacheControl = new CacheControl.Builder().build();

      const request = new Request.Builder()
        .url('https://www.example.com')
        .cacheControl(emptyCacheControl)
        .build();

      expect(request.header('Cache-Control')).assertEqual(null);
      done();
    });

    // ==================== Tag Tests ====================

    it('should_attach_tag_with_Object_key', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .tag('myTag')
        .build();

      expect(request.tag()).assertEqual('myTag');
      done();
    });

    it('should_attach_tag_with_custom_type', 0, async (done: Function) => {
      class CustomTag {
        value: string;
        constructor(...args: Object[]) {
          this.value = args[0] as string;
        }
      }

      const customTag = new CustomTag('test');
      const request = new Request.Builder()
        .url('https://www.example.com')
        .tag(CustomTag, customTag)
        .build();

      const retrievedTag = request.tag(CustomTag);
      expect(retrievedTag !== null).assertTrue();
      expect((retrievedTag as CustomTag).value).assertEqual('test');
      done();
    });

    it('should_remove_tag_with_null', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .tag('myTag')
        .tag(null)
        .build();

      expect(request.tag()).assertEqual(null);
      done();
    });

    it('should_support_multiple_tags_with_different_types', 0, async (done: Function) => {
      class TagType1 {
        data: string;
        constructor(...args: Object[]) {
          this.data = args[0] as string;
        }
      }

      class TagType2 {
        id: number;
        constructor(...args: Object[]) {
          this.id = args[0] as number;
        }
      }

      const tag1 = new TagType1('test');
      const tag2 = new TagType2(123);

      const request = new Request.Builder()
        .url('https://www.example.com')
        .tag(TagType1, tag1)
        .tag(TagType2, tag2)
        .build();

      expect((request.tag(TagType1) as TagType1).data).assertEqual('test');
      expect((request.tag(TagType2) as TagType2).id).assertEqual(123);
      done();
    });

    // ==================== Method Tests ====================

    it('should_throw_error_for_empty_method', 0, async (done: Function) => {
      try {
        const request = new Request.Builder()
          .url('https://www.example.com')
          .method('', null)
          .build();
        expect().assertFail();
      } catch (error) {
        expect(error.message).assertEqual('method cannot be null or empty');
      }
      done();
    });

    it('should_throw_error_when_POST_requires_body', 0, async (done: Function) => {
      try {
        const request = new Request.Builder()
          .url('https://www.example.com')
          .method('POST', null)
          .build();
        expect().assertFail();
      } catch (error) {
        expect(error.message).assertContain('must have a request body');
      }
      done();
    });

    it('should_throw_error_when_GET_with_body', 0, async (done: Function) => {
      try {
        const body = RequestBody.StringToRequestBody('data', null);
        const request = new Request.Builder()
          .url('https://www.example.com')
          .method('GET', body)
          .build();
        expect().assertFail();
      } catch (error) {
        expect(error.message).assertContain('must not have a request body');
      }
      done();
    });

    it('should_allow_custom_method', 0, async (done: Function) => {
      const body = RequestBody.StringToRequestBody('data', null);
      const request = new Request.Builder()
        .url('https://www.example.com')
        .method('CUSTOM', body)
        .build();

      expect(request.method).assertEqual('CUSTOM');
      done();
    });

    // ==================== Builder from existing Request Tests ====================

    it('should_create_builder_from_existing_request', 0, async (done: Function) => {
      const original = new Request.Builder()
        .url('https://www.example.com/path')
        .header('Authorization', 'Bearer token')
        .tag('myTag')
        .build();

      const modified = original.newBuilder()
        .url('https://www.example.com/newpath')
        .build();

      expect(modified.url.toString()).assertContain('newpath');
      expect(modified.header('Authorization')).assertEqual('Bearer token');
      expect(modified.tag()).assertEqual('myTag');
      done();
    });

    it('should_preserve_method_and_body_in_newBuilder', 0, async (done: Function) => {
      const body = RequestBody.StringToRequestBody('test', null);
      const original = new Request.Builder()
        .url('https://www.example.com')
        .post(body)
        .build();

      const modified = original.newBuilder()
        .header('X-Custom', 'value')
        .build();

      expect(modified.method).assertEqual('POST');
      expect(modified.body).assertEqual(body);
      done();
    });

    // ==================== toString Tests ====================

    it('should_generate_toString_with_method_and_url', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .build();

      const str = request.toString();
      expect(str).assertContain('method=GET');
      expect(str).assertContain('url=https://www.example.com');
      done();
    });

    it('should_include_headers_in_toString', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .header('Content-Type', 'application/json')
        .build();

      const str = request.toString();
      expect(str).assertContain('headers=');
      expect(str).assertContain('Content-Type');
      done();
    });

    it('should_include_tags_in_toString', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .tag('testTag')
        .build();

      const str = request.toString();
      expect(str).assertContain('tags=');
      done();
    });

    // ==================== isHttps Tests ====================

    it('should_return_true_for_https_URLs', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://secure.example.com')
        .build();

      expect(request.isHttps).assertTrue();
      done();
    });

    it('should_return_false_for_http_URLs', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('http://www.example.com')
        .build();

      expect(request.isHttps).assertFalse();
      done();
    });

    // ==================== Headers accessor Tests ====================

    it('should_get_all_headers', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .header('Content-Type', 'application/json')
        .header('Accept', 'application/json')
        .build();

      const headers = request.headers;
      expect(headers.size).assertEqual(2);
      done();
    });

    it('should_return_empty_array_for_non_existent_header', 0, async (done: Function) => {
      const request = new Request.Builder()
        .url('https://www.example.com')
        .build();

      const values = request.getHeaders('Non-Existent');
      expect(values.length).assertEqual(0);
      done();
    });

  });
}