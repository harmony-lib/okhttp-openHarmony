
interface RequestCardConfig {
  icon: string,
  title: string,
  description: string,
  route: string
}
@Entry
@Component
struct Request {
  @State message: string = 'Hello World'
  @State status: string = '000';
  @State content: string = 'init';
  @State filePath: string = '';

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
        
        Text('📡 Request 测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#4CAF50')
      .padding({ left: 12, right: 20 })
      .justifyContent(FlexAlign.Start)

      Scroll() {
        Column({ space: 16 }) {
          Text('选择请求类型')
            .fontSize(14)
            .fontColor('#666666')
            .fontWeight(FontWeight.Medium)
            .width('100%')
            .padding({ left: 20, top: 20 })

          this.RequestCard({
            icon: '🌐',
            title: 'HTTP 请求',
            description: '基础 HTTP 协议测试',
            route: 'pages/Request/Request.Http'
          })

          this.RequestCard({
            icon: '🔒',
            title: 'HTTPS 单向认证',
            description: '服务器证书验证',
            route: 'pages/Request/Request.Https.OneWayAuth'
          })

          this.RequestCard({
            icon: '🔐',
            title: 'HTTPS 双向认证 (带密码)',
            description: '客户端证书 + 密码: 123456',
            route: 'pages/Request/Request.Https.TwoWayAuth.Psd'
          })

          this.RequestCard({
            icon: '🔓',
            title: 'HTTPS 双向认证 (无密码)',
            description: '客户端证书 (无密码保护)',
            route: 'pages/Request/Request.Https.TwoWayAuth.NoPsd'
          })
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
  RequestCard(params: RequestCardConfig) {
    Button() {
      Row({ space: 12 }) {
        Text(params.icon)
          .fontSize(28)
        
        Column({ space: 4 }) {
          Text(params.title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .width('100%')
            .textAlign(TextAlign.Start)
          
          Text(params.description)
            .fontSize(12)
            .fontColor('#999999')
            .width('100%')
            .textAlign(TextAlign.Start)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('›')
          .fontSize(24)
          .fontColor('#CCCCCC')
      }
      .width('100%')
      .padding(16)
    }
    .width('90%')
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({
      radius: 6,
      color: '#00000010',
      offsetX: 0,
      offsetY: 2
    })
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: params.route })
    })
  }
}
