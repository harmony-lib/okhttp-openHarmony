
import { RequestBody } from '@harmony-lib/okhttp';
import { MediaType } from '@harmony-lib/okhttp/src/main/ets/MediaType';
import { DEMO_CONFIG, buildHttpsUrl } from '../../common/Common';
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
struct ProxySocksHttps {
  private proxyService: ProxyService | undefined = undefined;
  private proxyServiceAuth: ProxyService | undefined = undefined;

  @State url: string = '';
  @State result: ProxyRequestResult | undefined = undefined;
  @State isLoading: boolean = false;
  @State activeTab: number = 0;

  aboutToAppear() {
    const context = this.getUIContext().getHostContext();
    
    // 初始化无认证 SOCKS5 代理服务 (用于 HTTPS)
    this.proxyService = new ProxyService({
      protocol: ProxyProtocol.SOCKS5_HTTPS,
      useAuth: false
    }, context);

    // 初始化需认证 SOCKS5 代理服务 (用于 HTTPS)
    this.proxyServiceAuth = new ProxyService({
      protocol: ProxyProtocol.SOCKS5_HTTPS,
      useAuth: true,
      username: DEMO_CONFIG.proxy.socks5Username,
      password: DEMO_CONFIG.proxy.socks5Password
    }, context);
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('SOCKS5 HTTPS 代理测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#007DFF')
      .padding({ left: 16, right: 16 })
      .justifyContent(FlexAlign.Start)

      Column() {
        // URL 输入
        ProxyUrlInput({ url: $url })
          .margin({ top: 12, left: 16, right: 16 })

        // 标签页区域
        Tabs({ index: this.activeTab }) {
          TabContent() {
            Scroll() {
              this.NoAuthProxyTab()
            }
            .width('100%')
            .height('100%')
          }.tabBar('无认证代理 (1080)')

          TabContent() {
            Scroll() {
              this.AuthProxyTab()
            }
            .width('100%')
            .height('100%')
          }.tabBar('需认证代理 (1081)')
        }
        .width('100%')
        .height(280)
        .barMode(BarMode.Fixed)
        .onChange((index: number) => {
          this.activeTab = index;
        })
        .margin({ top: 8 })

        // 响应显示区域（独立滚动）
        Scroll() {
          ProxyResponseDisplay({
            result: this.result,
            isLoading: this.isLoading
          })
            .margin({ left: 16, right: 16, top: 8, bottom: 12 })
        }
        .layoutWeight(1)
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
    Column({ space: 8 }) {
      ProxySectionTitle({
        title: '无认证 SOCKS5 代理 (HTTPS)',
        icon: '🔓'
      })

      Text(`代理地址: ${DEMO_CONFIG.server.ip}:${DEMO_CONFIG.server.noAuthSocks5ProxyPort}`)
        .fontSize(11)
        .fontColor('#666666')
        .width('100%')

      Text('SOCKS5 支持 HTTPS 隧道，安全传输加密数据')
        .fontSize(10)
        .fontColor('#999999')
        .width('100%')
        .margin({ bottom: 4 })

      ProxyRequestButton({
        title: 'HTTPS GET 请求',
        description: '通过 SOCKS5 代理访问 HTTPS',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleNoAuthGet()
      })

      ProxyRequestButton({
        title: 'HTTPS POST 请求',
        description: '通过 SOCKS5 代理发送 HTTPS 数据',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleNoAuthPost()
      })

      ProxyRequestButton({
        title: 'External HTTPS GET',
        description: '访问 httpbin.org (HTTPS)',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleNoAuthExternal()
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
    Column({ space: 8 }) {
      ProxySectionTitle({
        title: '需认证 SOCKS5 代理 (HTTPS)',
        icon: '🔐'
      })

      Text(`代理地址: ${DEMO_CONFIG.server.ip}:${DEMO_CONFIG.server.hasAuthSocks5ProxyPort}`)
        .fontSize(11)
        .fontColor('#666666')
        .width('100%')

      Text(`认证信息: ${DEMO_CONFIG.proxy.socks5Username} / ${DEMO_CONFIG.proxy.socks5Password}`)
        .fontSize(10)
        .fontColor('#999999')
        .width('100%')
        .margin({ bottom: 4 })

      ProxyRequestButton({
        title: 'HTTPS GET (需认证)',
        description: '通过认证 SOCKS5 代理访问 HTTPS',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleAuthGet()
      })

      ProxyRequestButton({
        title: 'HTTPS POST (需认证)',
        description: '通过认证 SOCKS5 代理发送数据',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleAuthPost()
      })

      ProxyRequestButton({
        title: 'External HTTPS GET (需认证)',
        description: '访问 httpbin.org (HTTPS)',
        isLoading: this.isLoading,
        onClickFunction: (): Promise<void> => this.handleAuthExternal()
      })
    }
    .width('100%')
    .padding(16)
    .alignItems(HorizontalAlign.Start)
  }

  // ==================== 请求处理方法 ====================

  /**
   * 无认证 SOCKS5 HTTPS GET 请求
   */
  private async handleNoAuthGet() {
    if (!this.proxyService) return;
    const url = buildHttpsUrl(DEMO_CONFIG.endpoints.basic.get);
    this.url = url;
    await this.executeRequest(this.proxyService, url, 'GET');
  }

  /**
   * 无认证 SOCKS5 HTTPS POST 请求
   */
  private async handleNoAuthPost() {
    if (!this.proxyService) return;
    const url = buildHttpsUrl(DEMO_CONFIG.endpoints.basic.post);
    this.url = url;
    
    const jsonData: ESObject = {
      proxy: 'socks5-https-no-auth',
      port: DEMO_CONFIG.server.noAuthSocks5ProxyPort,
      timestamp: Date.now()
    };
    const json = JSON.stringify(jsonData);
    const mediaType = MediaType.toMediaType("application/json; charset=utf-8");
    const body = RequestBody.StringToRequestBody(json, mediaType);
    
    await this.executeRequest(this.proxyService, url, 'POST', body);
  }

  /**
   * 无认证外部 HTTPS GET 请求
   */
  private async handleNoAuthExternal() {
    if (!this.proxyService) return;
    const url = 'https://httpbin.org/ip';
    this.url = url;
    await this.executeRequest(this.proxyService, url, 'GET');
  }

  /**
   * 需认证 SOCKS5 HTTPS GET 请求
   */
  private async handleAuthGet() {
    if (!this.proxyServiceAuth) return;
    const url = buildHttpsUrl(DEMO_CONFIG.endpoints.basic.get);
    this.url = url;
    await this.executeRequest(this.proxyServiceAuth, url, 'GET');
  }

  /**
   * 需认证 SOCKS5 HTTPS POST 请求
   */
  private async handleAuthPost() {
    if (!this.proxyServiceAuth) return;
    const url = buildHttpsUrl(DEMO_CONFIG.endpoints.basic.post);
    this.url = url;
    
    const jsonData: ESObject = {
      proxy: 'socks5-https-with-auth',
      port: DEMO_CONFIG.server.hasAuthSocks5ProxyPort,
      username: DEMO_CONFIG.proxy.socks5Username,
      timestamp: Date.now()
    };
    const json = JSON.stringify(jsonData);
    const mediaType = MediaType.toMediaType("application/json; charset=utf-8");
    const body = RequestBody.StringToRequestBody(json, mediaType);
    
    await this.executeRequest(this.proxyServiceAuth, url, 'POST', body);
  }

  /**
   * 需认证外部 HTTPS GET 请求
   */
  private async handleAuthExternal() {
    if (!this.proxyServiceAuth) return;
    const url = 'https://httpbin.org/ip';
    this.url = url;
    await this.executeRequest(this.proxyServiceAuth, url, 'GET');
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
