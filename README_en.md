# OkHttp for OpenHarmony - English Documentation

**OkHttp for OpenHarmony** is a powerful and efficient HTTP client library, ported from the widely popular OkHttp framework, specifically designed for the OpenHarmony (HarmonyOS) ecosystem. This library provides complete HTTP/HTTPS network communication capabilities, supporting advanced features such as connection pooling, caching, interceptors, WebSocket, and more.

---

## 📦 Installation

Install via OpenHarmony Package Manager (ohpm):

```bash
ohpm install @harmony-lib/okhttp
```

---

## 🗂️ Project Structure Overview

```
httpclient-connectionPool/
├── entry/                     # Sample module (with Demo and tests)
│   └── src/main/ets/         # Sample pages and usage examples
├── library/                  # Core library code
│   ├── src/main/cpp/         # IDN parsing implementation (C++)
│   └── src/main/ets/         # ArkTS/TypeScript implementation
│       ├── OkHttpClient.ts   # Main client class
│       ├── Request.ts        # Request wrapper
│       ├── Response.ts       # Response wrapper
│       ├── ConnectionPool.ts # Connection pool
│       ├── Cache.ts          # Cache mechanism
│       ├── Interceptor.ts    # Interceptor interface
│       ├── WebSocket.ts      # WebSocket support
│       └── ...               # Other modules (HTTP/1.1, HTTP/2, TLS, error handling, etc.)
├── README.md
├── LICENSE
└── CHANGELOG.md
```

---

## 🚀 Quick Start

### Making a Simple GET Request

```ts
import { OkHttpClient, Request, Response } from '@harmony-lib/okhttp';

const client = new OkHttpClient.Builder().build();

const request = new Request.Builder()
  .url('https://api.example.com/data')
  .build();

try {
  const response: Response = await client.newCall(request).execute();
  if (response.isSuccessful) {
    const body = await response.body?.toString();
    console.log('Response:', body);
  } else {
    console.error('Request failed:', response.code, response.message);
  }
} catch (error) {
  console.error('Request error:', error.message);
}
```

---

## 📤 POST Request Examples

### Sending JSON Data

```ts
import { OkHttpClient, Request, RequestBody, MediaType } from '@harmony-lib/okhttp';

const client = new OkHttpClient.Builder().build();
const jsonData = JSON.stringify({ name: 'John Doe', email: 'john@example.com' });

const request = new Request.Builder()
  .url('https://api.example.com/users')
  .post(RequestBody.StringToRequestBody(jsonData, MediaType.toMediaType('application/json')))
  .build();

const response = await client.newCall(request).execute();
console.log('User created:', await response.body?.toString());
```

### Form Data Submission

```ts
import { OkHttpClient, Request, FormBody } from '@harmony-lib/okhttp';

const formBody = new FormBody.Builder()
  .add('username', 'johndoe')
  .add('password', 'secret123')
  .build();

const request = new Request.Builder()
  .url('https://api.example.com/login')
  .post(formBody)
  .build();

const response = await client.newCall(request).execute();
```

### File Upload (Multipart)

```ts
import { OkHttpClient, Request, MultipartBody, RequestBody, MediaType } from '@harmony-lib/okhttp';

const fileData = new Uint8Array([/* file byte data */]);

const multipartBody = new MultipartBody.Builder()
  .setType(MultipartBody.FORM)
  .addFormDataPart('title', 'My Photo')
  .addFormDataPart('file', 'photo.jpg', RequestBody.create(fileData, MediaType.toMediaType('image/jpeg')))
  .build();

const request = new Request.Builder()
  .url('https://api.example.com/upload')
  .post(multipartBody)
  .build();

const response = await client.newCall(request).execute();
```

---

## ⚙️ Advanced Configuration

### Adding Request Headers

```ts
const request = new Request.Builder()
  .url('https://api.example.com/data')
  .header('Authorization', 'Bearer your-token-here')
  .addHeader('Accept', 'application/json')
  .build();
```

### Setting Timeouts

```ts
import { OkHttpClient, TimeUnit } from '@harmony-lib/okhttp';

const client = new OkHttpClient.Builder()
  .connectTimeout(10, TimeUnit.SECONDS)    // Connection timeout
  .readTimeout(30, TimeUnit.SECONDS)      // Read timeout
  .writeTimeout(30, TimeUnit.SECONDS)     // Write timeout
  .callTimeout(60, TimeUnit.SECONDS)      // Total request timeout
  .build();
```

### Enabling Connection Pool

```ts
import { OkHttpClient, ConnectionPool, TimeUnit } from '@harmony-lib/okhttp';

const connectionPool = new ConnectionPool(
  5,  // Maximum idle connections
  5,  // Keep-alive duration
  TimeUnit.MINUTES
);

const client = new OkHttpClient.Builder()
  .connectionPool(connectionPool)
  .build();
```

### Enabling HTTP Cache (Disk Cache)

```ts
import { OkHttpClient, Cache } from '@harmony-lib/okhttp';

// Initialize 10MB cache
const cache = new Cache(context.cacheDir + '/http-cache', 10 * 1024 * 1024);

const client = new OkHttpClient.Builder()
  .cache(cache)
  .build();

const request = new Request.Builder()
  .url('https://api.example.com/data')
  .build();

const response = await client.newCall(request).execute();
```

