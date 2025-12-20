
import { RequestBody } from '@harmony-lib/okhttp';
import { MediaType } from '@harmony-lib/okhttp/src/main/ets/MediaType';
import { DEMO_CONFIG, API, buildHttpsUrl } from '../../common/Common';
import { 
  ProxyService, 
  ProxyProtocol, 
  ProxyRequestResult 
} from './common/ProxyService';
import {
  ProxyRequestButton,
  ProxyResponseDisplay,
  ProxyUrlInput,
  ProxySectionTitle
} from './common/ProxyUIComponents';

@Entry
@Component
struct ProxyHttps {
  private proxyService: ProxyService | undefined = undefined;
  private proxyServiceAuth: ProxyService | undefined = undefined;

  @State url: string = '';
  @State result: ProxyRequestResult | undefined = undefined;
  @State isLoading: boolean = false;
  @State activeTab: number = 0;

  aboutToAppear() {
    const context = this.getUIContext().getHostContext();
    
    // 初始化无认证 HTTPS 代理服务
    this.proxyService = new ProxyService({
      protocol: ProxyProtocol.HTTPS,
      useAuth: false
    }, context);

    // 初始化需认证 HTTPS 代理服务
    this.proxyServiceAuth = new ProxyService({
      protocol: ProxyProtocol.HTTPS,
      useAuth: true,
      username: DEMO_CONFIG.proxy.httpUsername,
      password: DEMO_CONFIG.proxy.httpPassword
    }, context);
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('HTTPS 代理测试')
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
          // URL 输入
          ProxyUrlInput({ url: $url })
            .margin({ top: 16, left: 16, right: 16 })

          // 标签页
          Tabs({ index: this.activeTab }) {
            TabContent() {
              this.NoAuthProxyTab()
            }.tabBar('无认证代理 (8080)')

            TabContent() {
              this.AuthProxyTab()
            }.tabBar('需认证代理 (8081)')
          }
          .width('100%')
          .height(300)
          .barMode(BarMode.Fixed)
          .onChange((index: number) => {
            this.activeTab = index;
          })

          // 响应显示
          ProxyResponseDisplay({
            result: this.result,
            isLoading: this.isLoading
          })
            .margin({ left: 16, right: 16, bottom: 16 })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor('#F5F5F5')
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 无认证代理标签页
   */
  @Builder
  NoAuthProxyTab() {
    Column({ space: 12 }) {
      ProxySectionTitle({
        title: '无认证 HTTPS 代理',
        icon: '🔓'
      })

      Text(`代理地址: ${DEMO_CONFIG.server.ip}:${DEMO_CONFIG.server.noAuthProxyPort}`)
        .fontSize(12)
        .fontColor('#666666')
        .width('100%')

      ProxyRequestButton({
        title: 'HTTPS GET 请求',
        description: '通过代理访问 httpbin.org (HTTPS)',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleNoAuthGet()
      })

      ProxyRequestButton({
        title: 'HTTPS POST 请求',
        description: '通过代理发送 HTTPS 数据',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleNoAuthPost()
      })
    }
    .width('100%')
    .padding(16)
    .alignItems(HorizontalAlign.Start)
  }

  /**
   * 需认证代理标签页
   */
  @Builder
  AuthProxyTab() {
    Column({ space: 12 }) {
      ProxySectionTitle({
        title: '需认证 HTTPS 代理',
        icon: '🔐'
      })

      Text(`代理地址: ${DEMO_CONFIG.server.ip}:${DEMO_CONFIG.server.hasAuthProxyPort} 认证信息: ${DEMO_CONFIG.proxy.httpUsername} / ${DEMO_CONFIG.proxy.httpPassword}`)
        .fontSize(12)
        .fontColor('#666666')
        .width('100%')

      ProxyRequestButton({
        title: 'HTTPS GET (需认证)',
        description: '通过认证代理访问 HTTPS',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleAuthGet()
      })

      ProxyRequestButton({
        title: 'HTTPS POST (需认证)',
        description: '通过认证代理发送 HTTPS 数据',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleAuthPost()
      })
    }
    .width('100%')
    .padding(16)
    .alignItems(HorizontalAlign.Start)
  }

  // ==================== 请求处理方法 ====================

  /**
   * 无认证 HTTPS GET 请求
   */
  private async handleNoAuthGet() {
    if (!this.proxyService) return;
    const url = 'https://httpbin.org/ip';
    this.url = url;
    await this.executeRequest(this.proxyService, url, 'GET');
  }

  /**
   * 无认证 HTTPS POST 请求
   */
  private async handleNoAuthPost() {
    if (!this.proxyService) return;
    const url = buildHttpsUrl(DEMO_CONFIG.endpoints.basic.post);
    this.url = url;
    
    const jsonData: ESObject = {
      proxy: 'https-no-auth',
      port: DEMO_CONFIG.server.noAuthProxyPort,
      timestamp: Date.now()
    };
    const json = JSON.stringify(jsonData);
    const mediaType = MediaType.toMediaType("application/json; charset=utf-8");
    const body = RequestBody.StringToRequestBody(json, mediaType);
    
    await this.executeRequest(this.proxyService, url, 'POST', body);
  }

  /**
   * 需认证 HTTPS GET 请求
   */
  private async handleAuthGet() {
    if (!this.proxyServiceAuth) return;
    const url = 'https://httpbin.org/ip';
    this.url = url;
    await this.executeRequest(this.proxyServiceAuth, url, 'GET');
  }

  /**
   * 需认证 HTTPS POST 请求
   */
  private async handleAuthPost() {
    if (!this.proxyServiceAuth) return;
    const url = buildHttpsUrl(DEMO_CONFIG.endpoints.basic.post);
    this.url = url;
    
    const jsonData: ESObject = {
      proxy: 'https-with-auth',
      port: DEMO_CONFIG.server.hasAuthProxyPort,
      username: DEMO_CONFIG.proxy.httpUsername,
      timestamp: Date.now()
    };
    const json = JSON.stringify(jsonData);
    const mediaType = MediaType.toMediaType("application/json; charset=utf-8");
    const body = RequestBody.StringToRequestBody(json, mediaType);
    
    await this.executeRequest(this.proxyServiceAuth, url, 'POST', body);
  }

  // ==================== 辅助方法 ====================

  /**
   * 统一请求执行方法
   */
  private async executeRequest(
    service: ProxyService,
    url: string,
    method: 'GET' | 'POST',
    body?: RequestBody
  ) {
    this.isLoading = true;
    this.result = undefined;
    
    await new Promise<void>(resolve => setTimeout(resolve, 0));

    try {
      this.result = await service.executeRequest(url, method, body);
    } catch (error) {
      console.error('Request execution failed:', error);
      this.result = {
        url: url,
        isSuccessful: false,
        timeout: '0ms',
        code: 'ERROR',
        message: 'Request failed',
        headers: '',
        bodySize: 0,
        body: '',
        error: JSON.stringify(error)
      };
    } finally {
      this.isLoading = false;
    }
  }
}
