import { Theme } from '../utils/Theme';

@Component
export struct ScoreRing {
  @Prop score: number = 0;
  @Prop ringSize: number = 96;
  @Prop strokeWidth: number = 8;
  @Prop color: string = Theme.green;
  @Prop trackColor: string = '#2EFFFFFF';
  @Prop textColor: string = '#FFFFFF';
  @Prop labelColor: string = '#C8E6C9';
  @Prop label: string = '综合评分';

  build() {
    Stack() {
      Progress({ value: this.score, total: 100, type: ProgressType.Ring })
        .width(this.ringSize)
        .height(this.ringSize)
        .color(this.color)
        .backgroundColor(this.trackColor)
        .style({ strokeWidth: this.strokeWidth })
      Column({ space: 0 }) {
        Text(Math.round(this.score).toString())
          .fontSize(this.ringSize / 3.6)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.textColor)
        Text(this.label)
          .fontSize(9)
          .fontColor(this.labelColor)
      }
    }
    .width(this.ringSize)
    .height(this.ringSize)
  }
}

@Component
export struct DashboardStat {
  @Prop icon: string = '';
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop unit: string = '';
  @Prop hint: string = '';
  @Prop color: string = Theme.primary;
  @Prop bgColor: string = Theme.mint;

  build() {
    Column({ space: 6 }) {
      Row({ space: 6 }) {
        Text(this.icon).fontSize(14)
        Text(this.label)
          .fontSize(10)
          .fontColor(Theme.textSecondary)
          .layoutWeight(1)
      }
      .width('100%')

      Row({ space: 2 }) {
        Text(this.value)
          .fontSize(21)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.color)
        Text(this.unit)
          .fontSize(9)
          .fontColor(Theme.textSecondary)
          .margin({ bottom: 2 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      Text(this.hint)
        .fontSize(9)
        .fontColor(Theme.textLight)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .layoutWeight(1)
    .padding(12)
    .backgroundColor(this.bgColor)
    .borderRadius(16)
  }
}

@Component
export struct ResourceMeter {
  @Prop icon: string = '';
  @Prop label: string = '';
  @Prop valueText: string = '';
  @Prop percent: number = 0;
  @Prop color: string = Theme.blue;
  @Prop softColor: string = Theme.blueSoft;

  build() {
    Column({ space: 6 }) {
      Row({ space: 6 }) {
        Text(this.icon).fontSize(14)
        Text(this.label).fontSize(11).fontColor(Theme.text)
        Blank()
        Text(this.valueText).fontSize(10).fontColor(Theme.textSecondary)
        Text(Math.round(this.percent).toString() + '%')
          .fontSize(10)
          .fontColor(this.color)
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')

      Progress({
        value: Math.max(0, Math.min(100, this.percent)),
        total: 100,
        type: ProgressType.Linear
      })
        .width('100%')
        .height(7)
        .color(this.color)
        .backgroundColor(this.softColor)
    }
    .width('100%')
  }
}

@Component
export struct DeviceStatusDot {
  @Prop label: string = '';
  @Prop value: number = 0;
  @Prop color: string = Theme.textLight;

  build() {
    Row({ space: 5 }) {
      Text('●').fontSize(7).fontColor(this.color)
      Text(this.label).fontSize(9).fontColor(Theme.textSecondary)
      Text(this.value.toString()).fontSize(10).fontColor(Theme.text).fontWeight(FontWeight.Medium)
    }
    .layoutWeight(1)
  }
}

@Component
export struct AlertBanner {
  @Prop icon: string = '⚠️';
  @Prop title: string = '';
  @Prop detail: string = '';
  @Prop extra: string = '';
  @Prop color: string = Theme.warning;
  @Prop bgColor: string = Theme.warningSoft;

  build() {
    Row({ space: 10 }) {
      Text(this.icon).fontSize(20)
      Column({ space: 3 }) {
        Row({ space: 6 }) {
          Text(this.title)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.color)
            .layoutWeight(1)
          if (this.extra.length > 0) {
            Text(this.extra)
              .fontSize(9)
              .fontColor(this.color)
              .backgroundColor('#80FFFFFF')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(7)
          }
        }
        .width('100%')
        Text(this.detail)
          .fontSize(10)
          .fontColor(Theme.textSecondary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.bgColor)
    .borderRadius(14)
  }
}