---

## 🔍 Interceptors

### Application Interceptor

```ts
class LoggingInterceptor implements Interceptor {
  async intercept(chain: Chain): Promise<Response> {
    const request = chain.request();
    console.log(`--> ${request.method} ${request.url.toString()}`);
    const start = Date.now();
    const response = await chain.proceed(request);
    const duration = Date.now() - start;
    console.log(`<-- ${response.code} (${duration}ms)`);
    return response;
  }
}

const client = new OkHttpClient.Builder()
  .addInterceptor(new LoggingInterceptor())
  .build();
```

### Network Interceptor

```ts
class HeaderInterceptor implements Interceptor {
  async intercept(chain: Chain): Promise<Response> {
    const req = chain.request().newBuilder()
      .header('X-API-Key', 'your-api-key')
      .build();
    return await chain.proceed(req);
  }
}

const client = new OkHttpClient.Builder()
  .addNetworkInterceptor(new HeaderInterceptor())
  .build();
```

---

## 🌐 Proxy Support

### HTTP Proxy (No Authentication)

```ts
const client = new OkHttpClient.Builder()
  .proxy(Proxy.createHttpProxy('proxy.example.com', 8080))
  .build();
```

### SOCKS5 Proxy (With Authentication)

```ts
const client = new OkHttpClient.Builder()
  .proxy(Proxy.createSocksProxy('socks.example.com', 1081))
  .socks5Credentials('username', 'password')
  .build();
```

---

## 🍪 Cookie Management

```ts
class MyCookieJar implements CookieJar {
  private cookies: Map<string, Cookie[]> = new Map();

  saveFromResponse(url: HttpUrl, cookies: Cookie[]): void {
    this.cookies.set(url.host, cookies);
  }

  loadForRequest(url: HttpUrl): Cookie[] {
    return this.cookies.get(url.host) || [];
  }
}

const client = new OkHttpClient.Builder()
  .cookieJar(new MyCookieJar())
  .build();
```

---

## 💬 WebSocket Support

```ts
class MyWebSocketListener implements WebSocketListener {
  onOpen(ws: WebSocket, res: Response): void {
    console.log('Connection opened');
    ws.send('Hello Server!');
  }
  onMessage(ws: WebSocket, text: string): void {
    console.log('Message received:', text);
  }
  onFailure(ws: WebSocket, err: Error): void {
    console.error('WebSocket error:', err.message);
  }
}

const client = new OkHttpClient.Builder().build();
const request = new Request.Builder()
  .url('wss://echo.websocket.org')
  .build();

const webSocket = client.newWebSocket(request, new MyWebSocketListener());
```

---

## 🔒 Security & Authentication

### Custom SSL/TLS (Mutual Authentication)

```ts
const ca = context.resourceManager.getRawFileContentSync('ca.crt');
const clientCert = context.resourceManager.getRawFileContentSync('client.crt');
const clientKey = context.resourceManager.getRawFileContentSync('client.key');

const sslSocketFactory = new SSLSocketFactory(
  [ca],           // CA certificate
  clientCert,     // Client certificate
  clientKey,      // Client private key
  'your-password',// Password if private key is encrypted
  new X509TrustManager()
);

const client = new OkHttpClient.Builder()
  .sslSocketFactory(sslSocketFactory, new X509TrustManager())
  .build();
```

### Certificate Pinning

```ts
const pinner = new CertificatePinner.Builder()
  .add('api.example.com', 'sha256/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=')
  .add('api.example.com', 'sha256/BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB=')
  .build();

const client = new OkHttpClient.Builder()
  .certificatePinner(pinner)
  .build();
```

---

## 🧠 Best Practices

1. **Reuse `OkHttpClient` Instances**  
   Create once and share globally to enable connection pooling and caching.

2. **Always Close Response Bodies**
   ```ts
   try {
     const res = await client.newCall(req).execute();
     // Process response...
   } finally {
     res.close(); // Release resources
   }
   ```

3. **Set Reasonable Timeout and Connection Pool Parameters**

4. **Use Interceptors for Unified Logging, Authentication, and Error Handling**

5. **Catch Specific Exception Types**
   ```ts
   catch (e) {
     if (e instanceof SocketTimeoutException) {
       // Timeout
     } else if (e instanceof UnknownHostException) {
       // DNS resolution failed
     }
   }
   ```

---

## ⚠️ Known Limitations

- The `execute()` method is synchronous and runs on the current thread.
- WebSocket binary message support may vary by platform.
- HTTP/2 features are not yet supported.
- Some TLS features depend on underlying system capabilities.

---

## 📜 License

This project is licensed under the **Apache License 2.0**. See the [LICENSE](LICENSE) file for details.

---

## 🤝 Contributing & Support

- **GitCode Repository**: [https://gitcode.com/harmony-lib/okhttp-openHarmony](https://gitcode.com/harmony-lib/okhttp-openHarmony)
- **Issue Reporting**: Please submit an Issue
- **Contributions Welcome**: Submit a Pull Request
