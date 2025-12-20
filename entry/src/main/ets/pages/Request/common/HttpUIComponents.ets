
import { RequestResult } from './HttpService';

/**
 * 可折叠区域参数接口
 */
interface ExpandableSectionParams {
  title: string;
  content: string;
  isExpanded: boolean;
  onToggle: () => void;
}

/**
 * 请求按钮组件
 */
@Component
export struct RequestButton {
  label: string = 'Request';
  icon?: Resource;
  isLoading: boolean = false;
  onClickFunction?: () => void;

  build() {
    Button() {
      Row({ space: 8 }) {
        if (this.isLoading) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color(Color.White)
        } else if (this.icon) {
          Image(this.icon)
            .width(20)
            .height(20)
            .fillColor(Color.White)
        }
        Text(this.label)
          .fontSize(14)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Medium)
      }
    }
    .width('100%')
    .height(44)
    .backgroundColor(this.isLoading ? '#CCCCCC' : '#007DFF')
    .borderRadius(8)
    .enabled(!this.isLoading)
    .onClick(async() => {
      if (!this.isLoading && this.onClickFunction) {
        this.onClickFunction();
      }
    })
  }
}

/**
 * 信息卡片组件
 */
@Component
export struct InfoCard {
  title: string = '';
  value: string = '';
  valueColor?: Color | string | Resource = Color.Black;
  maxLines?: number = 1;

  build() {
    Column({ space: 4 }) {
      Text(this.title)
        .fontSize(12)
        .fontColor('#999999')
        .width('100%')

      Text(this.value)
        .fontSize(14)
        .fontColor(this.valueColor)
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .maxLines(this.maxLines ?? 1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Start)
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(8)
    .width('100%')
  }
}

/**
 * 响应结果展示组件
 */
@Component
export struct ResponseDisplay {
  @Prop result: RequestResult;
  @State isBodyExpanded: boolean = false;
  @State isHeadersExpanded: boolean = false;

