
import { Chain, Dns, DnsSystem, Interceptor, OkHttpClient,
  Request, Response
} from '@harmony-lib/okhttp';
import { connection } from '@kit.NetworkKit';
import { API, DEMO_CONFIG } from '../common/Common';

@Entry
@Component
struct CancelRequest {
  scroller: Scroller = new Scroller()
  @State url: string = '请求的url'
  @State isSuc: string = '请求是否成功'
  @State timeout: string = '请求耗时'
  @State code: string = '响应状态码'
  @State message: string = '响应message';
  @State headers: string = '响应头';
  @State body: string = '响应体';
  @State bodySize: number = 0;
  @State error: string = 'null'
  @State requestHeader: string = ''
  @State requestURL: string = ''
  client: OkHttpClient = new OkHttpClient.Builder().build();

  build() {
    Column() {
      // 顶部标题栏
      Row({ space: 12 }) {
        Button('‹')
          .fontSize(24)
          .fontColor(Color.White)
          .backgroundColor(Color.Transparent)
          .width(40)
          .height(40)
          .onClick(() => {
            this.getUIContext().getRouter().back()
          })
        
        Text('🚫 Cancel Request 测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#FF9800')
      .padding({ left: 12, right: 20 })
      .justifyContent(FlexAlign.Start)

      Scroll(this.scroller) {
        Column({ space: 16 }) {
          // 操作按钮区域
          Column({ space: 12 }) {
            Button('🚫 取消请求测试')
              .width('90%')
              .height(56)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .backgroundColor('#FF5722')
              .borderRadius(12)
              .onClick(async (event: ClickEvent) => {
                let request: Request = new Request.Builder()
                  .get()
                  .tag('cancelRequest')
                  .url(API.get)
                  .build();
                let date1 = Date.now()
                let call = this.client.newCall(request)
                call.execute().then(async (response: Response) => {
                  let date2 = Date.now()
                  this.url = API.get
                  this.isSuc = response.isSuccessful ? '成功' : '失败'
                  this.timeout = (date2 - date1).toString() + 'ms'
                  this.code = response.code.toString()
                  this.message = response.message
                  this.headers = response.headers.toString()
                  this.bodySize = response.body?.contentLength() ?? 0
                  this.body = await response.body?.toString() ?? ''
                  this.requestURL = response.request.url.toString()
                  this.requestHeader = response.request.headers.toString()
                }).catch((e: Error)=>{
                  this.error = JSON.stringify(e.message)
                })
                call.cancel()
              })

            Button('🗑️ 清空信息')
              .width('90%')
              .height(48)
              .fontSize(14)
              .backgroundColor('#9E9E9E')
              .borderRadius(12)
              .onClick(() => {
                this.url = '';
                this.isSuc = '';
                this.timeout = '';
                this.code = '';
                this.message = '';
                this.headers = '';
                this.body = '';
                this.bodySize = 0;
                this.error = '';
                this.requestURL = '';
                this.requestHeader = '';
              })
          }
          .width('100%')
          .padding(16)
          .alignItems(HorizontalAlign.Center)

          // 结果显示区域
          if (this.url || this.error) {
            Column({ space: 12 }) {
              // 成功状态
              Row({ space: 8 }) {
                Text(this.isSuc === '成功' ? '✅' : '❌')
                  .fontSize(20)
                Text(this.isSuc ? `请求${this.isSuc}` : '等待请求')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.isSuc === '成功' ? '#4CAF50' : '#F44336')
                
                Blank()
                
                if (this.timeout) {
                  Text(this.timeout)
                    .fontSize(12)
                    .fontColor('#666666')
                    .backgroundColor('#F5F5F5')
                    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                    .borderRadius(4)
                }
              }
              .width('100%')
              .padding(16)
              .backgroundColor(Color.White)
              .borderRadius(12)

              // URL 信息
              if (this.url) {
                this.InfoCard('Request URL', this.url)
              }

              // 状态码和消息
              if (this.code) {
                Row({ space: 12 }) {
                  this.InfoCard('状态码', this.code, 120)
                  this.InfoCard('消息', this.message)
                }
                .width('100%')
              }

              // Body 大小
              if (this.bodySize > 0) {
                this.InfoCard('Body 大小', `${this.bodySize} bytes`)
              }

              // 响应头
              if (this.headers) {
                this.InfoCard('Response Headers', this.headers, undefined, true)
              }

              // 响应体
              if (this.body) {
                this.InfoCard('Response Body', this.body, undefined, true)
              }

              // 请求 URL
              if (this.requestURL) {
                this.InfoCard('Request URL', this.requestURL)
              }

              // 请求头
              if (this.requestHeader) {
                this.InfoCard('Request Headers', this.requestHeader, undefined, true)
              }

              // 错误信息
              if (this.error && this.error !== 'null') {
                Column({ space: 8 }) {
                  Text('❌ 错误信息')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#F44336')
                  
                  Text(this.error)
                    .fontSize(12)
                    .fontColor('#D32F2F')
                    .padding(12)
                    .backgroundColor('#FFEBEE')
                    .borderRadius(8)
                    .width('100%')
                }
                .width('100%')
                .padding(16)
                .backgroundColor(Color.White)
                .borderRadius(12)
                .alignItems(HorizontalAlign.Start)
              }
            }
            .width('90%')
            .alignItems(HorizontalAlign.Center)
          } else {
            // 空状态
            Column({ space: 12 }) {
              Text('🚫')
                .fontSize(48)
              
              Text('点击按钮测试请求取消功能')
                .fontSize(14)
                .fontColor('#999999')
            }
            .width('100%')
            .padding({ top: 60, bottom: 60 })
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .padding({ bottom: 20 })
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor('#F5F5F5')
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  InfoCard(label: string, value: string, width?: number, isMultiLine: boolean = false) {
    Column({ space: 6 }) {
      Text(label)
        .fontSize(12)
        .fontColor('#999999')
        .fontWeight(FontWeight.Medium)
      
      if (isMultiLine) {
        Scroll() {
          Text(value)
            .fontSize(12)
            .fontColor('#333333')
            .copyOption(CopyOptions.LocalDevice)
        }
        .width('100%')
        .height(100)
        .backgroundColor('#F8F8F8')
        .borderRadius(6)
        .padding(8)
      } else {
        Text(value)
          .fontSize(13)
          .fontColor('#333333')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .copyOption(CopyOptions.LocalDevice)
      }
    }
    .width(width ? width : '100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .alignItems(HorizontalAlign.Start)
  }
}