
interface ProxyCardConfig{
  icon: string,
  title: string,
  description: string,
  color: string,
  route: string
}
@Entry
@Component
struct Proxys {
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
        
        Text('🔌 Proxy 代理测试')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(56)
      .backgroundColor('#2196F3')
      .padding({ left: 12, right: 20 })
      .justifyContent(FlexAlign.Start)

      Scroll() {
        Column({ space: 16 }) {
          Text('选择代理类型')
            .fontSize(14)
            .fontColor('#666666')
            .fontWeight(FontWeight.Medium)
            .width('100%')
            .padding({ left: 20, top: 20 })

          this.ProxyCard({
            icon: '🌐',
            title: 'HTTP 代理',
            description: '端口 8080/8081 (无认证/需认证)',
            color: '#4CAF50',
            route: 'pages/Proxy/Proxy.Http'
          })

          this.ProxyCard({
            icon: '🔒',
            title: 'HTTPS 代理',
            description: '端口 8080/8081 (加密传输)',
            color: '#2196F3',
            route: 'pages/Proxy/Proxy.Https'
          })

          this.ProxyCard({
            icon: '🧦',
            title: 'SOCKS5 HTTP',
            description: '端口 1080 (通用代理协议)',
            color: '#FF9800',
            route: 'pages/Proxy/Proxy.Socks.Http'
          })

          this.ProxyCard({
            icon: '🧦',
            title: 'SOCKS5 HTTPS',
            description: '端口 1080 (安全隧道)',
            color: '#9C27B0',
            route: 'pages/Proxy/Proxy.Socks.Https'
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
  ProxyCard(params: ProxyCardConfig) {
    Button() {
      Row({ space: 12 }) {
        Column() {
          Text(params.icon)
            .fontSize(28)
        }
        .width(56)
        .height(56)
        .backgroundColor(params.color + '20')
        .borderRadius(12)
        .justifyContent(FlexAlign.Center)
        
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
