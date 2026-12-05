import { router } from '@kit.ArkUI';
import { EventLevel } from '../models/Models';
import { Theme } from '../utils/Theme';

export function healthColor(health: number): string {
  if (health >= 85) {
    return Theme.success;
  }
  if (health >= 70) {
    return Theme.warning;
  }
  return Theme.danger;
}

export function healthBg(health: number): string {
  if (health >= 85) {
    return Theme.successSoft;
  }
  if (health >= 70) {
    return Theme.warningSoft;
  }
  return Theme.dangerSoft;
}

export function healthLabel(health: number): string {
  if (health >= 85) {
    return '健康';
  }
  if (health >= 70) {
    return '亚健康';
  }
  return '受胁迫';
}

export function eventColor(level: EventLevel): string {
  if (level === EventLevel.DANGER) {
    return Theme.danger;
  }
  if (level === EventLevel.WARNING) {
    return Theme.warning;
  }
  return Theme.blue;
}

export function eventBg(level: EventLevel): string {
  if (level === EventLevel.DANGER) {
    return Theme.dangerSoft;
  }
  if (level === EventLevel.WARNING) {
    return Theme.warningSoft;
  }
  return Theme.blueSoft;
}

@Component
export struct ScreenHeader {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop showBack: boolean = false;
  @BuilderParam trailingBuilder: () => void = this.emptyTrailing;

  @Builder
  emptyTrailing() {
  }

  build() {
    Row({ space: 10 }) {
      if (this.showBack) {
        Text('‹')
          .fontSize(30)
          .fontColor(Theme.text)
          .fontWeight(FontWeight.Normal)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .backgroundColor(Theme.card)
          .borderRadius(20)
          .onClick(() => {
            router.back();
          })
      }
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(23)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.text)
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(11)
            .fontColor(Theme.textSecondary)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      this.trailingBuilder()
    }
    .width('100%')
    .padding({ top: 10, bottom: 8 })
  }
}

@Component
export struct StatusTag {
  @Prop text: string = '';
  @Prop color: string = Theme.success;
  @Prop bgColor: string = Theme.successSoft;

  build() {
    Text(this.text)
      .fontSize(10)
      .fontColor(this.color)
      .backgroundColor(this.bgColor)
      .borderRadius(9)
      .padding({ left: 7, right: 7, top: 3, bottom: 3 })
  }
}

@Component
export struct AppCard {
  @Prop cardTitle: string = '';
  @Prop cardSubtitle: string = '';
  @BuilderParam contentBuilder: () => void;

  build() {
    Column({ space: 12 }) {
      if (this.cardTitle.length > 0) {
        Column({ space: 2 }) {
          Text(this.cardTitle)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.text)
          if (this.cardSubtitle.length > 0) {
            Text(this.cardSubtitle)
              .fontSize(10)
              .fontColor(Theme.textSecondary)
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      this.contentBuilder()
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Theme.card)
    .borderRadius(20)
    .border({ width: 1, color: Theme.borderSoft })
    .shadow({ radius: 18, color: '#0F1B2A10', offsetX: 0, offsetY: 6 })
  }
}

@Component
export struct MetricTile {
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop unit: string = '';
  @Prop icon: string = '';
  @Prop accentColor: string = Theme.primary;
  @Prop statusText: string = '';
  @Prop statusColor: string = Theme.success;
  @Prop statusBg: string = Theme.successSoft;

  build() {
    Column({ space: 8 }) {
      Row({ space: 5 }) {
        Text(this.icon).fontSize(16)
        Text(this.label)
          .fontSize(11)
          .fontColor(Theme.textSecondary)
          .layoutWeight(1)
        if (this.statusText.length > 0) {
          StatusTag({ text: this.statusText, color: this.statusColor, bgColor: this.statusBg })
        }
      }
      .width('100%')

      Row({ space: 3 }) {
        Text(this.value)
          .fontSize(23)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.text)
        Text(this.unit)
          .fontSize(10)
          .fontColor(Theme.textSecondary)
          .margin({ bottom: 3 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      Divider().strokeWidth(3).color(this.accentColor).opacity(0.5)
    }
    .layoutWeight(1)
    .padding(13)
    .backgroundColor(Theme.card)
    .borderRadius(16)
    .shadow({ radius: 12, color: '#0F1B2A10', offsetX: 0, offsetY: 4 })
  }
}

@Component
export struct ActionTile {
  @Prop icon: string = '';
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop routeUrl: string = '';
  @Prop accent: string = Theme.green;

  build() {
    Row({ space: 10 }) {
      Text(this.icon)
        .fontSize(20)
        .width(40)
        .height(40)
        .textAlign(TextAlign.Center)
        .backgroundColor(Theme.card)
        .borderRadius(12)
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.text)
        Text(this.subtitle)
          .fontSize(9)
          .fontColor(Theme.textSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text('›')
        .fontSize(18)
        .fontColor(this.accent)
    }
    .width('100%')
    .padding(10)
    .backgroundColor(Theme.mint)
    .borderRadius(14)
    .onClick(() => {
      if (this.routeUrl.length > 0) {
        router.pushUrl({ url: this.routeUrl });
      }
    })
  }
}

@Component
export struct EmptyState {
  @Prop icon: string = '🌿';
  @Prop message: string = '暂无数据';
  @Prop hint: string = '';

  build() {
    Column({ space: 6 }) {
      Text(this.icon).fontSize(34)
      Text(this.message).fontSize(13).fontColor(Theme.textSecondary)
      if (this.hint.length > 0) {
        Text(this.hint).fontSize(10).fontColor(Theme.textLight).textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .padding({ top: 24, bottom: 24 })
    .justifyContent(FlexAlign.Center)
  }
}

@Component
export struct LoadingView {
  build() {
    Column({ space: 14 }) {
      LoadingProgress().width(52).height(52).color(Theme.green)
      Text('正在初始化温室数据...').fontSize(13).fontColor(Theme.textSecondary)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Theme.bg)
  }
}

@Component
export struct InfoRow {
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop valueColor: string = Theme.text;

  build() {
    Row() {
      Text(this.label).fontSize(12).fontColor(Theme.textSecondary)
      Blank()
      Text(this.value).fontSize(12).fontColor(this.valueColor).fontWeight(FontWeight.Medium)
    }
    .width('100%')
    .padding({ top: 5, bottom: 5 })
  }
}

@Component
export struct StatCell {
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop unit: string = '';
  @Prop color: string = Theme.text;

  build() {
    Column({ space: 2 }) {
      Row({ space: 2 }) {
        Text(this.value).fontSize(18).fontWeight(FontWeight.Bold).fontColor(this.color)
        Text(this.unit).fontSize(9).fontColor(Theme.textSecondary).margin({ bottom: 2 })
      }
      .alignItems(VerticalAlign.Bottom)
      Text(this.label).fontSize(9).fontColor(Theme.textSecondary)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }
}
