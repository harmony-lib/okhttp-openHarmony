
import { OkHttpClient, Request, RequestBody, Response, ConnectionPool, TimeUnit, Dispatcher } from '@harmony-lib/okhttp';
import { rcp } from '@kit.RemoteCommunicationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { http } from '@kit.NetworkKit';
import { buffer } from '@kit.ArkTS';
import { API } from '../common/Common';

@Entry
@Component
struct HttpsRequest {
  scroller: Scroller = new Scroller()
  @State timeout: string = '请求耗时'
  @State error: string = 'null'
  @State headers: string = '响应头';
  @State body: string = '响应体';
  @State bodySize: number = 0;
  // 配置连接池和并发限制：支持20个并发请求
  client: OkHttpClient = (() => {
    const dispatcher = new Dispatcher();
    dispatcher.setMaxRequestsPerHost = 20; // 关键：每个主机20个并发
    dispatcher.setMaxRequest = 64; // 总并发数
    return new OkHttpClient.Builder()
      .dispatcher(dispatcher)
      .connectionPool(new ConnectionPool(20, 5, TimeUnit.MINUTES))
      .build();
  })();
  session = rcp.createSession();
  getURL = API.get
  postURL = API.post

  // --- Benchmark helpers: measure first request and pooled 20 requests ---
  async measureFirstRequests() {
    const results: Record<string, number | string> = {};

    // rcp
    try {
      const t1 = Date.now();
      await this.session.get(this.getURL);
      results.rcp = Date.now() - t1;
    } catch (e) {
      results.rcp = 'error:' + JSON.stringify(e);
    }

    // http
    try {
      const httpRequest = http.createHttp();
      const t1 = Date.now();
      await httpRequest.request(this.getURL, {
        method: http.RequestMethod.GET,
        connectTimeout: 60000,
        readTimeout: 60000,
      });
      results.http = Date.now() - t1;
    } catch (e) {
      results.http = 'error:' + JSON.stringify(e);
    }
    // okhttp
    try {
      const req: Request = new Request.Builder().get().url(this.getURL).build();
      const t1 = Date.now();
      const resp = await this.client.newCall(req).execute();
      await resp.body?.toString();
      results.okhttp = Date.now() - t1;
    } catch (e) {
      results.okhttp = 'error:' + JSON.stringify(e);
    }

    return results;
  }

  async measurePool20Requests() {
    const results: Record<string, number | string> = {};
    const warmups = 5;
    const batch = 20;

    // rcp
    try {
      for (let i = 0; i < warmups; i++) await this.session.get(this.getURL);
      const t1 = Date.now();
      for (let i = 0; i < 20; i++) await this.session.get(this.getURL);
      results.rcp = Date.now() - t1;
    } catch (e) {
      results.rcp = 'error:' + JSON.stringify(e);
    }

    // http
    try {
      const httpRequest = http.createHttp();
      for (let i = 0; i < warmups; i++) await httpRequest.request(this.getURL, { method: http.RequestMethod.GET });
      const t1 = Date.now();
      for (let i = 0; i < 20; i++) await httpRequest.request(this.getURL, { method: http.RequestMethod.GET });
      results.http = Date.now() - t1;
    } catch (e) {
      results.http = 'error:' + JSON.stringify(e);
    }

    // okhttp
    try {
      const makeOkReq = () => new Request.Builder().get().url(this.getURL).build();
      for (let i = 0; i < warmups; i++) {
        const r = await this.client.newCall(makeOkReq()).execute();
        r.code
        await r.body?.toString();
      }
      const t1 = Date.now();
      for (let i = 0; i < 20; i++) {
        const r = await this.client.newCall(makeOkReq()).execute();
        r.code
        await r.body?.toString();
      }
      results.okhttp = Date.now() - t1;
    } catch (e) {
      results.okhttp = 'error:' + JSON.stringify(e) + e.message;
    }

    return results;
  }

  // --- POST benchmarks (first request and pooled 20 requests) ---
  async measureFirstRequestsPost() {
    const results: Record<string, number | string> = {};
    const postData: ESObject = { ping: 'pong' };

    // rcp
    try {
      const t1 = Date.now();
      await this.session.post(this.postURL, JSON.stringify(postData));
      results.rcp_post = Date.now() - t1;
    } catch (e) {
      results.rcp_post = 'error:' + JSON.stringify(e);
    }

    // http
    try {
      const httpRequest = http.createHttp();
      const t1 = Date.now();
      await httpRequest.request(this.postURL, {
        method: http.RequestMethod.POST,
        header: { 'Content-Type': 'application/json' },
        extraData: JSON.stringify(postData),
        connectTimeout: 60000,
        readTimeout: 60000,
      });
      results.http_post = Date.now() - t1;
    } catch (e) {
      results.http_post = 'error:' + JSON.stringify(e);
    }

    // okhttp
    try {
      // we'll try a simple string body; okhttp Request.Builder().post(...) may accept a string in this wrapper
      const req: Request = new Request.Builder().post(RequestBody.StringToRequestBody(JSON.stringify(postData))).url(this.postURL).build();
      const t1 = Date.now();
      const resp = await this.client.newCall(req).execute();
      await resp.body?.toString();
      results.okhttp_post = Date.now() - t1;
    } catch (e) {
      results.okhttp_post = 'error:' + JSON.stringify(e);
    }

    return results;
  }

