
import { ProxyRequestResult } from './ProxyService';

/**
 * 代理请求按钮组件
 */
@Component
export struct ProxyRequestButton {
  @Prop title: string;
  @Prop description: string;
  @Prop isLoading: boolean = false;
  onClickFunction?: () => Promise<void>;

  build() {
    Button() {
      Column() {
        Text(this.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
        
        if (this.description) {
          Text(this.description)
            .fontSize(11)
            .fontColor('#E0E0E0')
            .margin({ top: 2 })
        }
      }
      .padding({ top: 4, bottom: 4 })
    }
    .width('100%')
    .height(this.description ? 65 : 50)
    .backgroundColor(this.isLoading ? '#CCCCCC' : '#007DFF')
    .borderRadius(8)
    .enabled(!this.isLoading)
    .onClick(async () => {
      if (this.onClickFunction && !this.isLoading) {
        await this.onClickFunction();
      }
    })
  }
}

/**
 * 代理响应显示组件
 */
@Component
export struct ProxyResponseDisplay {
  @Prop result: ProxyRequestResult | undefined;
  @Prop isLoading: boolean = false;

  build() {
    Column() {
      if (this.isLoading) {
        this.LoadingView();
      } else if (this.result) {
        this.ResultView();
      } else {
        this.EmptyView();
      }
    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius(12)
    .padding(16)
  }

  @Builder
  LoadingView() {
    Column({ space: 12 }) {
      LoadingProgress()
        .width(40)
        .height(40)
        .color('#007DFF')
      
      Text('请求中...')
        .fontSize(14)
        .fontColor('#666666')
    }
    .width('100%')
    .padding({ top: 40, bottom: 40 })
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  EmptyView() {
    Column({ space: 12 }) {
      Text('📡')
        .fontSize(48)
      
      Text('选择上方按钮开始测试代理请求')
        .fontSize(14)
        .fontColor('#999999')
    }
    .width('100%')
    .padding({ top: 40, bottom: 40 })
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  ResultView() {
    Column({ space: 12 }) {
      // 成功状态
      Row({ space: 8 }) {
        Text(this.result?.isSuccessful ? '✅ 成功' : '❌ 失败')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.result?.isSuccessful ? '#4CAF50' : '#F44336')
        
        Blank()
        
        Text(this.result?.timeout ?? '')
          .fontSize(12)
          .fontColor('#666666')
          .backgroundColor('#F5F5F5')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(4)
      }
      .width('100%')

      Divider().color('#E0E0E0')

      // URL
      this.InfoItem('URL', this.result?.url ?? '')

      // 状态码
      Row({ space: 8 }) {
        this.InfoItem('状态码', this.result?.code ?? '', 140)
        this.InfoItem('消息', this.result?.message ?? '')
      }
      .width('100%')

      // Body 大小
      this.InfoItem('Body 大小', `${this.result?.bodySize ?? 0} bytes`)

      // 响应头
      this.InfoItem('响应头', this.result?.headers ?? '', undefined, true)

      // 响应体
      this.InfoItem('响应体', this.result?.body ?? '', undefined, true)

      // 错误信息
      if (this.result?.error) {
        this.InfoItem('错误', this.result.error, undefined, true)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  InfoItem(label: string, value: string, width?: number, isMultiLine: boolean = false) {
    Column({ space: 4 }) {
      Text(label)
        .fontSize(12)
        .fontColor('#999999')
        .fontWeight(FontWeight.Medium)
      
      if (isMultiLine) {
        Scroll() {
          Text(value)
            .fontSize(12)
            .fontColor('#333333')
            .maxLines(10)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .copyOption(CopyOptions.LocalDevice)
        }
        .width('100%')
        .height(120)
        .backgroundColor('#F8F8F8')
        .borderRadius(4)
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
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 代理 URL 输入组件
 */
@Component
export struct ProxyUrlInput {
  @Link url: string;

  build() {
    Column({ space: 8 }) {
      Text('当前请求 URL')
        .fontSize(12)
        .fontColor('#999999')
        .fontWeight(FontWeight.Medium)
      
      TextInput({ text: this.url })
        .fontSize(12)
        .height(40)
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
        .onChange((value: string) => {
          this.url = value;
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/**
 * 代理章节标题组件
 */
@Component
export struct ProxySectionTitle {
  @Prop title: string;
  @Prop icon?: string;

  build() {
    Row({ space: 8 }) {
      if (this.icon) {
        Text(this.icon)
          .fontSize(20)
      }
      
      Text(this.title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
    }
    .width('100%')
    .margin({ top: 16, bottom: 8 })
  }
}