  build() {
    Column({ space: 12 }) {
      // 状态指示器
      Row({ space: 8 }) {
        Circle({ width: 12, height: 12 })
          .fill(this.result.isSuccessful ? '#52C41A' : '#FF4D4F')
        
        Text(this.result.isSuccessful ? '请求成功' : '请求失败')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.result.isSuccessful ? '#52C41A' : '#FF4D4F')
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.result.isSuccessful ? '#F6FFED' : '#FFF1F0')
      .borderRadius(8)

      // 基础信息网格
      Grid() {
        GridItem() {
          InfoCard({ title: '状态码', value: this.result.code, valueColor: this.getStatusColor() })
        }
        GridItem() {
          InfoCard({ 
            title: '总耗时', 
            value: this.result.timeout, 
            valueColor: '#1890FF' 
          })
        }
        GridItem() {
          InfoCard({ title: 'Body大小', value: this.formatSize(this.result.bodySize) })
        }
        GridItem() {
          InfoCard({ title: '状态消息', value: this.result.message })
        }
      }
      .columnsTemplate('1fr 1fr')
      .rowsGap(12)
      .columnsGap(12)
      .width('100%')

      // 请求 URL
      InfoCard({ title: '请求URL', value: this.result.requestURL, maxLines: 3 })

      // 错误信息（如果有）
      if (this.result.error) {
        Column({ space: 4 }) {
          Text('错误信息')
            .fontSize(12)
            .fontColor('#999999')
            .width('100%')

          Text(this.result.error)
            .fontSize(13)
            .fontColor('#FF4D4F')
            .fontFamily('monospace')
            .width('100%')
            .padding(12)
            .backgroundColor('#FFF1F0')
            .borderRadius(4)
        }
        .alignItems(HorizontalAlign.Start)
        .padding(12)
        .backgroundColor(Color.White)
        .borderRadius(8)
        .width('100%')
      }

      // 响应 Body（可折叠）
      this.ExpandableSection({
        title: '响应Body',
        content: this.result.body,
        isExpanded: this.isBodyExpanded,
        onToggle: () => { this.isBodyExpanded = !this.isBodyExpanded }
      })

      // 响应 Headers（可折叠）
      this.ExpandableSection({
        title: '响应Headers',
        content: this.result.headers,
        isExpanded: this.isHeadersExpanded,
        onToggle: () => { this.isHeadersExpanded = !this.isHeadersExpanded }
      })

      // 请求 Headers
      Column({ space: 4 }) {
        Text('请求Headers')
          .fontSize(12)
          .fontColor('#999999')
          .width('100%')

        Text(this.result.requestHeader)
          .fontSize(12)
          .fontColor('#666666')
          .fontFamily('monospace')
          .width('100%')
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .padding(12)
      .backgroundColor(Color.White)
      .borderRadius(8)
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#F5F5F5')
    .borderRadius(12)
  }

  @Builder
  ExpandableSection(params: ExpandableSectionParams) {
    Column({ space: 8 }) {
      Row() {
        Text(params.title)
          .fontSize(12)
          .fontColor('#999999')
          .layoutWeight(1)

        Text(params.isExpanded ? '▲' : '▼')
          .fontSize(12)
          .fontColor('#999999')
      }
      .width('100%')
      .onClick(params.onToggle)

      if (params.isExpanded) {
        Text(params.content || '(空)')
          .fontSize(12)
          .fontColor('#333333')
          .fontFamily('monospace')
          .width('100%')
          .padding(12)
          .backgroundColor('#FAFAFA')
          .borderRadius(4)
          .maxLines(20)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      } else {
        Text(params.content || '(空)')
          .fontSize(12)
          .fontColor('#666666')
          .fontFamily('monospace')
          .width('100%')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(8)
    .width('100%')
  }

  private getStatusColor(): Color | string {
    const code = parseInt(this.result.code);
    if (code >= 200 && code < 300) return '#52C41A'; // 成功 - 绿色
    if (code >= 300 && code < 400) return '#1890FF'; // 重定向 - 蓝色
    if (code >= 400 && code < 500) return '#FA8C16'; // 客户端错误 - 橙色
    if (code >= 500) return '#FF4D4F'; // 服务器错误 - 红色
    return '#999999'; // 其他 - 灰色
  }

  private formatSize(bytes: number): string {
    if (bytes === 0) return '0 B';
    const k = 1024;
    const sizes = ['B', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return `${(bytes / Math.pow(k, i)).toFixed(2)} ${sizes[i]}`;
  }
}

/**
 * URL 输入框组件
 */
@Component
export struct UrlInput {
  @Link url: string;
  placeholder?: string = 'https://example.com/api';
  label?: string = '请求地址';

  build() {
    Column({ space: 8 }) {
      if (this.label) {
        Text(this.label)
          .fontSize(14)
          .fontColor('#333333')
          .fontWeight(FontWeight.Medium)
          .width('100%')
      }

      TextInput({ text: this.url, placeholder: this.placeholder })
        .fontSize(14)
        .height(44)
        .borderRadius(8)
        .backgroundColor(Color.White)
        .onChange((value: string) => {
          this.url = value;
        })
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}

/**
 * 分组标题组件
 */
@Component
export struct SectionTitle {
  title: string = '';
  icon?: Resource;

  build() {
    Row({ space: 8 }) {
      if (this.icon) {
        Image(this.icon)
          .width(20)
          .height(20)
          .fillColor('#007DFF')
      }

      Text(this.title)
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Bold)
    }
    .width('100%')
    .padding({ top: 16, bottom: 8 })
  }
}

/**
 * 空状态提示组件
 */
@Component
export struct EmptyState {
  message?: string = '暂无数据';
  icon?: Resource;

  build() {
    Column({ space: 16 }) {
      if (this.icon) {
        Image(this.icon)
          .width(80)
          .height(80)
          .fillColor('#CCCCCC')
      }

      Text(this.message)
        .fontSize(14)
        .fontColor('#999999')
    }
    .width('100%')
    .height(200)
    .justifyContent(FlexAlign.Center)
  }
}
