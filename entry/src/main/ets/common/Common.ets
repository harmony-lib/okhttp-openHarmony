
import { DemoConfig, ApiConfig } from './types';

// ==================== 服务器配置常量 ====================
const API_IP = '47.107.58.65';
const HTTP_PORT = 4000;
const HTTPS_PORT = 4001;
const NO_PWD_PORT = 4003;
const HAS_PWD_PORT = 4002;
const TLS1_2 = 4004;
const HTTP2_PORT = 4005;
const NO_AUTH_SOCKS5_PROXY_PORT = 1080;
const HAS_AUTH_SOCKS5_PROXY_PORT = 1081;
const NO_AUTH_PROXY_PORT = 9200;
const HAS_AUTH_PROXY_PORT = 9201;
const WEB_SOCKET_PORT = 4000;  // WS 使用 HTTP 服务器端口
const TLS_WEB_SOCKET_PORT = 4001;  // WSS 使用 HTTPS 服务器端口

// ==================== 基础 URL ====================
const HTTP_BASE = `http://${API_IP}:${HTTP_PORT}`;
const HTTPS_BASE = `https://${API_IP}:${HTTPS_PORT}`;
const NO_PASSWORD_SERVER = `https://${API_IP}:${NO_PWD_PORT}`;
const USE_PASSWORD_SERVER = `https://${API_IP}:${HAS_PWD_PORT}`;
const WS_SERVER = `ws://${API_IP}:${WEB_SOCKET_PORT}`;
const WSS_SERVER = `wss://${API_IP}:${TLS_WEB_SOCKET_PORT}`;

// ==================== Demo 配置对象 ====================
const BASE_DEMO_CONFIG: DemoConfig = {
  // 服务器配置
  server: {
    ip: API_IP,
    httpPort: HTTP_PORT,
    httpsPort: HTTPS_PORT,
    noPasswordPort: NO_PWD_PORT,
    hasPasswordPort: HAS_PWD_PORT,
    http2Port: HTTP2_PORT,
    tls1_2Port: TLS1_2,
    noAuthSocks5ProxyPort: NO_AUTH_SOCKS5_PROXY_PORT,
    hasAuthSocks5ProxyPort: HAS_AUTH_SOCKS5_PROXY_PORT,
    noAuthProxyPort: NO_AUTH_PROXY_PORT,
    hasAuthProxyPort: HAS_AUTH_PROXY_PORT,
    webSocketPort: WEB_SOCKET_PORT,
  },

  // 基础服务器 URL
  baseUrls: {
    http: HTTP_BASE,
    https: HTTPS_BASE,
    noPasswordHttps: NO_PASSWORD_SERVER,
    withPasswordHttps: USE_PASSWORD_SERVER,
    wsServer: WS_SERVER,
    wssServer: WSS_SERVER,
  },

  // API 端点分组
  endpoints: {
    // 基础 HTTP 请求
    basic: {
      get: '/tpc/get',
      post: '/tpc/post',
      put: '/tpc/put',
      patch: '/tpc/patch',
      delete: '/tpc/delete',
      getDelay: '/tpc/getDelay',
      redirect: '/tpc/redirect',
      getGzip: '/tpc/getGzip',
      postGzip: '/tpc/postGzip',
    },

    // 文件操作
    files: {
      upload: '/tpc/upload',
      download: '/tpc/download',
      uploadedFile: (filename: string) => `/upload/${filename}`,
      listUploads: '/upload',
      filesPage: '/files',
    },

    // 证书管理
    certs: {
      caCrt: '/cert/ca.crt',
      serverCrt: '/cert/server.crt',
      clientCrt: '/cert/client.crt',
      clientKey: '/cert/client.key',
      clientEncryptedKey: '/cert/client_encrypted.key',
      clientP12: '/cert/client.p12',
      clientEncryptedP12: '/cert/client_encrypted.p12',
      clientBundle: '/cert/client-bundle',
      list: '/cert/list',
    },

    // 缓存测试
    cache: {
      health: '/health',
      get: '/get',
      post: '/post',
      cacheControl: (seconds: number) => `/cache/${seconds}`,
      responseHeaders: '/response-headers',
      etag: (etag: string) => `/etag/${etag}`,
      lastModified: (timestamp: number) => `/last-modified/${timestamp}`,
      delay: (seconds: number) => `/delay/${seconds}`,
      uuid: '/uuid',
      bytes: (n: number) => `/bytes/${n}`,
      redirectTo: '/redirect-to',
      redirectN: (n: number) => `/redirect/${n}`,
      status: (code: number) => `/status/${code}`,
      vary: '/vary',
      gzip: '/gzip',
      conditional: '/conditional',
    },

    // 外部服务
    external: {
      postmanPost: 'https://postman-echo.com/post',
      postmanGet: 'https://postman-echo.com/get',
      httpbinPost: 'http://httpbin.org/post',
      httpbinGet: 'http://httpbin.org/get',
      httpbinImage: 'http://httpbin.org/image/png',
      httpbinCache: 'http://httpbin.org/cache/60',
      httpbinBasicAuth: 'http://httpbin.org/basic-auth/username/password',
      httpbinBearer: 'http://httpbin.org/bearer',
    },
  },

  // 证书路径配置
  certPaths: {
    ca: 'ca.crt',
    clientKey: 'client.key',
    clientCrt: 'client.crt',
    clientP12: 'client.p12',
    clientEncryptedKey: 'client_encrypted.key',
    clientEncryptedP12: 'client_encrypted.p12',
    password: '123456',
  },

  // proxy配置
  proxy: {
    httpUsername: 'admin',
    httpPassword: '123456',
    socks5Username: 'admin',
    socks5Password: '123456',
  },

  // HTTPS Pin
  httpsPin: 'sha256/RfMpLDyj+WVToXjBnMj9uu0CNpZnFTdBUus1VEhR88Y=',
};

