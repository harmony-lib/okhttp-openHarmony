
import { describe, it, expect } from '@ohos/hypium';
import { StatusLine } from '@harmony-lib/okhttp/src/main/ets/http/StatusLine';
import { Protocol } from '@harmony-lib/okhttp';
import { Response } from '@harmony-lib/okhttp';

export default function StatusLineTest() {
  describe('StatusLineTest', () => {

    it('should_parse_standard_status_line', 0, () => {
      const statusLine = StatusLine.parse("HTTP/1.1 200 OK");
      expect(statusLine.code).assertEqual(200);
      expect(statusLine.message).assertEqual("OK");
      expect(statusLine.protocol).assertEqual(Protocol.HTTP_1_1);
    });

    it('should_parse_http_1_0_status_line', 0, () => {
      const statusLine = StatusLine.parse("HTTP/1.0 200 OK");
      expect(statusLine.code).assertEqual(200);
      expect(statusLine.message).assertEqual("OK");
      expect(statusLine.protocol).assertEqual(Protocol.HTTP_1_0);
    });

    it('should_parse_icy_status_line', 0, () => {
      const statusLine = StatusLine.parse("ICY 200 OK");
      expect(statusLine.code).assertEqual(200);
      expect(statusLine.message).assertEqual("OK");
      expect(statusLine.protocol).assertEqual(Protocol.HTTP_1_0);
    });

    it('should_parse_status_line_without_message', 0, () => {
      const statusLine = StatusLine.parse("HTTP/1.1 200 ");
      expect(statusLine.code).assertEqual(200);
      expect(statusLine.message).assertEqual("");
    });

    it('should_throw_on_missing_protocol', 0, () => {
      try {
        StatusLine.parse("200 OK");
        expect().assertFail();
      } catch (e) {
        expect(e.message).assertContain("Unexpected status line");
      }
    });

    it('should_throw_on_invalid_protocol', 0, () => {
      try {
        StatusLine.parse("HTTP/2.0 200 OK");
        expect().assertFail();
      } catch (e) {
        expect(e.message).assertContain("Unexpected status line");
      }
    });

    it('should_throw_on_missing_code', 0, () => {
      try {
        StatusLine.parse("HTTP/1.1 ");
        expect().assertFail();
      } catch (e) {
        expect(e.message).assertContain("Unexpected status line");
      }
    });

    it('should_throw_on_non_numeric_code', 0, () => {
      try {
        StatusLine.parse("HTTP/1.1 ABC OK");
        expect().assertFail();
      } catch (e) {
        expect(e.message).assertContain("Unexpected status line");
      }
    });

    it('should_convert_to_string', 0, () => {
      const statusLine = new StatusLine(Protocol.HTTP_1_1, 200, "OK");
      expect(statusLine.toString()).assertEqual("HTTP/1.1 200 OK");
    });

    it('should_convert_http_1_0_to_string', 0, () => {
      const statusLine = new StatusLine(Protocol.HTTP_1_0, 500, "Internal Server Error");
      expect(statusLine.toString()).assertEqual("HTTP/1.0 500 Internal Server Error");
    });

    it('should_create_from_response', 0, () => {
        // Need to mock Response since it might be complex to instantiate
        // Assuming Response can be instantiated or mocked
        // Since Response is exported from @harmony-lib/okhttp, we might use it.
        // But constructing it might require a Builder.
        // Let's skip full Response construction if possible, or use a mock object.
        
        // TypeScript allows partial mocking with casting
        const mockResponse = {
            protocol: Protocol.HTTP_1_1,
            code: 404,
            message: "Not Found"
        } as Response;

        const statusLine = StatusLine.get(mockResponse);
        expect(statusLine.code).assertEqual(404);
        expect(statusLine.message).assertEqual("Not Found");
        expect(statusLine.protocol).assertEqual(Protocol.HTTP_1_1);
    });
  });
}

