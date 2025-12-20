
/**
 * 服务器配置接口
 */
export interface ServerConfig {
  ip: string;
  httpPort: number;
  httpsPort: number;
  noPasswordPort: number;
  hasPasswordPort: number;
  http2Port: number;
  tls1_2Port: number;
  noAuthSocks5ProxyPort: number;
  hasAuthSocks5ProxyPort: number;
  noAuthProxyPort: number;
  hasAuthProxyPort: number;
  webSocketPort: number;
}

/**
 * Proxy配置
 */
export interface ProxyConfig {
  httpUsername: string;
  httpPassword: string;
  socks5Username: string;
  socks5Password: string;
}

/**
 * 基础 URL 配置接口
 */
export interface BaseUrls {
  http: string;
  https: string;
  noPasswordHttps: string;
  withPasswordHttps: string;
  wsServer: string;
  wssServer: string;
}

/**
 * 基础 HTTP 请求端点
 */
export interface BasicEndpoints {
  get: string;
  post: string;
  put: string;
  patch: string;
  delete: string;
  getDelay: string;
  redirect: string;
  getGzip: string;
  postGzip: string;
}

/**
 * 文件操作端点
 */
export interface FileEndpoints {
  upload: string;
  download: string;
  uploadedFile: (filename: string) => string;
  listUploads: string;
  filesPage: string;
}

/**
 * 证书管理端点
 */
export interface CertEndpoints {
  caCrt: string;
  serverCrt: string;
  clientCrt: string;
  clientKey: string;
  clientEncryptedKey: string;
  clientP12: string;
  clientEncryptedP12: string;
  clientBundle: string;
  list: string;
}

/**
 * 缓存测试端点
 */
export interface CacheEndpoints {
  health: string;
  get: string;
  post: string;
  cacheControl: (seconds: number) => string;
  responseHeaders: string;
  etag: (etag: string) => string;
  lastModified: (timestamp: number) => string;
  delay: (seconds: number) => string;
  uuid: string;
  bytes: (n: number) => string;
  redirectTo: string;
  redirectN: (n: number) => string;
  status: (code: number) => string;
  vary: string;
  gzip: string;
  conditional: string;
}

/**
 * SSL/TLS 证书路径配置
 */
export interface CertPaths {
  ca: string;
  clientKey: string;
  clientCrt: string;
  clientP12: string;
  clientEncryptedKey: string;
  clientEncryptedP12: string;
  password: string;
}

/**
 * 外部服务端点
 */
export interface ExternalEndpoints {
  postmanPost: string;
  postmanGet: string;
  httpbinPost: string;
  httpbinGet: string;
  httpbinImage: string;
  httpbinCache: string;
  httpbinBasicAuth: string;
  httpbinBearer: string;
}

/**
 * API 端点分组接口
 */
export interface Endpoints {
  basic: BasicEndpoints;
  files: FileEndpoints;
  certs: CertEndpoints;
  cache: CacheEndpoints;
  external: ExternalEndpoints;
}

/**
 * API 快捷访问接口
 */
export interface ApiConfig {
  // 基础请求
  get: string;
  post: string;
  put: string;
  patch: string;
  delete: string;
  getDelay: string;
  redirect: string;
  getGzip: string;
  postGzip: string;
  
  // 文件操作
  upload: string;
  download: string;
  
  // 缓存测试
  health: string;
  uuid: string;
  
  // 动态 URL 构建函数
  cacheControl: (seconds: number) => string;
  uploadedFile: (filename: string) => string;
  delay: (seconds: number) => string;
  status: (code: number) => string;
}

/**
 * 完整的 Demo 配置接口
 */
export interface DemoConfig {
  server: ServerConfig;
  baseUrls: BaseUrls;
  endpoints: Endpoints;
  certPaths: CertPaths;
  proxy: ProxyConfig;
  httpsPin: string;
}