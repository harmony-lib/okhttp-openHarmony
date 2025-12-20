
import { OkHttpClient, X509TrustManager, Request, Response, RequestBody } from '@harmony-lib/okhttp';
import { SSLSocketFactory } from '@harmony-lib/okhttp/src/main/ets/Socket/SSLSocketFactory';
import { cert } from '@kit.DeviceCertificateKit';
import { buffer } from '@kit.ArkTS';
import { CertificateException } from '@harmony-lib/okhttp/src/main/ets/Error/error';
import { RequestResult } from './HttpService';
/**
 * 请求配置接口
 */
export interface RequestConfig {
  url: string;
  method?: 'GET' | 'POST' | 'PUT' | 'DELETE' | 'PATCH';
  body?: RequestBody;
  headers?: Map<string, string>;
  client?: OkHttpClient;
}

/**
 * HTTPS 认证类型
 */
export enum HttpsAuthType {
  ONE_WAY = 'oneWay',           // 单向认证
  MUTUAL_NO_PASSWORD = 'mutualNoPassword',  // 双向认证（无密码）
  MUTUAL_WITH_PASSWORD = 'mutualWithPassword'  // 双向认证（带密码）
}

/**
 * HTTPS 配置
 */
export interface HttpsConfig {
  authType: HttpsAuthType;
  ca: string;  // CA 证书内容
  clientCert?: string;  // 客户端证书内容
  clientKey?: string;   // 客户端私钥内容
  password?: string;    // 私钥密码
}

/**
 * HTTPS 服务类
 */
export class HttpsService {
  private baseClient: OkHttpClient;
  private config: HttpsConfig;
  private sslSocketFactory: SSLSocketFactory;
  private trustManager: X509TrustManager;
  private sslSocketFactorySkipValidation: SSLSocketFactory;
  private trustManagerSkipValidation: X509TrustManager;

  constructor(config: HttpsConfig) {
    this.config = config;
    
    // 初始化信任管理器
    this.trustManager = new X509TrustManagerSuccess();
    this.trustManagerSkipValidation = new X509TrustManagerSkipValidation();

    // 根据认证类型初始化 SSL Socket Factory
    if (config.authType === HttpsAuthType.ONE_WAY) {
      // 单向认证：只需要 CA 证书
      this.sslSocketFactory = new SSLSocketFactory(
        [config.ca],
        undefined,
        undefined,
        undefined,
        this.trustManager
      );
      this.sslSocketFactorySkipValidation = new SSLSocketFactory(
        undefined,
        undefined,
        undefined,
        undefined,
        this.trustManagerSkipValidation
      );
    } else {
      // 双向认证：需要 CA 证书、客户端证书和私钥
      const caCerts = config.ca ? [config.ca] : undefined;
      this.sslSocketFactory = new SSLSocketFactory(
        caCerts,
        config.clientCert,
        config.clientKey,
        config.password,
        this.trustManager
      );
      this.sslSocketFactorySkipValidation = new SSLSocketFactory(
        undefined,
        config.clientCert,
        config.clientKey,
        config.password,
        this.trustManagerSkipValidation
      );
    }

    // 创建基础客户端
    this.baseClient = new OkHttpClient.Builder()
      .sslSocketFactory(this.sslSocketFactory, this.trustManager)
      .build();
  }

  /**
   * 获取基础客户端
   */
  getClient(): OkHttpClient {
    return this.baseClient;
  }

  /**
   * 获取跳过证书校验的客户端
   */
  getClientSkipValidation(): OkHttpClient {
    return this.baseClient.newBuilder()
      .sslSocketFactory(this.sslSocketFactorySkipValidation, this.trustManagerSkipValidation)
      .build();
  }

