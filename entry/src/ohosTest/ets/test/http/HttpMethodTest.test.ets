
import { describe, it, expect } from '@ohos/hypium';
import { HttpMethod } from '@harmony-lib/okhttp/src/main/ets/http/HttpMethod';

export default function HttpMethodTest() {
  describe('HttpMethodTest', () => {

    it('should_identify_invalidates_cache_methods', 0, () => {
      expect(HttpMethod.invalidatesCache("POST")).assertTrue();
      expect(HttpMethod.invalidatesCache("PATCH")).assertTrue();
      expect(HttpMethod.invalidatesCache("PUT")).assertTrue();
      expect(HttpMethod.invalidatesCache("DELETE")).assertTrue();
      expect(HttpMethod.invalidatesCache("MOVE")).assertTrue();
      
      expect(HttpMethod.invalidatesCache("GET")).assertFalse();
      expect(HttpMethod.invalidatesCache("HEAD")).assertFalse();
    });

    it('should_identify_requires_request_body_methods', 0, () => {
      expect(HttpMethod.requiresRequestBody("POST")).assertTrue();
      expect(HttpMethod.requiresRequestBody("PUT")).assertTrue();
      expect(HttpMethod.requiresRequestBody("PATCH")).assertTrue();
      expect(HttpMethod.requiresRequestBody("PROPPATCH")).assertTrue();
      expect(HttpMethod.requiresRequestBody("REPORT")).assertTrue();

      expect(HttpMethod.requiresRequestBody("GET")).assertFalse();
      expect(HttpMethod.requiresRequestBody("DELETE")).assertFalse();
    });

    it('should_identify_permits_request_body_methods', 0, () => {
      expect(HttpMethod.permitsRequestBody("GET")).assertFalse();
      expect(HttpMethod.permitsRequestBody("HEAD")).assertFalse();
      
      expect(HttpMethod.permitsRequestBody("POST")).assertTrue();
      expect(HttpMethod.permitsRequestBody("DELETE")).assertTrue(); // DELETE permits body but usually doesn't have one
    });

    it('should_identify_redirects_with_body_methods', 0, () => {
      expect(HttpMethod.redirectsWithBody("PROPFIND")).assertTrue();
      expect(HttpMethod.redirectsWithBody("POST")).assertFalse();
    });

    it('should_identify_redirects_to_get_methods', 0, () => {
      expect(HttpMethod.redirectsToGet("POST")).assertTrue();
      expect(HttpMethod.redirectsToGet("GET")).assertTrue();
      
      expect(HttpMethod.redirectsToGet("PROPFIND")).assertFalse();
    });
  });
}

