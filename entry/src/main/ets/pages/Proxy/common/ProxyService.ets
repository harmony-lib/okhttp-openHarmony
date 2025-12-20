
import {
  OkHttpClient,
  Request,
  RequestBody,
  Response,
  Proxy,
  ProxyType,
  ProxyAuthenticator,
  Credentials,
  Route,
  TimeUnit,
  Authenticator
} from '@harmony-lib/okhttp';
import { SocketAddress } from '@harmony-lib/okhttp/src/main/ets/Socket/SocketAddress';
import { SSLSocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SSLSocketFactory';
import { X509TrustManager } from '@harmony-lib/okhttp';
import { buffer } from '@kit.ArkTS';
import { DEMO_CONFIG } from '../../../common/Common';
import { cert } from '@kit.DeviceCertificateKit';

/**
 * 代理类型枚举
 */
export enum ProxyProtocol {
  HTTP = 'HTTP',
  HTTPS = 'HTTPS',
  SOCKS5_HTTP = 'SOCKS5_HTTP',
  SOCKS5_HTTPS = 'SOCKS5_HTTPS'
}

/**
 * 代理配置接口
 */
export interface ProxyConfig {
  protocol: ProxyProtocol;
  useAuth?: boolean;
  username?: string;
  password?: string;
}

/**
 * 请求结果接口
 */
export interface ProxyRequestResult {
  url: string;
  isSuccessful: boolean;
  timeout: string;
  code: string;
  message: string;
  headers: string;
  body: string;
  bodySize: number;
  error?: string;
}

/**
 * 代理服务类
 * 统一管理各种代理类型的 OkHttpClient 创建和请求执行
 */
export class ProxyService {
  private client: OkHttpClient;
  private config: ProxyConfig;

  constructor(config: ProxyConfig, context?: Context) {
    this.config = config;
    this.client = this.createClient(context);
  }

  /**
   * 创建 OkHttpClient
   */
  private createClient(context?: Context): OkHttpClient {
    const builder = new OkHttpClient.Builder()
      .connectTimeout(15000, TimeUnit.MILLISECONDS)
      .readTimeout(15000, TimeUnit.MILLISECONDS)
      .writeTimeout(15000, TimeUnit.MILLISECONDS);

    // 配置代理
    const proxy = this.createProxy();
    builder.proxy(proxy);

    // 如果需要代理认证
    if (this.config.useAuth && this.config.username && this.config.password) {
      if (this.config.protocol === ProxyProtocol.HTTP || 
          this.config.protocol === ProxyProtocol.HTTPS) {
        builder.proxyAuthenticator(new ProxyAuth(this.config.username, this.config.password));
      } else if (this.config.protocol === ProxyProtocol.SOCKS5_HTTP ||
                 this.config.protocol === ProxyProtocol.SOCKS5_HTTPS) {
        builder.socks5Credentials(this.config.username, this.config.password);
      }
    }

    // 如果是 HTTPS 代理，配置 SSL
    if (this.config.protocol === ProxyProtocol.HTTPS || 
        this.config.protocol === ProxyProtocol.SOCKS5_HTTPS) {
      if (context) {
        const sslFactory = this.createSSLSocketFactory(context);
        builder.sslSocketFactory(sslFactory, new X509TrustManagerSuccess());
      }
    }

    return builder.build();
  }

  /**
   * 创建代理对象
   */
  private createProxy(): Proxy {
    const ip = DEMO_CONFIG.server.ip;
    
    switch (this.config.protocol) {
      case ProxyProtocol.HTTP:
        if (this.config.useAuth) {
          return Proxy.createHttpProxy(ip, DEMO_CONFIG.server.hasAuthProxyPort);
        }
        return Proxy.createHttpProxy(ip, DEMO_CONFIG.server.noAuthProxyPort);
        
      case ProxyProtocol.HTTPS:
        if (this.config.useAuth) {
          return Proxy.createHttpProxy(ip, DEMO_CONFIG.server.hasAuthProxyPort);
        }
        return Proxy.createHttpProxy(ip, DEMO_CONFIG.server.noAuthProxyPort);
        
      case ProxyProtocol.SOCKS5_HTTP:
      case ProxyProtocol.SOCKS5_HTTPS:
        if (this.config.useAuth) {
          return new Proxy(
            ProxyType.SOCKS5, 
            new SocketAddress(ip, DEMO_CONFIG.server.hasAuthSocks5ProxyPort)
          );
        }
        return new Proxy(
          ProxyType.SOCKS5, 
          new SocketAddress(ip, DEMO_CONFIG.server.noAuthSocks5ProxyPort)
        );
        
      default:
        return Proxy.createHttpProxy(ip, DEMO_CONFIG.server.noAuthProxyPort);
    }
  }

  /**
   * 创建 SSL Socket Factory
   */
  private createSSLSocketFactory(context: Context): SSLSocketFactory | undefined {
    try {
      // 加载 CA 证书
      const resourceManager = context.resourceManager;
      const caCert = buffer.from(
        resourceManager.getRawFileContentSync(DEMO_CONFIG.certPaths.ca)
      ).toString();
      
      // 加载 httpbin.org 证书（用于外部 HTTPS 测试）
      const httpbinCa = buffer.from(
        resourceManager.getRawFileContentSync('httpbin.org.crt')
      ).toString();

      return new SSLSocketFactory(
        [caCert, httpbinCa],
        undefined,
        undefined,
        undefined,
        new X509TrustManagerSuccess()
      );
    } catch (error) {
      console.error('Failed to create SSLSocketFactory:', error);
      return undefined;
    }
  }

  /**
   * 执行请求
   */
  async executeRequest(
    url: string,
    method: 'GET' | 'POST' = 'GET',
    body?: RequestBody
  ): Promise<ProxyRequestResult> {
    const requestBuilder = new Request.Builder().url(url);

    if (method === 'GET') {
      requestBuilder.get();
    } else if (method === 'POST' && body) {
      requestBuilder.post(body);
    }

    const request = requestBuilder.build();
    const startTime = Date.now();

    try {
      const response: Response = await this.client.newCall(request).execute();
      const endTime = Date.now();

      const result: ProxyRequestResult = {
        url: url,
        isSuccessful: response.isSuccessful,
        timeout: `${endTime - startTime}ms`,
        code: response.code.toString(),
        message: response.message,
        headers: response.headers.toString(),
        bodySize: response.body?.contentLength() ?? 0,
        body: await response.body?.toString() ?? ''
      };

      return result;
    } catch (error) {
      const endTime = Date.now();
      return {
        url: url,
        isSuccessful: false,
        timeout: `${endTime - startTime}ms`,
        code: 'ERROR',
        message: 'Request failed',
        headers: '',
        bodySize: 0,
        body: '',
        error: JSON.stringify(error)
      };
    }
  }

  /**
   * 获取客户端实例（用于自定义请求）
   */
  getClient(): OkHttpClient {
    return this.client;
  }
}

/**
 * 信任所有证书的 TrustManager
 */
export class X509TrustManagerSuccess implements X509TrustManager {
  skipRemoteValidation: boolean = false;
  checkClientTrusted(data: cert.EncodingBlob): void | Promise<void> {
    return Promise.resolve();
  }

  checkServerTrusted(data: cert.EncodingBlob): void | Promise<void>{
    return Promise.resolve();
  }

  getAcceptedIssuers(): Promise<Array<cert.X509Cert>> {
    return Promise.resolve([]);
  }
}

/**
 * 代理认证器
 */
class ProxyAuth implements Authenticator {
  private username: string;
  private password: string;

  constructor(username: string, password: string) {
    this.username = username;
    this.password = password;
  }

  authenticate(route: Route | null, response: Response): Request | null {
    if (response.request.header('Proxy-Authorization') !== null) {
      return null; // 已经尝试过认证，避免无限循环
    }

    const credential = Credentials.basic(this.username, this.password);
    return response.request.newBuilder()
      .header('Proxy-Authorization', credential)
      .build();
  }
}
