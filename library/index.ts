
// ============================================================================
// 核心客户端类
// ============================================================================
export { OkHttpClient } from './src/main/ets/OkHttpClient';
export { Request } from './src/main/ets/Request';
export { Response } from './src//main/ets/Response';
export { Call } from './src/main/ets/Call';
export { RealCall } from './src/main/ets/connection/RealCall';
export { Dispatcher } from './src/main/ets/Dispatcher';
export { Interceptor, Chain } from './src/main/ets/Interceptor';
export { Protocol } from './src/main/ets/Protocol';
export { EventListener, EventListenerNONE} from './src/main/ets/EventListener'

// ============================================================================
// HTTP 消息组件
// ============================================================================
export { Headers } from './src/main/ets/Headers';
export { RequestBody } from './src/main/ets/RequestBody';
export { ResponseBody } from './src/main/ets/ResponseBody';
export { MediaType } from './src/main/ets/MediaType';
export { CacheControl } from './src/main/ets/CacheControl';
export { HttpUrl, HttpUrlBuilder } from './src/main/ets/HttpUrl';
export { FormBody } from './src/main/ets/FormBody';
export { Part, MultipartBody } from './src/main/ets/MultipartBody';
export { MultipartReader } from './src/main/ets/MultipartReader';
export { Challenge } from './src/main/ets/Challenge';
export { parseChallenges, promisesBody, receiveHeaders } from './src/main/ets/http/HttpHeaders';

// ============================================================================
// 连接与路由
// ============================================================================
export { Connection } from './src/main/ets/Connection';
export { RealConnection } from './src/main/ets/connection/RealConnection';
export { ConnectionPool } from './src/main/ets/ConnectionPool';
export { RealConnectionPool } from './src/main/ets/connection/RealConnectionPool';
export { Exchange } from './src/main/ets/connection/Exchange';
export { Route } from './src/main/ets/Route';
export { Address } from './src/main/ets/Address';
export { ConnectionSpec } from './src/main/ets/ConnectionSpec';
export { CipherSuite } from './src/main/ets/CipherSuite';

// ============================================================================
// 网络与 DNS
// ============================================================================
export { Dns, DnsSystem } from './src/main/ets/Dns';
export { Proxy, ProxyType} from './src/main/ets/Socket/Proxy';
export { ProxySelector } from './src/main/ets/ProxySelector';
export { NullProxySelector } from './src/main/ets/proxy/NullProxySelector';

// ============================================================================
// Socket 相关
// ============================================================================
export { SocketAddress } from './src/main/ets/Socket/SocketAddress';
export { SocketFactory } from './src/main/ets/Socket/SocketFactory';
export { SSLSocketFactory } from './src/main/ets/Socket/SSLSocketFactory';
export { SSLSocket, SSLSession } from './src/main/ets/Socket/SSLSocket';
export { TLSConnectOptions, TLSSecureOptions } from './src/main/ets/Socket/TLSConnectOptions';
export { TCPConnectOptions, NetAddress, ProxyOptions } from './src/main/ets/Socket/TCPConnectOptions';

// ============================================================================
// SSL/TLS 与证书
// ============================================================================
export { TlsVersion } from './src/main/ets/TlsVersion';
export { CertificatePinner } from './src/main/ets/CertificatePinner';
export { X509TrustManager, X509TrustManagerSystem } from './src/main/ets/Socket/X509TrustManager';
export { default as OkHostnameVerifier } from './src/main/ets/tls/OkHostnameVerifier';

// ============================================================================
// 认证相关
// ============================================================================
export { Authenticator, AuthenticatorNONE } from './src/main/ets/Authenticator';
export { ProxyAuthenticator, PreemptiveProxyAuthenticator } from './src/main/ets/ProxyAuthenticator';
export { Credentials } from './src/main/ets/Credentials';

// ============================================================================
// Cookie 管理
// ============================================================================
export { CookieJar } from './src/main/ets/CookieJar';
export { Cookie } from './src/main/ets/Cookie';

// ============================================================================
// 缓存相关
// ============================================================================
export { Cache } from './src/main/ets/Cache';
export { DiskLruCache } from './src/main/ets/cache/DiskLruCache';
export { CacheStrategy, Factory as CacheStrategyFactory } from './src/main/ets/cache/CacheStrategy';

// ============================================================================
// WebSocket 相关
// ============================================================================
export { WebSocket, Factory } from './src/main/ets/WebSocket';
export { WebSocketListener } from './src/main/ets/WebSocketListener';
export { RealWebSocket } from './src/main/ets/ws/RealWebSocket';
export { WebSocketProtocol } from './src/main/ets/ws/WebSocketProtocol';
export { WebSocketExtensions } from './src/main/ets/ws/WebSocketExtensions';
export { MessageDeflater } from './src/main/ets/ws/MessageDeflater';
export { MessageInflater } from './src/main/ets/ws/MessageInflater';

// ============================================================================
// 并发与任务管理
// ============================================================================
export { TaskRunner } from './src/main/ets/concurrent/TaskRunner';
export { TaskQueue } from './src/main/ets/concurrent/TaskQueue';

// ============================================================================
// I/O 相关
// ============================================================================
export { Sink } from './src/main/ets/okio/Sink';
export { SystemFileSystem } from './src/main/ets/io/FileSystem';

// ============================================================================
// 工具类
// ============================================================================
export { Utils } from './src/main/ets/utils/Utils';
export { EMPTY_HEADERS, EMPTY_RESPONSE, EMPTY_REQUEST} from './src/main/ets/utils/Utils';
export { LogUtil } from './src/main/ets/utils/LogUtils';
export { TimeUnit } from './src/main/ets/utils/TimeUnit';
export { Charset } from './src/main/ets/utils/Charset';
export { default as StringUtil } from './src/main/ets/utils/StringUtil';

// ============================================================================
// 错误类型（所有异常统一导出）
// ============================================================================
export {
  // 基础 I/O 异常
  IOException,
  InterruptedIOException,
  FileNotFoundException,
  
  // Socket 相关异常
  SocketException,
  SocketTimeoutException,
  UnknownHostException,
  
  // SSL/TLS 相关异常
  SSLException,
  SSLHandshakeException,
  SSLPeerUnverifiedException,
  
  // 证书相关异常
  CertificateException,
  SSLCertificateException,
  CertificateExpiredException,
  CertificateNotYetValidException,
  CertificateRevokedException,
  CertificatePathException,
  SNIException,
  
  // HTTP 协议异常
  ProtocolException,
  StreamResetException,
  
  // 连接相关异常
  ConnectionShutdownException,
  RouteException,
  ProxyConnectException,
  
  // 状态异常
  IllegalStateException
} from './src/main/ets/Error/error';