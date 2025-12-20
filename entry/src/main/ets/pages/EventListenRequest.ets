
import {
  OkHttpClient,
  Request,
  Response,
  EventListener,
  Call,
  HttpUrl,
  Protocol,
  Connection,
  Proxy,
  SocketAddress,
  TimeUnit,
  ConnectionPool,
  Dispatcher,
  Headers,
  RequestBody,
  MediaType
} from '@harmony-lib/okhttp';
import { List, util } from '@kit.ArkTS';
import { connection } from '@kit.NetworkKit';
import { API } from '../common/Common';
import {
  RequestButton,
  ResponseDisplay,
  UrlInput,
  SectionTitle,
  InfoCard
} from './Request/common/HttpUIComponents';
import { RequestResult } from './Request/common/HttpService';

/**
 * EventListener 事件项
 */
interface EventItem {
  timestamp: number;
  eventName: string;
  details: string;
  type: 'start' | 'end' | 'failed' | 'info';
}

/**
 * 自定义 EventListener 实现
 * 记录所有事件的详细信息和时间戳
 */
class LoggingEventListener extends EventListener {
  private events: EventItem[] = [];
  private startTime: number = 0;
  private onEventUpdate: (events: EventItem[]) => void;

  constructor(onEventUpdate: (events: EventItem[]) => void) {
    super();
    this.onEventUpdate = onEventUpdate;
  }

  private addEvent(eventName: string, details: string, type: 'start' | 'end' | 'failed' | 'info') {
    const timestamp = Date.now() - this.startTime;
    this.events.push({ timestamp, eventName, details, type });
    this.onEventUpdate([...this.events]);
  }

  callStart(call: Call): void {
    this.startTime = Date.now();
    this.addEvent('callStart', `请求开始: ${call.request().url.toString()}`, 'start');
  }

  proxySelectStart(call: Call, url: HttpUrl): void {
    this.addEvent('proxySelectStart', `代理选择开始: ${url.toString()}`, 'start');
  }

  proxySelectEnd(call: Call, url: HttpUrl, proxies: List<Proxy>): void {
    this.addEvent('proxySelectEnd', `代理选择完成: ${proxies.length} 个代理`, 'end');
  }

  dnsStart(call: Call, domainName: string): void {
    this.addEvent('dnsStart', `DNS 查询开始: ${domainName}`, 'start');
  }

  dnsEnd(call: Call, domainName: string, inetAddressList: connection.NetAddress[]): void {
    const addresses = inetAddressList.map(addr => addr.address).join(', ');
    this.addEvent('dnsEnd', `DNS 查询完成: ${domainName} → [${addresses}]`, 'end');
  }

  connectStart(call: Call, inetSocketAddress: SocketAddress, proxy: Proxy): void {
    this.addEvent('connectStart', `连接开始: ${inetSocketAddress.address}:${inetSocketAddress.port}`, 'start');
  }

  secureConnectStart(call: Call): void {
    this.addEvent('secureConnectStart', 'TLS 握手开始', 'start');
  }

  secureConnectEnd(call: Call, handshake?: Record<string, string>): void {
    const protocol = handshake?.tlsVersion || '未知';
    this.addEvent('secureConnectEnd', `TLS 握手完成: ${protocol}`, 'end');
  }

  connectEnd(call: Call, inetSocketAddress: SocketAddress, proxy: Proxy, protocol?: Protocol): void {
    const proto = protocol ? protocol.toString() : '未知';
    this.addEvent('connectEnd', `连接完成: ${proto}`, 'end');
  }

  connectFailed(call: Call, inetSocketAddress: SocketAddress, proxy: Proxy, protocol: Protocol | null, ioe: Error): void {
    this.addEvent('connectFailed', `连接失败: ${ioe.message}`, 'failed');
  }

  connectionAcquired(call: Call, connection: Connection): void {
    this.addEvent('connectionAcquired', `获取连接: ${connection.protocol()}`, 'info');
  }

  connectionReleased(call: Call, connection: Connection): void {
    this.addEvent('connectionReleased', `释放连接: ${connection.protocol()}`, 'info');
  }

  requestHeadersStart(call: Call): void {
    this.addEvent('requestHeadersStart', '请求头发送开始', 'start');
  }