  async measurePool20RequestsPost() {
    const results: Record<string, number | string> = {};
    const warmups = 5;
    const batch = 20;
    const postData: ESObject = { ping: 'pong' };

    // okhttp
    try {
      const makeOkReq = () => new Request.Builder().post(RequestBody.StringToRequestBody(JSON.stringify(postData))).url(this.postURL).build();
      for (let i = 0; i < warmups; i++) {
        const r = await this.client.newCall(makeOkReq()).execute();
        await r.body?.toString();
      }
      const t1 = Date.now();
      for (let i = 0; i < 20; i++) {
        const r = await this.client.newCall(makeOkReq()).execute();
        await r.body?.toString();
      }
      results.okhttp_post = Date.now() - t1;
    } catch (e) {
      results.okhttp_post = 'error:' + JSON.stringify(e);
    }

    // rcp
    try {
      for (let i = 0; i < warmups; i++) await this.session.post(this.postURL, JSON.stringify(postData));
      const t1 = Date.now();
      for (let i = 0; i < 20; i++) await this.session.post(this.postURL, JSON.stringify(postData));
      results.rcp_post = Date.now() - t1;
    } catch (e) {
      results.rcp_post = 'error:' + JSON.stringify(e);
    }

    // http
    try {
      const httpRequest = http.createHttp();
      for (let i = 0; i < warmups; i++) await httpRequest.request(this.postURL, { method: http.RequestMethod.POST, header: { 'Content-Type': 'application/json' }, extraData: JSON.stringify(postData) });
      const t1 = Date.now();
      for (let i = 0; i < 20; i++) await httpRequest.request(this.postURL, { method: http.RequestMethod.POST, header: { 'Content-Type': 'application/json' }, extraData: JSON.stringify(postData) });
      results.http_post = Date.now() - t1;
    } catch (e) {
      results.http_post = 'error:' + JSON.stringify(e);
    }
    return results;
  }

  async promiseAll20Requests() {
    const results: Record<string, number | string> = {};
    const warmups = 5;
    let a: number[] = [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]
    // okhttp
    try {
      const makeOkReq = () => new Request.Builder().get().url(this.getURL).build();
      for (let i = 0; i < warmups; i++) {
        const r = await this.client.newCall(makeOkReq()).execute();
        r.code
        await r.body?.toString();
      }
      const t1 = Date.now();
      await Promise.all(a.map(async (value) => {
        console.log("test:: 第"+ value.toString())
        const r = await this.client.newCall(makeOkReq()).execute();
        await r.body?.toString(); // 必须读取完整响应体才能复用连接
      }));
      results.okhttp = Date.now() - t1;
    } catch (e) {
      results.okhttp = 'error:' + JSON.stringify(e);
    }

    // rcp
    try {
      for (let i = 0; i < warmups; i++) await this.session.get(this.getURL);
      const t1 = Date.now();
      await Promise.all(a.map(async (value) => {
        console.log("test:: 第"+ value.toString())
        await this.session.get(this.getURL);
      }));
      results.rcp = Date.now() - t1;
    } catch (e) {
      results.rcp = 'error:' + JSON.stringify(e);
    }

    // http
    try {
      const httpRequest = http.createHttp();
      for (let i = 0; i < warmups; i++) await httpRequest.request(this.getURL, { method: http.RequestMethod.GET });
      const t1 = Date.now();
      await Promise.all(a.map(async (value) => {
        console.log("test:: 第"+ value.toString())
        await httpRequest.request(this.getURL, { method: http.RequestMethod.GET });
      }));
      results.http = Date.now() - t1;
    } catch (e) {
      results.http = 'error:' + JSON.stringify(e);
    }

    return results;
  }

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
        
        Text('📊 性能基准测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#9C27B0')
      .padding({ left: 12, right: 20 })
      .justifyContent(FlexAlign.Start)

