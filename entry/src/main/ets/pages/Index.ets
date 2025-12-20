
interface CardConfig{
  icon: string,
  title: string,
  description: string,
  color: string,
  route: string
}
@Entry
@Component
struct Index {
  @State message: string = 'Hello World'
  @State status: string = '000';
  @State content: string = 'init';
  @State filePath: string = '';

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('🚀 HTTP 客户端测试')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
      }
      .width('100%')
      .height(80)
      .backgroundColor('#007DFF')
      .padding({ left: 20, right: 20 })
      .justifyContent(FlexAlign.Start)
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column({ space: 16 }) {
          // 功能介绍
          Column({ space: 8 }) {
            Text('选择测试功能')
              .fontSize(16)
              .fontColor('#666666')
              .fontWeight(FontWeight.Medium)
            
            Text('体验完整的 HTTP/HTTPS 请求测试')
              .fontSize(13)
              .fontColor('#999999')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 20, right: 20, top: 20 })

          // 功能卡片
          this.MenuCard({
            icon: '📡',
            title: 'Request',
            description: 'HTTP/HTTPS 请求测试',
            color: '#4CAF50',
            route: 'pages/Request'
          })

          this.MenuCard({
            icon: '👂',
            title: 'EventListener',
            description: 'HTTP 事件监听器演示',
            color: '#E91E63',
            route: 'pages/EventListenRequest'
          })

          this.MenuCard({
            icon: '🔌',
            title: 'Proxy',
            description: '代理服务器测试',
            color: '#2196F3',
            route: 'pages/Proxys'
          })

          this.MenuCard({
            icon: '🚫',
            title: 'Cancel Request',
            description: '请求取消功能测试',
            color: '#FF9800',
            route: 'pages/CancelRequest'
          })

          this.MenuCard({
            icon: '⚡',
            title: 'WebSocket',
            description: 'WebSocket 实时通信测试',
            color: '#9C27B0',
            route: 'pages/WebSocket'
          })

          this.MenuCard({
            icon: '📊',
            title: 'Benchmark',
            description: '性能基准测试',
            color: '#607D8B',
            route: 'pages/benchmark'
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
  MenuCard(params: CardConfig) {
    Button() {
      Row({ space: 16 }) {
        Text(params.icon)
          .fontSize(32)
        
        Column({ space: 4 }) {
          Text(params.title)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .width('100%')
            .textAlign(TextAlign.Start)
          
          Text(params.description)
            .fontSize(13)
            .fontColor('#E8F5E9')
            .width('100%')
            .textAlign(TextAlign.Start)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('›')
          .fontSize(28)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .padding(20)
    }
    .width('90%')
    .height(90)
    .backgroundColor(params.color)
    .borderRadius(16)
    .shadow({
      radius: 8,
      color: params.color + '40',
      offsetX: 0,
      offsetY: 4
    })
    .onClick(() => {
      this.getUIContext().getRouter().pushUrl({ url: params.route })
    })
  }
}