  requestHeadersEnd(call: Call, request: Request): void {
    const method = request.method;
    this.addEvent('requestHeadersEnd', `请求头发送完成: ${method}`, 'end');
  }

  requestBodyStart(call: Call): void {
    this.addEvent('requestBodyStart', '请求体发送开始', 'start');
  }

  requestBodyEnd(call: Call, byteCount: number): void {
    this.addEvent('requestBodyEnd', `请求体发送完成: ${this.formatBytes(byteCount)}`, 'end');
  }

  requestFailed(call: Call, ioe: Error): void {
    this.addEvent('requestFailed', `请求失败: ${ioe.message}`, 'failed');
  }

  responseHeadersStart(call: Call): void {
    this.addEvent('responseHeadersStart', '响应头接收开始', 'start');
  }

  responseHeadersEnd(call: Call, response: Response): void {
    this.addEvent('responseHeadersEnd', `响应头接收完成: ${response.code} ${response.message}`, 'end');
  }

  responseBodyStart(call: Call): void {
    this.addEvent('responseBodyStart', '响应体接收开始', 'start');
  }

  responseBodyEnd(call: Call, byteCount: number): void {
    this.addEvent('responseBodyEnd', `响应体接收完成: ${this.formatBytes(byteCount)}`, 'end');
  }

  responseFailed(call: Call, ioe: Error): void {
    this.addEvent('responseFailed', `响应失败: ${ioe.message}`, 'failed');
  }

  callEnd(call: Call): void {
    this.addEvent('callEnd', '请求完全结束', 'end');
  }

  callFailed(call: Call, ioe: Error): void {
    this.addEvent('callFailed', `请求失败: ${ioe.message}`, 'failed');
  }

  canceled(call: Call): void {
    this.addEvent('canceled', '请求被取消', 'info');
  }

  cacheHit(call: Call, response: Response): void {
    this.addEvent('cacheHit', `缓存命中: ${response.code}`, 'info');
  }

  cacheMiss(call: Call): void {
    this.addEvent('cacheMiss', '缓存未命中', 'info');
  }

  cacheConditionalHit(call: Call, cachedResponse: Response): void {
    this.addEvent('cacheConditionalHit', `条件缓存命中: ${cachedResponse.code}`, 'info');
  }

  private formatBytes(bytes: number): string {
    if (bytes === 0) return '0 B';
    const k = 1024;
    const sizes = ['B', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return `${(bytes / Math.pow(k, i)).toFixed(2)} ${sizes[i]}`;
  }

  getEvents(): EventItem[] {
    return this.events;
  }

  clear(): void {
    this.events = [];
    this.startTime = 0;
  }
}

@Entry
@Component
export struct EventListenRequest {
  private client: OkHttpClient | undefined = undefined;
  private eventListener: LoggingEventListener | undefined = undefined;

  @State url: string = API.get;
  @State events: EventItem[] = [];
  @State result: RequestResult | undefined = undefined;
  @State isLoading: boolean = false;
  @State totalDuration: number = 0;
  @State showTimeline: boolean = true;

  aboutToAppear() {
    // 初始化 EventListener（会在每次请求时重新创建）
    this.initClient();
  }