      Scroll(this.scroller) {
        Column({ space: 16 }) {
          // 单个库测试区域
          Column({ space: 12 }) {
            Text('📦 单个HTTP库测试')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#9C27B0')
              .width('90%')
            
            Row({ space: 10 }) {
              this.TestButton('RCP', '#E91E63', async () => {
                let date1 = Date.now()
                this.session.get(this.getURL).then((response) => {
                  let date2 = Date.now()
                  this.timeout = (date2 - date1).toString() + 'ms'
                  this.headers = JSON.stringify(response.headers)
                  this.bodySize = response.body?.byteLength!!
                  this.body = buffer.from(response.body).toString()
                }).catch((err: BusinessError) => {
                  this.error = JSON.stringify(err)
                });
              })
              
              this.TestButton('HTTP', '#FF5722', async () => {
                let httpRequest = http.createHttp();
                let date1 = Date.now()
                let promise = httpRequest.request(this.getURL, {
                  method: http.RequestMethod.GET,
                  connectTimeout: 60000,
                  readTimeout: 60000,
                });
                promise.then((data:http.HttpResponse) => {
                  let date2 = Date.now()
                  this.timeout = (date2 - date1).toString() + 'ms'
                  this.headers = JSON.stringify(data.header)
                  this.bodySize = buffer.from(JSON.stringify(data.result)).length
                  this.body = JSON.stringify(data.result)
                }).catch((err:Error) => {
                  this.error = JSON.stringify(err)
                });
              })

              this.TestButton('OkHttp', '#2196F3', async () => {
                let request: Request = new Request.Builder()
                  .get()
                  .url(this.getURL)
                  .build();
                let date1 = Date.now()
                this.client.newCall(request).execute().then(async (response: Response) => {
                  let date2 = Date.now()
                  this.timeout = (date2 - date1).toString() + 'ms'
                  this.headers = response.headers.toString()
                  this.bodySize = response.body?.contentLength() ?? 0
                  this.body = await response.body?.toString() ?? ''
                }).catch((e: Error)=>{
                  this.error = JSON.stringify(e)
                })
              })
            }
            .width('90%')
          }
          .width('100%')
          .padding(16)
          .alignItems(HorizontalAlign.Center)

          // GET 基准测试区域
          Column({ space: 12 }) {
            Text('🚀 GET 基准测试')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#2196F3')
              .width('90%')
            
            this.BenchmarkButton('📈 首次请求测试', '测试各库首次请求延迟', '#42A5F5', async () => {
              this.timeout = 'running...'
              try {
                const res = await this.measureFirstRequests();
                this.headers = JSON.stringify(res, null, 2)
                this.timeout = 'done'
              } catch (e) {
                this.error = JSON.stringify(e)
                this.timeout = 'error'
              }
            })
            
            this.BenchmarkButton('🔄 连接池20请求', '测试连接池复用性能', '#1E88E5', async () => {
              this.timeout = 'running...'
              try {
                const res = await this.measurePool20Requests();
                this.body = JSON.stringify(res, null, 2)
                this.timeout = 'done'
              } catch (e) {
                this.error = JSON.stringify(e)
                this.timeout = 'error'
              }
            })
            
            this.BenchmarkButton('⚡ Promise.all并发', '测试20并发请求性能', '#1976D2', async () => {
              this.timeout = 'running...'
              try {
                const res = await this.promiseAll20Requests();
                this.body = JSON.stringify(res, null, 2)
                this.timeout = 'done'
              } catch (e) {
                this.error = JSON.stringify(e)
                this.timeout = 'error'
              }
            })
          }
          .width('100%')
          .padding(16)
          .alignItems(HorizontalAlign.Center)

          // POST 基准测试区域
          Column({ space: 12 }) {
            Text('📮 POST 基准测试')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FF9800')
              .width('90%')
            
            this.BenchmarkButton('📈 首次POST测试', '测试各库首次POST延迟', '#FFB74D', async () => {
              this.timeout = 'running...'
              try {
                const res = await this.measureFirstRequestsPost();
                this.headers = JSON.stringify(res, null, 2)
                this.timeout = 'done'
              } catch (e) {
                this.error = JSON.stringify(e)
                this.timeout = 'error'
              }
            })
            
            this.BenchmarkButton('🔄 连接池20 POST', '测试POST连接池性能', '#FF9800', async () => {
              this.timeout = 'running...'
              try {
                const res = await this.measurePool20RequestsPost();
                this.body = JSON.stringify(res, null, 2)
                this.timeout = 'done'
              } catch (e) {
                this.error = JSON.stringify(e)
                this.timeout = 'error'
              }
            })
          }
          .width('100%')
          .padding(16)
          .alignItems(HorizontalAlign.Center)

          // 结果显示区域
          Column({ space: 12 }) {
            Row({ space: 8 }) {
              Text('📊 测试结果')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#333333')
              
              Blank()
              
              Button('🗑️ 清空')
                .fontSize(12)
                .backgroundColor('#9E9E9E')
                .borderRadius(8)
                .height(32)
                .onClick(() => {
                  this.timeout = '';
                  this.error = '';
                  this.headers = '';
                  this.body = '';
                  this.bodySize = 0;
                })
            }
            .width('90%')
            
            if (this.timeout && this.timeout !== 'running...') {
              Column({ space: 8 }) {
                Text(`⏱️ 状态: ${this.timeout}`)
                  .fontSize(13)
                  .fontColor(this.timeout === 'done' ? '#4CAF50' : '#F44336')
                  .fontWeight(FontWeight.Medium)
              }
              .width('90%')
              .padding(12)
              .backgroundColor(Color.White)
              .borderRadius(12)
              .alignItems(HorizontalAlign.Start)
            }
            
            if (this.headers && this.headers !== '响应头') {
              Column({ space: 6 }) {
                Text('📋 测试数据')
                  .fontSize(12)
                  .fontColor('#999999')
                
                Scroll() {
                  Text(this.headers)
                    .fontSize(11)
                    .fontFamily('monospace')
                    .fontColor('#333333')
                    .copyOption(CopyOptions.LocalDevice)
                }
                .width('100%')
                .height(150)
                .backgroundColor('#F8F8F8')
                .borderRadius(6)
                .padding(8)
              }
              .width('90%')
              .padding(12)
              .backgroundColor(Color.White)
              .borderRadius(12)
              .alignItems(HorizontalAlign.Start)
            }
            
            if (this.body && this.body !== '响应体') {
              Column({ space: 6 }) {
                Text('📦 响应体')
                  .fontSize(12)
                  .fontColor('#999999')
                
                if (this.bodySize > 0) {
                  Text(`大小: ${this.bodySize} bytes`)
                    .fontSize(11)
                    .fontColor('#666666')
                    .margin({ bottom: 4 })
                }
                
                Scroll() {
                  Text(this.body)
                    .fontSize(11)
                    .fontFamily('monospace')
                    .fontColor('#333333')
                    .copyOption(CopyOptions.LocalDevice)
                }
                .width('100%')
                .height(150)
                .backgroundColor('#F8F8F8')
                .borderRadius(6)
                .padding(8)
              }
              .width('90%')
              .padding(12)
              .backgroundColor(Color.White)
              .borderRadius(12)
              .alignItems(HorizontalAlign.Start)
            }
            
            if (this.error && this.error !== 'null') {
              Column({ space: 8 }) {
                Text('❌ 错误信息')
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#F44336')
                
                Text(this.error)
                  .fontSize(11)
                  .fontColor('#D32F2F')
                  .padding(8)
                  .backgroundColor('#FFEBEE')
                  .borderRadius(6)
                  .width('100%')
                  .copyOption(CopyOptions.LocalDevice)
              }
              .width('90%')
              .padding(12)
              .backgroundColor(Color.White)
              .borderRadius(12)
              .alignItems(HorizontalAlign.Start)
            }
            
            if (!this.timeout && !this.error) {
              Column({ space: 8 }) {
                Text('📊')
                  .fontSize(48)
                
                Text('选择上方测试按钮开始基准测试')
                  .fontSize(14)
                  .fontColor('#999999')
              }
              .width('100%')
              .padding({ top: 40, bottom: 40 })
              .justifyContent(FlexAlign.Center)
            }
          }
          .width('100%')
          .padding(16)
          .alignItems(HorizontalAlign.Center)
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
  TestButton(label: string, color: string, action: () => Promise<void>) {
    Button(label)
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .backgroundColor(color)
      .borderRadius(8)
      .height(40)
      .layoutWeight(1)
      .onClick(action)
  }

  @Builder
  BenchmarkButton(title: string, description: string, color: string, action: () => Promise<void>) {
    Column({ space: 6 }) {
      Row({ space: 8 }) {
        Text(title)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .layoutWeight(1)
        
        Text('▶')
          .fontSize(16)
          .fontColor(Color.White)
      }
      .width('100%')
      
      Text(description)
        .fontSize(11)
        .fontColor('rgba(255,255,255,0.9)')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('90%')
    .padding(14)
    .backgroundColor(color)
    .borderRadius(12)
    .alignItems(HorizontalAlign.Start)
    .onClick(action)
    .shadow({ radius: 8, color: 'rgba(0,0,0,0.1)', offsetY: 2 })
  }
}