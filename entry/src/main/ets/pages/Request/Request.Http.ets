
import {
  OkHttpClient,
  RequestBody,
  MediaType,
  MultipartBody,
  Interceptor,
  Chain,
  Dns,
  DnsSystem,
  CookieJar,
  Cookie,
  HttpUrl,
  Authenticator,
  Route,
  Credentials,
  Cache,
  Request,
  Response,
  Sink,
  TimeUnit
} from '@harmony-lib/okhttp';
import { connection } from '@kit.NetworkKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { buffer, HashMap, List } from '@kit.ArkTS';
import { API, DEMO_CONFIG } from '../../common/Common';
import { HttpService, RequestResult, RequestConfig } from './common/HttpService';
import {
  RequestButton,
  ResponseDisplay,
  UrlInput,
  SectionTitle,
  EmptyState
} from './common/HttpUIComponents';

@Entry
@Component
export struct RequestHttpComplete {
  private httpService: HttpService | undefined = undefined;
  private client: OkHttpClient | undefined = undefined;
  private cookieJar: CookieJar = new MyCookieJar();
  private dns: Dns = new CustomDNS();

  @State url: string = API.get;
  @State result: RequestResult | undefined = undefined;
  @State isLoading: boolean = false;
  @State activeTab: number = 0;
  @State uploadProgress: number = 0;

  aboutToAppear() {
    // 初始化 HTTP 客户端
    this.client = new OkHttpClient.Builder()
      .connectTimeout(30000, TimeUnit.MILLISECONDS)
      .readTimeout(30000, TimeUnit.MILLISECONDS)
      .writeTimeout(30000, TimeUnit.MILLISECONDS)
      .build();

    this.httpService = new HttpService(this.client);
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('HTTP 请求测试（完整版）')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#007DFF')
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.Start)

