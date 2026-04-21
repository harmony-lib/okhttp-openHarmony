# OpenHarmony 版 OkHttp 中文使用文档

**OkHttp for OpenHarmony** 是一个强大且高效的 HTTP 客户端库，基于广受欢迎的 OkHttp 框架移植而来，专为 OpenHarmony（鸿蒙）生态打造。该库提供完整的 HTTP/HTTPS 网络通信能力，支持连接池、缓存、拦截器、WebSocket 等高级特性。

---

## 📦 安装方式

通过 OpenHarmony 包管理器（ohpm）安装：

```bash
ohpm install @harmony-lib/okhttp
```

---

## 🗂️ 目录结构概览

```
httpclient-connectionPool/
├── entry/                     # 示例模块（含 Demo 和测试）
│   └── src/main/ets/         # 示例页面与用法
├── library/                  # 核心库代码
│   ├── src/main/cpp/         # IDN解析实现（C++）
│   └── src/main/ets/         # ArkTS/TypeScript 实现
│       ├── OkHttpClient.ts   # 主客户端类
│       ├── Request.ts        # 请求封装
│       ├── Response.ts       # 响应封装
│       ├── ConnectionPool.ts # 连接池
│       ├── Cache.ts          # 缓存机制
│       ├── Interceptor.ts    # 拦截器接口
│       ├── WebSocket.ts      # WebSocket 支持
│       └── ...               # 其他模块（HTTP/1.1、HTTP/2、TLS、错误处理等）
├── README.md
├── LICENSE
└── CHANGELOG.md
```

---

## 🚀 快速入门

### 发起一个简单的 GET 请求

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
    console.log('响应内容:', body);
  } else {
    console.error('请求失败:', response.code, response.message);
  }
} catch (error) {
  console.error('请求异常:', error.message);
}
```

---

## 📤 POST 请求示例

### 发送 JSON 数据

```ts
import { OkHttpClient, Request, RequestBody, MediaType } from '@harmony-lib/okhttp';

const client = new OkHttpClient.Builder().build();
const jsonData = JSON.stringify({ name: 'John Doe', email: 'john@example.com' });

const request = new Request.Builder()
  .url('https://api.example.com/users')
  .post(RequestBody.StringToRequestBody(jsonData, MediaType.toMediaType('application/json')))
  .build();

const response = await client.newCall(request).execute();
console.log('创建用户成功:', await response.body?.toString());
```

### 表单提交（Form Data）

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

### 文件上传（Multipart）

```ts
import { OkHttpClient, Request, MultipartBody, RequestBody, MediaType } from '@harmony-lib/okhttp';

const fileData = new Uint8Array([/* 文件字节数据 */]);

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

## ⚙️ 高级功能配置

### 添加请求头

```ts
const request = new Request.Builder()
  .url('https://api.example.com/data')
  .header('Authorization', 'Bearer your-token-here')
  .addHeader('Accept', 'application/json')
  .build();
```

### 设置超时时间

```ts
import { OkHttpClient, TimeUnit } from '@harmony-lib/okhttp';

const client = new OkHttpClient.Builder()
  .connectTimeout(10, TimeUnit.SECONDS)    // 连接超时
  .readTimeout(30, TimeUnit.SECONDS)      // 读取超时
  .writeTimeout(30, TimeUnit.SECONDS)     // 写入超时
  .callTimeout(60, TimeUnit.SECONDS)      // 总请求超时
  .build();
```

### 启用连接池

```ts
import { OkHttpClient, ConnectionPool, TimeUnit } from '@harmony-lib/okhttp';

const connectionPool = new ConnectionPool(
  5,  // 最大空闲连接数
  5,  // 保活时间
  TimeUnit.MINUTES
);

const client = new OkHttpClient.Builder()
  .connectionPool(connectionPool)
  .build();
```

### 启用 HTTP 缓存（磁盘缓存）

```ts
import { OkHttpClient, Cache } from '@harmony-lib/okhttp';

// 初始化 10MB 缓存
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

## 🔍 拦截器（Interceptor）

### 应用层拦截器（Application Interceptor）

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

### 网络层拦截器（Network Interceptor）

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

## 🌐 代理（Proxy）支持

### HTTP 代理（无认证）

```ts
const client = new OkHttpClient.Builder()
  .proxy(Proxy.createHttpProxy('proxy.example.com', 8080))
  .build();
```

### SOCKS5 代理（带认证）

```ts
const client = new OkHttpClient.Builder()
  .proxy(Proxy.createSocksProxy('socks.example.com', 1081))
  .socks5Credentials('username', 'password')
  .build();
```

---

## 🍪 Cookie 管理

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

## 💬 WebSocket 支持

```ts
class MyWebSocketListener implements WebSocketListener {
  onOpen(ws: WebSocket, res: Response): void {
    console.log('连接已打开');
    ws.send('Hello Server!');
  }
  onMessage(ws: WebSocket, text: string): void {
    console.log('收到消息:', text);
  }
  onFailure(ws: WebSocket, err: Error): void {
    console.error('WebSocket 错误:', err.message);
  }
}

const client = new OkHttpClient.Builder().build();
const request = new Request.Builder()
  .url('wss://echo.websocket.org')
  .build();

const webSocket = client.newWebSocket(request, new MyWebSocketListener());
```

---

## 🔒 安全与认证

### 自定义 SSL/TLS（双向认证）

```ts
const ca = context.resourceManager.getRawFileContentSync('ca.crt');
const clientCert = context.resourceManager.getRawFileContentSync('client.crt');
const clientKey = context.resourceManager.getRawFileContentSync('client.key');

const sslSocketFactory = new SSLSocketFactory(
  [ca],           // CA 证书
  clientCert,     // 客户端证书
  clientKey,      // 客户端私钥
  'your-password',// 若私钥加密则提供密码
  new X509TrustManager()
);

const client = new OkHttpClient.Builder()
  .sslSocketFactory(sslSocketFactory, new X509TrustManager())
  .build();
```

### 证书固定（Certificate Pinning）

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

## 🧠 最佳实践

1. **复用 `OkHttpClient` 实例**  
   创建一次，全局共享，以启用连接池和缓存。

2. **始终关闭响应体**
   ```ts
   try {
     const res = await client.newCall(req).execute();
     // 处理响应...
   } finally {
     res.close(); // 释放资源
   }
   ```

3. **合理设置超时与连接池参数**

4. **使用拦截器统一处理日志、鉴权、错误**

5. **精确捕获异常类型进行处理**
   ```ts
   catch (e) {
     if (e instanceof SocketTimeoutException) {
       // 超时
     } else if (e instanceof UnknownHostException) {
       // DNS 解析失败
     }
   }
   ```

---

## ⚠️ 已知限制

- `execute()` 方法为同步调用，运行在当前线程。
- WebSocket 的二进制消息支持可能因平台而异。
- HTTP/2 功能暂未支持。
- 部分 TLS 特性依赖系统底层能力。

---

## 📜 许可证

本项目采用 **Apache License 2.0** 开源协议。详情请参阅 [LICENSE](LICENSE) 文件。

---

## 🤝 贡献与支持

- **GitCode 仓库**: [https://gitcode.com/harmony-lib/okhttp-openHarmony](https://gitcode.com/harmony-lib/okhttp-openHarmony)
- **问题反馈**: 请提交 Issue
- **欢迎贡献**: 提交 Pull Request