
import { OkHttpClient, RequestBody } from '@harmony-lib/okhttp';
import { DEMO_CONFIG } from '../../common/Common';
import { buffer } from '@kit.ArkTS';
import { CustomDNS, CustomInterceptor, NetworkInterceptor } from './Request.Http';
import { CertificatePinner } from '@harmony-lib/okhttp/src/main/ets/CertificatePinner';
import { HttpsService, HttpsAuthType, HttpsConfig, RequestConfig } from './common/HttpsService';
import { RequestResult, HttpService } from './common/HttpService';
import {
  RequestButton,
  ResponseDisplay,
  UrlInput,
  SectionTitle,
  EmptyState
} from './common/HttpUIComponents';

@Entry
@Component
struct RequestHttpsOneWay {
  private httpsService: HttpsService | undefined = undefined;
  private dns: CustomDNS = new CustomDNS();

  @State url: string = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.get;
  @State result: RequestResult | undefined = undefined;
  @State isLoading: boolean = false;
  @State activeTab: number = 0;

  aboutToAppear(): void {
    // 加载 CA 证书
    const context = this.getUIContext().getHostContext();
    if (!context) return;
    
    const ca = buffer.from(
      context.resourceManager.getRawFileContentSync(DEMO_CONFIG.certPaths.ca)
    ).toString();

    // 初始化 HTTPS 服务（单向认证）
    const config: HttpsConfig = {
      authType: HttpsAuthType.ONE_WAY,
      ca: ca
    };
    
    this.httpsService = new HttpsService(config);
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('HTTPS 单向认证')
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
          UrlInput({ url: $url, placeholder: DEMO_CONFIG.baseUrls.https, label: '请求地址' })

          // 功能分类标签
          Tabs({ index: $$this.activeTab }) {
            // 基础请求
            TabContent() {
              this.BasicRequestsTab()
            }.tabBar('基础请求')

            // 高级功能
            TabContent() {
              this.AdvancedFeaturesTab()
            }.tabBar('高级功能')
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
            EmptyState({ message: '点击上方按钮发起 HTTPS 请求' })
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
        label: 'POST 请求',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handlePost()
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
        label: '跳过证书校验',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleSkipValidation()
      })

      RequestButton({
        label: '自定义证书校验',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleCustomValidation()
      })

      RequestButton({
        label: '证书锁定',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleCertificatePinning()
      })

      RequestButton({
        label: '自定义DNS',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleCustomDNS()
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
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.get;
    this.url = requestUrl;
    await this.executeRequest({
      url: requestUrl,
      method: 'GET'
    });
  }

  /**
   * POST 请求
   */
  private async handlePost() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.post;
    this.url = requestUrl;
    const jsonData: ESObject = { id: 590 };
    await this.executeRequest({
      url: requestUrl,
      method: 'POST',
      body: HttpService.createJsonBody(jsonData)
    });
  }

  /**
   * PUT 请求
   */
  private async handlePut() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.put;
    this.url = requestUrl;
    const jsonData: ESObject = { id: 590 };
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
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.delete;
    this.url = requestUrl;
    const jsonData: ESObject = { id: 590 };
    await this.executeRequest({
      url: requestUrl,
      method: 'DELETE',
      body: HttpService.createJsonBody(jsonData)
    });
  }

  /**
   * 重定向
   */
  private async handleRedirect() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.redirect;
    this.url = requestUrl;
    
    // 使用跳过证书校验的客户端（因为重定向可能到其他域名）
    const client = this.httpsService.getClientSkipValidation();
    await this.executeRequest({
      url: requestUrl,
      method: 'GET',
      client: client
    });
  }

  /**
   * 拦截器
   */
  private async handleInterceptor() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.get;
    this.url = requestUrl;

    const client = this.httpsService.getClient().newBuilder()
      .addInterceptor(new CustomInterceptor())
      .build();

    await this.executeRequest({
      url: requestUrl,
      method: 'GET',
      client: client
    });
  }

  /**
   * Network拦截器
   */
  private async handleNetworkInterceptor() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.get;
    this.url = requestUrl;

    const client = this.httpsService.getClient().newBuilder()
      .addNetworkInterceptor(new NetworkInterceptor())
      .build();

    await this.executeRequest({
      url: requestUrl,
      method: 'GET',
      client: client
    });
  }

  /**
   * 跳过证书校验
   */
  private async handleSkipValidation() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.get;
    this.url = requestUrl;

    const client = this.httpsService.getClientSkipValidation();
    await this.executeRequest({
      url: requestUrl,
      method: 'GET',
      client: client
    });
  }

  /**
   * 自定义证书校验
   */
  private async handleCustomValidation() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.get;
    this.url = requestUrl;

    const client = this.httpsService.getClientWithCustomValidation();
    await this.executeRequest({
      url: requestUrl,
      method: 'GET',
      client: client
    });
  }

  /**
   * 证书锁定
   */
  private async handleCertificatePinning() {
    if (!this.httpsService) return;
    const requestUrl = DEMO_CONFIG.baseUrls.https + DEMO_CONFIG.endpoints.basic.get;
    this.url = requestUrl;

    const client = this.httpsService.getClientWithCustomValidation().newBuilder()
      .certificatePinner(new CertificatePinner.Builder()
        .add('*.65', [DEMO_CONFIG.httpsPin])
        .build())
      .build();

    await this.executeRequest({
      url: requestUrl,
      method: 'GET',
      client: client
    });
  }

  /**
   * 自定义DNS
   */
  private async handleCustomDNS() {
    if (!this.httpsService) return;
    const requestUrl = 'https://www.self.com:4001/tpc/get';
    this.url = requestUrl;

    const client = this.httpsService.getClient().newBuilder()
      .dns(this.dns)
      .build();

    await this.executeRequest({
      url: requestUrl,
      method: 'GET',
      client: client
    });
  }

  // ==================== 辅助方法 ====================

  /**
   * 统一请求执行方法
   */
  private async executeRequest(config: RequestConfig) {
    if (!this.httpsService) return;

    // 先设置 loading 状态
    this.isLoading = true;
    this.result = undefined;

    // 使用微任务确保 UI 先渲染 loading 状态
    await new Promise<void>(resolve => setTimeout(resolve, 0));

    try {
      this.result = await this.httpsService.executeRequest(config);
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
    }
  }
}
