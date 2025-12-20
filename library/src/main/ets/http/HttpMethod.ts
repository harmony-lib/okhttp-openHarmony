
export class HttpMethod {
    static invalidatesCache(method: string): boolean {
        return method == "POST"
        || method == "PATCH"
        || method == "PUT"
        || method == "DELETE"
        || method == "MOVE"; // WebDAV
    }

    static requiresRequestBody(method: string): boolean {
        return method == "POST"
        || method == "PUT"
        || method == "PATCH"
        || method == "PROPPATCH" // WebDAV
        || method == "REPORT"; // CalDAV/CardDAV (defined in WebDAV Versioning)
    }

    static permitsRequestBody(method: string): boolean {
        return !(method == "GET" || method == "HEAD");
    }

    static redirectsWithBody(method: string): boolean {
        return method == "PROPFIND"; // (WebDAV) redirects should also maintain the request body
    }

    static redirectsToGet(method: string): boolean {
        // All requests but PROPFIND should redirect to a GET request.
        return method != "PROPFIND";
    }
}