// ==================== 便捷访问器 ====================

/**
 * 构建完整的 HTTP URL
 * @param path - API 路径
 * @returns 完整的 HTTP URL
 */
export function buildHttpUrl(path: string): string {
  return `${BASE_DEMO_CONFIG.baseUrls.http}${path}`;
}

/**
 * 构建完整的 HTTPS URL
 * @param path - API 路径
 * @returns 完整的 HTTPS URL
 */
export function buildHttpsUrl(path: string): string {
  return `${BASE_DEMO_CONFIG.baseUrls.https}${path}`;
}

/**
 * 获取基础请求端点的完整 URL
 */
export const API: ApiConfig = {
  // 基础请求
  get: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.get),
  post: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.post),
  put: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.put),
  patch: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.patch),
  delete: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.delete),
  getDelay: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.getDelay),
  redirect: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.redirect),
  getGzip: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.getGzip),
  postGzip: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.basic.postGzip),

  // 文件操作
  upload: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.files.upload),
  download: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.files.download),

  // 缓存测试
  health: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.cache.health),
  uuid: buildHttpUrl(BASE_DEMO_CONFIG.endpoints.cache.uuid),

  // 动态 URL 构建函数
  cacheControl: (seconds: number) => buildHttpUrl(BASE_DEMO_CONFIG.endpoints.cache.cacheControl(seconds)),
  uploadedFile: (filename: string) => buildHttpUrl(BASE_DEMO_CONFIG.endpoints.files.uploadedFile(filename)),
  delay: (seconds: number) => buildHttpUrl(BASE_DEMO_CONFIG.endpoints.cache.delay(seconds)),
  status: (code: number) => buildHttpUrl(BASE_DEMO_CONFIG.endpoints.cache.status(code)),
};

/**
 * 导出配置对象
 */
export const DEMO_CONFIG: DemoConfig = BASE_DEMO_CONFIG;