  /**
   * 获取自定义证书校验的客户端
   */
  getClientWithCustomValidation(): OkHttpClient {
    const customTrustManager = new CustomX509TrustManager();
    let customSslFactory: SSLSocketFactory;

    if (this.config.authType === HttpsAuthType.ONE_WAY) {
      customSslFactory = new SSLSocketFactory(
        [this.config.ca],
        undefined,
        undefined,
        undefined,
        customTrustManager
      );
    } else {
      const caCerts = this.config.ca ? [this.config.ca] : undefined;
      customSslFactory = new SSLSocketFactory(
        caCerts,
        this.config.clientCert,
        this.config.clientKey,
        this.config.password,
        customTrustManager
      );
    }

    return this.baseClient.newBuilder()
      .sslSocketFactory(customSslFactory, customTrustManager)
      .build();
  }

  /**
   * 执行 HTTPS 请求
   */
  async executeRequest(config: RequestConfig): Promise<RequestResult> {
    const client = config.client || this.baseClient;
    const startTime = Date.now();

    try {
      let requestBuilder = new Request.Builder().url(config.url);

      switch (config.method?.toUpperCase()) {
        case 'GET':
          requestBuilder = requestBuilder.get();
          break;
        case 'POST':
          requestBuilder = requestBuilder.post(config.body!);
          break;
        case 'PUT':
          requestBuilder = requestBuilder.put(config.body!);
          break;
        case 'DELETE':
          requestBuilder = requestBuilder.delete(config.body);
          break;
        case 'PATCH':
          requestBuilder = requestBuilder.patch(config.body!);
          break;
      }

      const request = requestBuilder.build();
      const response = await client.newCall(request).execute();
      const endTime = Date.now();

      const bodyStr = await response.body?.toString() ?? '';

      return {
        url: config.url,
        isSuccessful: response.isSuccessful,
        timeout: `${endTime - startTime}ms`,
        code: response.code.toString(),
        message: response.message,
        headers: response.headers.toString(),
        body: bodyStr,
        bodySize: response.body?.contentLength() ?? 0,
        requestURL: response.request.url.toString(),
        requestHeader: response.request.headers.toString()
      };
    } catch (error) {
      const endTime = Date.now();
      return {
        url: config.url,
        isSuccessful: false,
        timeout: `${endTime - startTime}ms`,
        code: 'ERROR',
        message: 'Request failed',
        headers: '',
        body: '',
        bodySize: 0,
        requestURL: config.url,
        requestHeader: '',
        error: JSON.stringify(error)
      };
    }
  }
}

/**
 * 成功的信任管理器（正常校验）
 */
export class X509TrustManagerSuccess implements X509TrustManager {
  skipRemoteValidation: boolean = false;

  checkClientTrusted(data: cert.EncodingBlob): void {
    // 一般客户端不做该校验
  }

  checkServerTrusted(data: cert.EncodingBlob): void {
    // 信任服务端证书（不做校验）
  }
}

/**
 * 跳过校验的信任管理器
 */
export class X509TrustManagerSkipValidation implements X509TrustManager {
  skipRemoteValidation: boolean = true;

  checkClientTrusted(data: cert.EncodingBlob): void {
    // 信任客户端证书（不做校验）
  }

  checkServerTrusted(data: cert.EncodingBlob): void {
    // 信任服务端证书（不做校验）
  }
}

/**
 * 自定义证书校验管理器
 */
export class CustomX509TrustManager implements X509TrustManager {
  skipRemoteValidation: boolean = false;

  checkClientTrusted(data: cert.EncodingBlob): void {
    // 一般客户端不做该校验
  }

  async checkServerTrusted(data: cert.EncodingBlob): Promise<void> {
    // 除校验服务器证书外的其他自定义校验
    // 若不希望进行服务器证书校验,只进行自定义校验,则需要先设定skipRemoteValidation为true
    let realCert = await cert.createX509Cert(data);
    
    // 判断服务器证书起始时间是否为25年
    if (!realCert.getNotBeforeTime().startsWith('25')) {
      throw new CertificateException('自定义证书校验失败');
    }
    
    // 判断服务器证书截至时间是否为26年
    if (!realCert.getNotAfterTime().startsWith('26')) {
      throw new CertificateException('自定义证书校验失败');
    }
  }
}
