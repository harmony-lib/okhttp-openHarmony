
import {
  OkHttpClient,
  Request,
  RequestBody,
  Response,
  MediaType,
  FormBody,
  MultipartBody,
  Sink,
  SSLSocketFactory,
  X509TrustManager,
  EMPTY_REQUEST
} from '@harmony-lib/okhttp';
import { fileIo as fs } from '@kit.CoreFileKit';
import { buffer } from '@kit.ArkTS';
import { cert } from '@kit.DeviceCertificateKit';

/**
 * 请求结果接口
 */
export interface RequestResult {
  url: string;
  isSuccessful: boolean;
  timeout: string;
  code: string;
  message: string;
  headers: string;
  body: string;
  bodySize: number;
  requestURL: string;
  requestHeader: string;
  error?: string;
}

/**
 * 请求配置接口
 */
export interface RequestConfig {
  url: string;
  method?: 'GET' | 'POST' | 'PUT' | 'DELETE' | 'PATCH';
  body?: RequestBody;
  headers?: Map<string, string>;
}

/**
 * HTTP 服务类 - 封装所有 HTTP 请求逻辑
 */
export class HttpService {
  private client: OkHttpClient;

  constructor(client: OkHttpClient) {
    this.client = client;
  }

  /**
   * 执行请求
   */
  async executeRequest(config: RequestConfig): Promise<RequestResult> {
    const requestBuilder = new Request.Builder().url(config.url);

    // 设置请求方法和 body
    switch (config.method) {
      case 'POST':
        requestBuilder.post(config.body ?? EMPTY_REQUEST);
        break;
      case 'PUT':
        requestBuilder.put(config.body ?? EMPTY_REQUEST);
        break;
      case 'DELETE':
        requestBuilder.delete(config.body);
        break;
      case 'PATCH':
        requestBuilder.patch(config.body ?? EMPTY_REQUEST);
        break;
      default:
        requestBuilder.get();
    }

    // 添加自定义 headers
    if (config.headers) {
      config.headers.forEach((value, key) => {
        requestBuilder.addHeader(key, value);
      });
    }

    let request = requestBuilder.build();
    let startTime = Date.now();
    console.log("开始时间", startTime.toString())

    try {
      let response = await this.client.newCall(request).execute();
      let endTime = Date.now();
      console.log("结束时间", endTime.toString())

      return {
        url: config.url,
        isSuccessful: response.isSuccessful,
        timeout: `${endTime - startTime}ms`,
        code: response.code.toString(),
        message: response.message,
        headers: response.headers.toString(),
        body: await response.body?.toString() ?? '',
        bodySize: response.body?.contentLength() ?? 0,
        requestURL: response.request.url.toString(),
        requestHeader: response.request.headers.toString(),
      };
    } catch (error) {
      console.error("请求失败:", JSON.stringify(error), "message: ", error.message)
      let endTime = Date.now();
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

  /**
   * 创建 JSON RequestBody
   */
  static createJsonBody(data: object): RequestBody {
    const json = JSON.stringify(data);
    const mediaType = MediaType.toMediaType("application/json; charset=utf-8");
    return RequestBody.StringToRequestBody(json, mediaType);
  }

  /**
   * 创建 FormBody
   */
  static createFormBody(params: Map<string, string>): RequestBody {
    const formBuilder = new FormBody.Builder();
    params.forEach((value, key) => {
      formBuilder.add(key, value);
    });
    return formBuilder.build();
  }

  /**
   * 创建自定义文件上传 RequestBody（带进度）
   */
  static createFileBody(
    file: fs.File,
    contentType: MediaType | null,
    onProgress?: (progress: number) => void
  ): RequestBody {
    class FileRequestBody extends RequestBody {
      private fileSize: number;
      private onProgress?: (progress: number) => void;

      constructor(file: fs.File, contentType: MediaType | null, onProgress?: (progress: number) => void) {
        super();
        this.fileSize = fs.statSync(file.fd).size;
        this.onProgress = onProgress;
      }

      override contentType() {
        return contentType;
      }

      override contentLength() {
        return this.fileSize;
      }

      override async writeTo(sink: Sink) {
        const size = this.contentLength();
        const arrayBuffer = new ArrayBuffer(8192);
        let totalLength = 0;
        const stream = fs.fdopenStreamSync(file.fd, 'r');

        try {
          while (totalLength < size) {
            const readSize = stream.readSync(arrayBuffer);
            if (readSize <= 0) break;

            totalLength += readSize;
            await sink.write(new Uint8Array(arrayBuffer.slice(0, readSize)), readSize);
            await sink.flush();

            if (this.onProgress) {
              const progress = Math.ceil((totalLength / this.fileSize) * 100);
              this.onProgress(progress);
            }
          }
        } catch (err) {
          console.error("Read file failed:", err.message);
        } finally {
          stream.closeSync();
        }
      }
    }

    return new FileRequestBody(file, contentType, onProgress);
  }

  /**
   * 创建 MultipartBody（文件上传）
   */
  static createMultipartBody(
    file: fs.File,
    fileName: string,
    fieldName: string = 'file',
    additionalParams?: Map<string, string>
  ): RequestBody {
    const multipartBuilder = new MultipartBody.Builder().setType(MultipartBody.FORM);

    // 添加额外参数
    if (additionalParams) {
      additionalParams.forEach((value, key) => {
        multipartBuilder.addFormDataPart(key, value);
      });
    }

    // 添加文件
    const fileBody = RequestBody.FileAsRequestBody(file, MediaType.toMediaType('application/octet-stream'));
    multipartBuilder.addFormDataPart(fieldName, fileName, fileBody);

    return multipartBuilder.build();
  }
}

interface SSLConfig{
  sslSocketFactory: SSLSocketFactory,
  trustManager: X509TrustManager
}
/**
 * SSL 配置工厂类
 */
export class SSLConfigFactory {
  /**
   * 创建单向认证配置（需要 CA 证书）
   */
  static createOneWayAuth(caCert: string, trustManager: X509TrustManager): SSLConfig {
    const sslSocketFactory = new SSLSocketFactory(
      [caCert],
      undefined,
      undefined,
      undefined,
      trustManager
    );
    return { sslSocketFactory, trustManager };
  }

  /**
   * 创建双向认证配置（CA + 客户端证书）
   */
  static createTwoWayAuth(
    caCert: string,
    clientCert: string,
    clientKey: string,
    password?: string,
    trustManager?: X509TrustManager
  ): SSLConfig{
    const tm = trustManager ?? new X509TrustManagerDefault();
    const sslSocketFactory = new SSLSocketFactory(
      [caCert],
      clientCert,
      clientKey,
      password,
      tm
    );
    return { sslSocketFactory, trustManager: tm };
  }

  /**
   * 创建跳过验证配置（测试用，不安全）
   */
  static createSkipValidation(): SSLConfig{
    const trustManager = new X509TrustManagerSkipValidation();
    const sslSocketFactory = new SSLSocketFactory(
      undefined,
      undefined,
      undefined,
      undefined,
      trustManager
    );
    return { sslSocketFactory, trustManager };
  }
}

/**
 * 默认 TrustManager（正常验证）
 */
class X509TrustManagerDefault implements X509TrustManager {
  skipRemoteValidation: boolean = false;

  checkClientTrusted(data: cert.EncodingBlob): void {
    // 默认实现
  }

  checkServerTrusted(data: cert.EncodingBlob): void {
    // 默认实现
  }
}

/**
 * 跳过验证的 TrustManager（仅用于测试）
 */
class X509TrustManagerSkipValidation implements X509TrustManager {
  skipRemoteValidation: boolean = false;

  checkClientTrusted(data: cert.EncodingBlob): void {
    // 跳过验证
  }

  checkServerTrusted(data: cert.EncodingBlob): void {
    // 跳过验证
  }
}