      Scroll() {
        Column({ space: 16 }) {
          // URL 输入区域
          UrlInput({ url: $url, placeholder: DEMO_CONFIG.baseUrls.http, label: '请求地址' })

          // 上传进度条
          if (this.uploadProgress > 0) {
            Column({ space: 4 }) {
              Row() {
                Text('上传进度')
                  .fontSize(12)
                  .fontColor('#999999')
                Blank()
                Text(`${this.uploadProgress}%`)
                  .fontSize(12)
                  .fontColor('#007DFF')
                  .fontWeight(FontWeight.Bold)
              }
              .width('100%')

              Progress({ value: this.uploadProgress, total: 100, type: ProgressType.Linear })
                .color('#007DFF')
                .width('100%')
                .style({ strokeWidth: 6 })
            }
            .width('100%')
            .padding(12)
            .backgroundColor(Color.White)
            .borderRadius(8)
          }

          // 功能分类标签
          Tabs({ index: $$this.activeTab }) {
            // 基础请求
            TabContent() {
              this.BasicRequestsTab()
            }.tabBar('基础请求')

            // 文件操作
            TabContent() {
              this.FileOperationsTab()
            }.tabBar('文件操作')

            // 高级功能
            TabContent() {
              this.AdvancedFeaturesTab()
            }.tabBar('高级功能')

            // 认证&缓存
            TabContent() {
              this.AuthCacheTab()
            }.tabBar('认证&缓存')
          }
          .barMode(BarMode.Scrollable)
          .barHeight(44)

          // 响应结果展示
          if (this.result) {
            Column({ space: 8 }) {
              SectionTitle({ title: '响应结果' })
              ResponseDisplay({ result: this.result })
            }
          } else if (!this.isLoading) {
            EmptyState({ message: '点击上方按钮发起请求' })
          }
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor('#F5F5F5')
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 基础请求标签页
   */
  @Builder
  BasicRequestsTab() {
    Column({ space: 12 }) {
      RequestButton({
        label: 'GET 请求',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleGet()
      })

      RequestButton({
        label: 'POST JSON',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handlePostJson()
      })

      RequestButton({
        label: 'POST FormBody',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handlePostForm()
      })

      RequestButton({
        label: 'POST Multipart',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handlePostMultipart()
      })

      RequestButton({
        label: 'PUT 请求',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handlePut()
      })

      RequestButton({
        label: 'DELETE 请求',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleDelete()
      })

      RequestButton({
        label: 'PATCH 请求',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handlePatch()
      })
    }
    .width('100%')
    .padding(16)
  }

  /**
   * 文件操作标签页
   */
  @Builder
  FileOperationsTab() {
    Column({ space: 12 }) {
      RequestButton({
        label: '文件下载',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleFileDownload()
      })

      RequestButton({
        label: '分块下载',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleChunkDownload()
      })

      RequestButton({
        label: '自定义Body上传',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleCustomBodyUpload()
      })

      RequestButton({
        label: 'Chunk POST',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleChunkPost()
      })
    }
    .width('100%')
    .padding(16)
  }

  /**
   * 高级功能标签页
   */
  @Builder
  AdvancedFeaturesTab() {
    Column({ space: 12 }) {
      RequestButton({
        label: 'GZIP 响应',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleGzipResponse()
      })

      RequestButton({
        label: '重定向',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleRedirect()
      })

      RequestButton({
        label: '拦截器',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleInterceptor()
      })

      RequestButton({
        label: 'Network拦截器',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleNetworkInterceptor()
      })

      RequestButton({
        label: '自定义DNS',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleCustomDNS()
      })

      RequestButton({
        label: 'CookieJar',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleCookieJar()
      })
    }
    .width('100%')
    .padding(16)
  }

  /**
   * 认证&缓存标签页
   */
  @Builder
  AuthCacheTab() {
    Column({ space: 12 }) {
      RequestButton({
        label: 'Basic Auth',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleBasicAuth()
      })

      RequestButton({
        label: 'Bearer Auth',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleBearerAuth()
      })

      RequestButton({
        label: 'Cache 缓存',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleCache()
      })
    }
    .width('100%')
    .padding(16)
  }

  // ==================== 请求处理方法 ====================

  /**
   * GET 请求
   */
  private async handleGet() {
    if (!this.httpService) return;
    const requestUrl = API.get;
    this.url = requestUrl;
    await this.executeRequest({
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * POST JSON
   */
  private async handlePostJson() {
    if (!this.httpService) return;
    const requestUrl = API.post;
    this.url = requestUrl;
    const jsonData: ESObject = {
      name: '测试数据',
      timestamp: Date.now()
    };
    await this.executeRequest({
      url: requestUrl,
      method: 'POST',
      body: HttpService.createJsonBody(jsonData)
    });
  }

  /**
   * POST Form
   */
  private async handlePostForm() {
    if (!this.httpService) return;
    const requestUrl = API.post;
    this.url = requestUrl;
    const formParams = new Map<string, string>();
    formParams.set('id', '你好 世界');
    formParams.set('name', 'hello world');

    await this.executeRequest({
      url: requestUrl,
      method: 'POST',
      body: HttpService.createFormBody(formParams)
    });
  }

  /**
   * POST Multipart
   */
  private async handlePostMultipart() {
    if (!this.httpService || !this.client) return;
    const requestUrl = 'http://httpbin.org/post';
    this.url = requestUrl;
    
    try {
      const context = this.getUIContext().getHostContext();
      if (!context) return;
      const path1 = context.resourceDir + '/hello.txt';
      const path2 = context.resourceDir + '/blue.jpg';
      const file1 = fs.openSync(path1, fs.OpenMode.READ_ONLY);
      const file2 = fs.openSync(path2, fs.OpenMode.READ_ONLY);

      const multipart = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('name', 'test')
        .addFormDataPart('email', 'test@123456789')
        .addFormDataPart('File1', 'test1.txt',
          RequestBody.FileAsRequestBody(file1, MediaType.toMediaType('plain/text')))
        .addFormDataPart('File2', 'test2.jpg',
          RequestBody.FileAsRequestBody(file2, MediaType.toMediaType('image/jpg')))
        .addFormDataPart('File3', 'test3.txt',
          RequestBody.StringToRequestBody('hello'))
        .build();

      await this.executeRequest({
        url: requestUrl,
        method: 'POST',
        body: multipart
      });
    } catch (error) {
      this.showError('文件读取失败: ' + JSON.stringify(error));
    }
  }

  /**
   * PUT 请求
   */
  private async handlePut() {
    if (!this.httpService) return;
    const requestUrl = API.put;
    this.url = requestUrl;
    const jsonData: ESObject = { id: 1, name: 'Updated' };
    await this.executeRequest({
      url: requestUrl,
      method: 'PUT',
      body: HttpService.createJsonBody(jsonData)
    });
  }

  /**
   * DELETE 请求
   */
  private async handleDelete() {
    if (!this.httpService) return;
    const requestUrl = API.delete;
    this.url = requestUrl;
    await this.executeRequest({
      url: requestUrl,
      method: 'DELETE'
    });
  }

  /**
   * PATCH 请求
   */
  private async handlePatch() {
    if (!this.httpService) return;
    const requestUrl = API.patch;
    this.url = requestUrl;
    const jsonData: ESObject = { status: 'patched' };
    await this.executeRequest({
      url: requestUrl,
      method: 'PATCH',
      body: HttpService.createJsonBody(jsonData)
    });
  }

  /**
   * 文件下载
   */
  private async handleFileDownload() {
    if (!this.client) return;
    const requestUrl = 'http://httpbin.org/image/png';
    this.url = requestUrl;

    this.isLoading = true;
    this.result = undefined;
    this.uploadProgress = 0;

    try {
      const request = new Request.Builder()
        .get()
        .url(requestUrl)
        .build();

      const startTime = Date.now();
      const response = await this.client.newCall(request).execute();
      
      // 模拟进度（因为 bytes() 方法无法直接获取进度）
      this.uploadProgress = 30;
      
      const endTime = Date.now();

      const context = this.getUIContext().getHostContext();
      if (!context) throw new Error('Context not available');

      this.uploadProgress = 60;
      
      const savePath = context.cacheDir + '/download_image.png';
      const file = fs.openSync(savePath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
      const arrayBuffer = await response.body?.bytes();
      
      this.uploadProgress = 90;
      
      if (arrayBuffer) {
        fs.writeSync(file.fd, buffer.from(arrayBuffer).buffer);
        fs.closeSync(file.fd);
      }
      
      this.uploadProgress = 100;

      this.result = {
        url: 'http://httpbin.org/image/png',
        isSuccessful: response.isSuccessful,
        timeout: `${endTime - startTime}ms`,
        code: response.code.toString(),
        message: response.message,
        headers: response.headers.toString(),
        body: `文件已保存到: ${savePath}`,
        bodySize: arrayBuffer?.byteLength ?? 0,
        requestURL: response.request.url.toString(),
        requestHeader: response.request.headers.toString()
      };
    } catch (error) {
      this.showError('下载失败: ' + JSON.stringify(error));
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 分块下载
   */
  private async handleChunkDownload() {
    if (!this.client) return;
    const requestUrl = 'http://httpbin.org/image/png';
    this.url = requestUrl;

    this.isLoading = true;
    this.result = undefined;
    this.uploadProgress = 0;

    try {
      const request = new Request.Builder()
        .get()
        .url(requestUrl)
        .build();

      const startTime = Date.now();
      const response = await this.client.newCall(request).execute();
      
      // 获取文件总大小
      const contentLength = parseInt(response.header('Content-Length') || '0');
      
      const endTime = Date.now();

      const context = this.getUIContext().getHostContext();
      if (!context) throw new Error('Context not available');

      const savePath = context.cacheDir + '/download_chunk.png';
      const file = fs.openSync(savePath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
      const stream = response.body?.source();

      let totalBytes = 0;
      if (stream) {
        const chunkSize = 8192;
        const arrayBuffer = new ArrayBuffer(chunkSize);
        let readSize: number;

        while ((readSize = await stream.read(new Uint8Array(arrayBuffer), chunkSize)) > 0) {
          totalBytes += readSize;
          fs.writeSync(file.fd, arrayBuffer.slice(0, readSize));
          
          // 更新下载进度
          if (contentLength > 0) {
            this.uploadProgress = Math.floor((totalBytes / contentLength) * 100);
          }
        }
      }

      this.uploadProgress = 100;
      fs.closeSync(file.fd);

      this.result = {
        url: requestUrl,
        isSuccessful: response.isSuccessful,
        timeout: `${endTime - startTime}ms`,
        code: response.code.toString(),
        message: response.message,
        headers: response.headers.toString(),
        body: `分块下载完成，文件已保存到: ${savePath}，总大小: ${totalBytes} bytes`,
        bodySize: totalBytes,
        requestURL: response.request.url.toString(),
        requestHeader: response.request.headers.toString()
      };
    } catch (error) {
      this.showError('分块下载失败: ' + JSON.stringify(error));
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 自定义Body上传（带进度）
   */
  private async handleCustomBodyUpload() {
    if (!this.client) return;
    const requestUrl = DEMO_CONFIG.endpoints.external.httpbinPost;
    this.url = requestUrl;

    try {
      this.uploadProgress = 0;
      const context = this.getUIContext().getHostContext();
      if (!context) return;

      const path1 = context.resourceDir + '/hello.txt';
      const path2 = context.resourceDir + '/blue.jpg';
      const file1 = fs.openSync(path1, fs.OpenMode.READ_ONLY);
      const file2 = fs.openSync(path2, fs.OpenMode.READ_ONLY);

      const multipart = new MultipartBody.Builder()
        .setType(MultipartBody.FORM)
        .addFormDataPart('name', 'test')
        .addFormDataPart('email', 'test@123456789')
        .addFormDataPart('File1', 'test1.txt',
          this.createCustomRequestBody(file1, MediaType.toMediaType('plain/text')))
        .addFormDataPart('File2', 'test2.jpg',
          this.createCustomRequestBody(file2, MediaType.toMediaType('image/jpg'), (progress) => {
            this.uploadProgress = progress;
          }))
        .addFormDataPart('File3', 'test3.txt',
          RequestBody.StringToRequestBody('hello'))
        .build();

      await this.executeRequest({
        url: requestUrl,
        method: 'POST',
        body: multipart
      });
    } catch (error) {
      this.showError('自定义上传失败: ' + JSON.stringify(error));
    }
  }

  /**
   * Chunk POST
   */
  private async handleChunkPost() {
    if (!this.client) return;
    const requestUrl = DEMO_CONFIG.endpoints.external.httpbinPost;
    this.url = requestUrl;

    try {
      this.uploadProgress = 0;
      const context = this.getUIContext().getHostContext();
      if (!context) return;

      const path = context.resourceDir + '/blue.jpg';
      const file = fs.openSync(path, fs.OpenMode.READ_ONLY);

      const chunkBody = this.createChunkRequestBody(file, (progress) => {
        this.uploadProgress = progress;
      });

      await this.executeRequest({
        url: requestUrl,
        method: 'POST',
        body: chunkBody
      });
    } catch (error) {
      this.showError('分块POST失败: ' + JSON.stringify(error));
    }
  }

  /**
   * GZIP响应
   */
  private async handleGzipResponse() {
    if (!this.httpService) return;
    const requestUrl = API.getGzip;
    this.url = requestUrl;
    await this.executeRequest({
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * 重定向
   */
  private async handleRedirect() {
    if (!this.httpService) return;
    const requestUrl = API.redirect;
    this.url = requestUrl;
    await this.executeRequest({
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * 拦截器
   */
  private async handleInterceptor() {
    if (!this.client) return;
    const requestUrl = API.get;
    this.url = requestUrl;

    const clientWithInterceptor = this.client.newBuilder()
      .addInterceptor(new CustomInterceptor())
      .build();

    const tempService = new HttpService(clientWithInterceptor);
    await this.executeRequestWithService(tempService, {
      url: API.get,
      method: 'GET'
    });
  }

  /**
   * Network拦截器
   */
  private async handleNetworkInterceptor() {
    if (!this.client) return;
    const requestUrl = API.get;
    this.url = requestUrl;

    const clientWithInterceptor = this.client.newBuilder()
      .addNetworkInterceptor(new NetworkInterceptor())
      .build();

    const tempService = new HttpService(clientWithInterceptor);
    await this.executeRequestWithService(tempService, {
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * 自定义DNS
   */
  private async handleCustomDNS() {
    if (!this.client) return;
    const requestUrl = 'http://www.self.com:4000/tpc/get';
    this.url = requestUrl;

    const clientWithDNS = this.client.newBuilder()
      .dns(this.dns)
      .build();

    const tempService = new HttpService(clientWithDNS);
    const headers = new Map<string, string>();
    headers.set('Host', `${DEMO_CONFIG.server.ip}:${DEMO_CONFIG.server.httpPort}`);

    await this.executeRequestWithService(tempService, {
      url: requestUrl,
      method: 'GET',
      headers: headers
    });
  }

  /**
   * CookieJar
   */
  private async handleCookieJar() {
    if (!this.client) return;
    const requestUrl = API.get;
    this.url = requestUrl;

    const clientWithCookie = this.client.newBuilder()
      .cookieJar(this.cookieJar)
      .build();

    const tempService = new HttpService(clientWithCookie);
    await this.executeRequestWithService(tempService, {
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * Basic Auth
   */
  private async handleBasicAuth() {
    if (!this.client) return;
    const requestUrl = 'http://httpbin.org/basic-auth/username/password';
    this.url = requestUrl;

    const clientWithAuth = this.client.newBuilder()
      .authenticator(new BasicAuthAuthenticator())
      .build();

    const tempService = new HttpService(clientWithAuth);
    await this.executeRequestWithService(tempService, {
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * Bearer Auth
   */
  private async handleBearerAuth() {
    if (!this.client) return;
    const requestUrl = 'http://httpbin.org/bearer';
    this.url = requestUrl;

    const clientWithAuth = this.client.newBuilder()
      .authenticator(new BearerAuthAuthenticator())
      .build();

    const tempService = new HttpService(clientWithAuth);
    await this.executeRequestWithService(tempService, {
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * Cache
   */
  private async handleCache() {
    if (!this.client) return;
    const requestUrl = 'http://httpbin.org/cache/60';
    this.url = requestUrl;

    const context = this.getUIContext().getHostContext();
    if (!context) return;

    const cacheDirectory = context.cacheDir + '/okhttp_cache';
    const cache = new Cache(cacheDirectory, 10 * 1024 * 1024);

    const clientWithCache = this.client.newBuilder()
      .cache(cache)
      .build();

    const tempService = new HttpService(clientWithCache);
    await this.executeRequestWithService(tempService, {
      url: requestUrl,
      method: 'GET'
    });
  }

  // ==================== 辅助方法 ====================

  /**
   * 统一请求执行方法
   */
  private async executeRequest(config: RequestConfig) {
    if (!this.httpService) return;
    await this.executeRequestWithService(this.httpService, config);
  }

  /**
   * 使用指定service执行请求
   */
  private async executeRequestWithService(service: HttpService, config: RequestConfig) {
    // 先设置 loading 状态
    this.isLoading = true;
    this.result = undefined;
    
    // 使用微任务确保 UI 先渲染 loading 状态
    await new Promise<void>(resolve => setTimeout(resolve, 0));

    try {
      const startTime = Date.now();
      console.info(`开始时间 ${startTime}`);
      
      this.result = await service.executeRequest(config);
      
      const endTime = Date.now();
      console.info(`结束时间 ${endTime}`);
      console.info(`实际耗时 ${endTime - startTime}ms`);
    } catch (error) {
      console.error('Request execution failed:', error);
      this.result = {
        url: config.url,
        isSuccessful: false,
        timeout: '0ms',
        code: 'ERROR',
        message: 'Request failed',
        headers: '',
        body: '',
        bodySize: 0,
        requestURL: config.url,
        requestHeader: '',
        error: JSON.stringify(error)
      };
    } finally {
      this.isLoading = false;
      this.uploadProgress = 0;
    }
  }

  /**
   * 显示错误
   */
  private showError(message: string) {
    this.result = {
      url: this.url,
      isSuccessful: false,
      timeout: '0ms',
      code: 'ERROR',
      message: message,
      headers: '',
      body: '',
      bodySize: 0,
      requestURL: this.url,
      requestHeader: '',
      error: message
    };
  }

  /**
   * 创建自定义RequestBody（带进度）
   */
  private createCustomRequestBody(
    file: fs.File,
    contentType: MediaType | null = null,
    onProgress?: (progress: number) => void
  ): RequestBody {
    class CustomBody extends RequestBody {
      private fileSize: number;
      private onProgress?: (progress: number) => void;

      constructor(f: fs.File, ct: MediaType | null, op?: (progress: number) => void) {
        super();
        this.fileSize = fs.statSync(f.fd).size;
        this.onProgress = op;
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
        let totalLength: number = 0;
        const stream: fs.Stream = fs.fdopenStreamSync(file.fd, 'r');

        try {
          while (totalLength < size) {
            const readSize: number = stream.readSync(arrayBuffer);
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
          console.error('Read file failed:', JSON.stringify(err));
        } finally {
          stream.closeSync();
        }
      }
    }

    return new CustomBody(file, contentType, onProgress);
  }

  /**
   * 创建分块RequestBody
   */
  private createChunkRequestBody(file: fs.File, onProgress?: (progress: number) => void): RequestBody {
    class ChunkBody extends RequestBody {
      private fileSize: number;
      private onProgress?: (progress: number) => void;

      constructor(f: fs.File, op?: (progress: number) => void) {
        super();
        this.fileSize = fs.statSync(f.fd).size;
        this.onProgress = op;
      }

      override contentType() {
        return MediaType.toMediaType('application/octet-stream');
      }

      override contentLength() {
        return this.fileSize;
      }

      override async writeTo(sink: Sink) {
        const size = this.contentLength();
        const chunkSize = 1024; // 1KB per chunk
        const arrayBuffer = new ArrayBuffer(chunkSize);
        let totalLength: number = 0;
        const stream: fs.Stream = fs.fdopenStreamSync(file.fd, 'r');

        try {
          while (totalLength < size) {
            const readSize: number = stream.readSync(arrayBuffer);
            if (readSize <= 0) break;

            totalLength += readSize;
            await sink.write(new Uint8Array(arrayBuffer.slice(0, readSize)), readSize);
            await sink.flush();
            
            // 更新上传进度
            if (this.onProgress && this.fileSize > 0) {
              const progress = Math.floor((totalLength / this.fileSize) * 100);
              this.onProgress(progress);
            }
          }
        } catch (err) {
          console.error('Chunk read failed:', JSON.stringify(err));
        } finally {
          stream.closeSync();
        }
      }
    }

    return new ChunkBody(file, onProgress);
  }
}

// ==================== 辅助类 ====================

/**
 * 自定义拦截器
 */
export class CustomInterceptor implements Interceptor {
  async intercept(chain: Chain): Promise<Response> {
    const request = chain.request();
    console.info('CustomInterceptor: request = ' + request.toString());

    const startTime = Date.now();
    const response = await chain.proceed(request);
    const stopTime = Date.now();

    return response.newBuilder()
      .header('Duration', (stopTime - startTime).toString() + 'ms')
      .build();
  }
}

/**
 * Network拦截器
 */
export class NetworkInterceptor implements Interceptor {
  async intercept(chain: Chain): Promise<Response> {
    const request = chain.request();
    console.info('NetworkInterceptor: request = ' + request.toString());

    const startTime = Date.now();
    const response = await chain.proceed(request);
    const stopTime = Date.now();

    console.info('NetworkInterceptor: Duration = ' + (stopTime - startTime).toString() + 'ms');
    return response;
  }
}

/**
 * 自定义DNS
 */
export class CustomDNS implements Dns {
  hostMap = new Map<string, connection.NetAddress[]>();

  constructor() {
    this.hostMap.set('www.self.com', [{ address: DEMO_CONFIG.server.ip }]);
  }

  lookup(hostname: string): Promise<connection.NetAddress[]> {
    const ip = this.hostMap.get(hostname);
    if (ip) {
      return Promise.resolve(ip);
    }
    return DnsSystem.SYSTEM.lookup(hostname);
  }
}

/**
 * CookieJar实现
 */
class MyCookieJar implements CookieJar {
  private cookieStore: HashMap<string, List<Cookie>> = new HashMap();

  saveFromResponse(url: HttpUrl, cookies: List<Cookie>): void {
    this.cookieStore.set(url.host, cookies);
  }

  loadForRequest(url: HttpUrl): List<Cookie> {
    return this.cookieStore.get(url.host);
  }
}

/**
 * Basic Auth 认证器
 */
class BasicAuthAuthenticator implements Authenticator {
  authenticate(route: Route | null, response: Response): Request | null {
    if (response.request.header('Authorization') !== null) {
      return null;
    }

    const credential: string = Credentials.basic('username', 'password');
    return response.request.newBuilder()
      .header('Authorization', credential)
      .build();
  }
}

/**
 * Bearer Auth 认证器
 */
class BearerAuthAuthenticator implements Authenticator {
  authenticate(route: Route | null, response: Response): Request | null {
    if (response.request.header('Authorization') !== null) {
      return null;
    }

    const token = 'token';
    return response.request.newBuilder()
      .header('Authorization', `Bearer ${token}`)
      .build();
  }
}