  private initClient() {
    // 创建新的 EventListener
    this.eventListener = new LoggingEventListener((events: EventItem[]) => {
      this.events = events;
    });

    // 配置连接池和调度器
    const dispatcher = new Dispatcher();
    dispatcher.setMaxRequestsPerHost = 20;
    dispatcher.setMaxRequest = 64;

    // 创建客户端并设置 EventListener
    this.client = new OkHttpClient.Builder()
      .dispatcher(dispatcher)
      .connectionPool(new ConnectionPool(20, 5, TimeUnit.MINUTES))
      .connectTimeout(15000, TimeUnit.MILLISECONDS)
      .readTimeout(15000, TimeUnit.MILLISECONDS)
      .writeTimeout(15000, TimeUnit.MILLISECONDS)
      .eventListener(this.eventListener)
      .build();
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('EventListener 监听演示')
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
          UrlInput({ url: $url, placeholder: API.get, label: '请求地址' })

          // 请求按钮
          Row({ space: 12 }) {
            RequestButton({
              label: 'GET 请求',
              isLoading: this.isLoading,
              onClickFunction: (): Promise<void> => this.handleRequest('GET')
            })
              .borderRadius(8)
              .layoutWeight(1)

            RequestButton({
              label: 'POST 请求',
              isLoading: this.isLoading,
              onClickFunction: (): Promise<void> => this.handleRequest('POST')
            })
              .borderRadius(8)
              .layoutWeight(1)
          }
          .width('100%')

          Row({ space: 12 }) {
            Button('清空事件')
              .fontSize(14)
              .height(40)
              .backgroundColor('#FF4D4F')
              .borderRadius(8)
              .layoutWeight(1)
              .onClick(() => {
                this.events = [];
                this.eventListener?.clear();
                this.result = undefined;
              })

            Button(this.showTimeline ? '隐藏时间线' : '显示时间线')
              .fontSize(14)
              .height(40)
              .backgroundColor('#52C41A')
              .borderRadius(8)
              .layoutWeight(1)
              .onClick(() => {
                this.showTimeline = !this.showTimeline;
              })
          }
          .width('100%')

          // 事件统计
          if (this.events.length > 0) {
            this.EventStatistics()
          }

          // 事件时间线
          if (this.showTimeline && this.events.length > 0) {
            SectionTitle({ title: `事件时间线 (${this.events.length} 个事件)` })
            this.EventTimeline()
          }

          // 响应结果
          if (this.result) {
            SectionTitle({ title: '响应结果' })
            ResponseDisplay({ result: this.result })
          }

          // 空状态
          if (this.events.length === 0 && !this.isLoading) {
            Column({ space: 16 }) {
              Text('📊')
                .fontSize(60)
              Text('发起请求以查看 EventListener 事件')
                .fontSize(14)
                .fontColor('#999999')
            }
            .width('100%')
            .height(200)
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  /**
   * 事件统计组件
   */
  @Builder
  EventStatistics() {
    Column({ space: 12 }) {
      Text('📈 事件统计')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .width('100%')

      Grid() {
        GridItem() {
          InfoCard({
            title: '总事件数',
            value: `${this.events.length}`,
            valueColor: '#1890FF'
          })
        }
        GridItem() {
          InfoCard({
            title: '总耗时',
            value: this.totalDuration > 0 ? `${this.totalDuration}ms` : '-',
            valueColor: '#52C41A'
          })
        }
        GridItem() {
          InfoCard({
            title: '开始事件',
            value: `${this.events.filter(e => e.type === 'start').length}`,
            valueColor: '#722ED1'
          })
        }
        GridItem() {
          InfoCard({
            title: '完成事件',
            value: `${this.events.filter(e => e.type === 'end').length}`,
            valueColor: '#13C2C2'
          })
        }
        GridItem() {
          InfoCard({
            title: '失败事件',
            value: `${this.events.filter(e => e.type === 'failed').length}`,
            valueColor: '#FF4D4F'
          })
        }
        GridItem() {
          InfoCard({
            title: '信息事件',
            value: `${this.events.filter(e => e.type === 'info').length}`,
            valueColor: '#FA8C16'
          })
        }
      }
      .columnsTemplate('1fr 1fr')
      .rowsGap(12)
      .columnsGap(12)
      .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  /**
   * 事件时间线组件
   */
  @Builder
  EventTimeline() {
    Column({ space: 0 }) {
      ForEach(this.events, (event: EventItem, index: number) => {
        this.EventItem(event, index)
      }, (event: EventItem, index: number) => `${index}-${event.timestamp}`)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(12)
  }

  /**
   * 单个事件项组件
   */
  @Builder
  EventItem(event: EventItem, index: number) {
    Row({ space: 12 }) {
      // 时间轴指示器
      Column({ space: 0 }) {
        // 圆点
        Circle({ width: 12, height: 12 })
          .fill(this.getEventColor(event.type))
          .stroke(Color.White)
          .strokeWidth(2)

        // 连接线（最后一个事件不显示）
        if (index < this.events.length - 1) {
          Line()
            .width(2)
            .height(40)
            .stroke('#E8E8E8')
            .strokeWidth(2)
            .strokeDashArray([4, 4])
        }
      }
      .width(12)
      .alignItems(HorizontalAlign.Center)

      // 事件内容
      Column({ space: 4 }) {
        Row({ space: 8 }) {
          Text(event.eventName)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .layoutWeight(1)

          Text(`+${event.timestamp}ms`)
            .fontSize(11)
            .fontColor('#999999')
            .fontFamily('monospace')
            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
            .backgroundColor('#F5F5F5')
            .borderRadius(4)
        }
        .width('100%')

        Text(event.details)
          .fontSize(12)
          .fontColor('#666666')
          .width('100%')
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        // 事件类型标签
        Row() {
          Text(this.getEventTypeLabel(event.type))
            .fontSize(10)
            .fontColor(this.getEventColor(event.type))
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor(this.getEventBackgroundColor(event.type))
            .borderRadius(3)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .padding({ top: 4, bottom: 16 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  private getEventColor(type: 'start' | 'end' | 'failed' | 'info'): string {
    switch (type) {
      case 'start':
        return '#1890FF';
      case 'end':
        return '#52C41A';
      case 'failed':
        return '#FF4D4F';
      case 'info':
        return '#FA8C16';
      default:
        return '#999999';
    }
  }

  private getEventBackgroundColor(type: 'start' | 'end' | 'failed' | 'info'): string {
    switch (type) {
      case 'start':
        return '#E6F7FF';
      case 'end':
        return '#F6FFED';
      case 'failed':
        return '#FFF1F0';
      case 'info':
        return '#FFF7E6';
      default:
        return '#F5F5F5';
    }
  }

  private getEventTypeLabel(type: 'start' | 'end' | 'failed' | 'info'): string {
    switch (type) {
      case 'start':
        return '开始';
      case 'end':
        return '完成';
      case 'failed':
        return '失败';
      case 'info':
        return '信息';
      default:
        return '未知';
    }
  }

  /**
   * 处理 HTTP 请求
   */
  private async handleRequest(method: string): Promise<void> {
    if (!this.url) {
      return;
    }

    this.isLoading = true;
    this.events = [];
    this.eventListener?.clear();
    this.result = undefined;
    this.totalDuration = 0;

    // 重新初始化客户端以绑定新的 EventListener
    this.initClient();

    const startTime = Date.now();

    try {
      let requestBuilder = new Request.Builder().url(this.url);
      if (method === 'POST') {
        requestBuilder = new Request.Builder().url(API.post);
        requestBuilder.post(RequestBody.StringToRequestBody('{ "message": "EventListener test" }', MediaType.toMediaType('application/json')))
      } else {
        requestBuilder.get();
      }

      const request = requestBuilder.build();
      const response = await this.client!.newCall(request).execute();
      let body = '';
      if (response.body) {
        body = await response.body.toString();
      }
      const endTime = Date.now();
      const duration = endTime - startTime;

      this.totalDuration = duration;

      this.result = {
        url: this.url,
        isSuccessful: response.isSuccessful,
        code: `${response.code}`,
        message: response.message || 'OK',
        timeout: `${duration}ms`,
        bodySize: body ? new util.TextEncoder().encodeInto(body).length : 0,
        body: body,
        requestURL: this.url,
        requestHeader: this.formatHeaders(request.headers),
        headers: this.formatHeaders(response.headers),
        error: undefined
      };

      response.close();
    } catch (error) {
      const endTime = Date.now();
      const duration = endTime - startTime;
      this.totalDuration = duration;
      
      const err = error as Error;

      this.result = {
        url: this.url,
        isSuccessful: false,
        code: 'ERROR',
        message: 'Request Failed',
        timeout: `${duration}ms`,
        bodySize: 0,
        body: '',
        requestURL: this.url,
        requestHeader: '',
        headers: '',
        error: err.message || String(error)
      };
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 格式化响应头
   */
  private formatHeaders(headers: Headers | undefined): string {
    if (!headers) return '';
    const headerLines: string[] = [];
    const names = headers.names();
    for (const name of names) {
      const values = headers.values(name);
      for (let j = 0; j < values.length; j++) {
        headerLines.push(`${name}: ${values[j]}`);
      }
    }
    return headerLines.join('\n');
  }
}
