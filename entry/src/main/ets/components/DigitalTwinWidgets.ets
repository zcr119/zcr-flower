import { router } from '@kit.ArkUI';
import { healthBg, healthColor, healthLabel, StatusTag } from './Common';
import { Theme } from '../utils/Theme';

@Component
export struct TwinDeviceBadge {
  @Prop icon: string = '';
  @Prop label: string = '';
  @Prop status: string = '';
  @Prop stateColor: string = Theme.textSecondary;
  @Prop active: boolean = false;
  @Prop fault: boolean = false;
  @Prop accentColor: string = Theme.green;
  @Prop activeBg: string = Theme.greenSoft;
  @Prop routeUrl: string = '';
  @Prop routeId: string = '';

  private open(): void {
    if (this.routeUrl.length === 0) {
      return;
    }
    if (this.routeId.length > 0) {
      router.pushUrl({ url: this.routeUrl, params: { id: this.routeId } });
    } else {
      router.pushUrl({ url: this.routeUrl });
    }
  }

  build() {
    Column({ space: 4 }) {
      Row() {
        Text(this.icon).fontSize(20)
        Blank()
        if (this.fault) {
          Text('⚠').fontSize(12).fontColor(Theme.danger)
        } else {
          Text('●')
            .fontSize(7)
            .fontColor(this.active ? this.stateColor : Theme.textLight)
        }
      }
      .width('100%')

      Text(this.label)
        .fontSize(9)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.text)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      Text(this.status)
        .fontSize(8)
        .fontColor(this.stateColor)
        .width('100%')
    }
    .width('100%')
    .padding(7)
    .backgroundColor(this.fault ? Theme.dangerSoft : (this.active ? this.activeBg : '#B8FFFFFF'))
    .borderRadius(11)
    .border({
      width: this.fault || this.active ? 1 : 0,
      color: this.fault ? Theme.danger : this.accentColor
    })
    .onClick(() => {
      this.open();
    })
  }
}

@Component
export struct PlantSceneTile {
  @Prop plantId: string = '';
  @Prop icon: string = '🌱';
  @Prop name: string = '';
  @Prop quantity: number = 0;
  @Prop health: number = 0;
  @Prop warning: boolean = false;
  @Prop warningText: string = '';

  build() {
    Column({ space: 4 }) {
      Row() {
        Text(this.icon).fontSize(20)
        Blank()
        if (this.warning) {
          Text('⚠').fontSize(10).fontColor(Theme.warning)
        }
      }
      .width('100%')

      Text(this.name)
        .fontSize(9)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.text)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      Text('× ' + this.quantity + ' 株')
        .fontSize(8)
        .fontColor(Theme.textSecondary)
        .width('100%')

      Progress({ value: this.health, total: 100, type: ProgressType.Linear })
        .width('100%')
        .height(4)
        .color(healthColor(this.health))
        .backgroundColor('#EDF3EE')

      Text(this.warning ? this.warningText + ' · 健康 ' + Math.round(this.health) :
        healthLabel(this.health) + ' ' + Math.round(this.health))
        .fontSize(7)
        .fontColor(this.warning ? Theme.warning : healthColor(this.health))
        .backgroundColor(this.warning ? Theme.warningSoft : healthBg(this.health))
        .borderRadius(6)
        .padding({ left: 4, right: 4, top: 1, bottom: 1 })
        .width('100%')
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width(92)
    .height(118)
    .padding(7)
    .backgroundColor(Theme.card)
    .borderRadius(11)
    .border({ width: this.warning ? 1 : 0, color: Theme.warning })
    .onClick(() => {
      if (this.plantId.length > 0) {
        router.pushUrl({ url: 'pages/PlantDetailPage', params: { id: this.plantId } });
      }
    })
  }
}

@Component
export struct TankGauge {
  @Prop icon: string = '💧';
  @Prop label: string = '';
  @Prop valueText: string = '';
  @Prop percent: number = 0;
  @Prop fillColor: string = Theme.blue;
  @Prop trackColor: string = Theme.blueSoft;
  @Prop active: boolean = false;
  @Prop fault: boolean = false;

  private fillHeight(): number {
    return Math.max(4, 38 * Math.max(0, Math.min(100, this.percent)) / 100);
  }

  build() {
    Column({ space: 4 }) {
      Row({ space: 4 }) {
        Text(this.icon).fontSize(11)
        Text(this.label).fontSize(9).fontColor(Theme.text)
        Blank()
        Text(Math.round(this.percent) + '%')
          .fontSize(8)
          .fontColor(this.fault ? Theme.danger : this.fillColor)
      }
      .width('100%')

      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height(38)
          .backgroundColor(this.trackColor)
          .borderRadius(7)
        Column()
          .width('100%')
          .height(this.fillHeight())
          .backgroundColor(this.fillColor)
          .borderRadius(7)
          .opacity(this.fault ? 0.35 : 0.85)
        Text(this.valueText)
          .fontSize(8)
          .fontColor(Theme.text)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 2 })
      }
      .width('100%')
      .height(38)
    }
    .layoutWeight(1)
    .padding(7)
    .backgroundColor(Theme.card)
    .borderRadius(11)
    .border({
      width: this.fault || this.active ? 1 : 0,
      color: this.fault ? Theme.danger : this.fillColor
    })
    .onClick(() => {
      router.pushUrl({ url: 'pages/IrrigationPage' });
    })
  }
}

@Component
export struct TwinDeviceListRow {
  @Prop icon: string = '';
  @Prop name: string = '';
  @Prop typeLabel: string = '';
  @Prop status: string = '';
  @Prop stateColor: string = Theme.textSecondary;
  @Prop stateBg: string = '#F1F4F2';
  @Prop detail: string = '';
  @Prop fault: boolean = false;
  @Prop routeUrl: string = '';
  @Prop routeId: string = '';

  private open(): void {
    if (this.routeUrl.length === 0) {
      return;
    }
    if (this.routeId.length > 0) {
      router.pushUrl({ url: this.routeUrl, params: { id: this.routeId } });
    } else {
      router.pushUrl({ url: this.routeUrl });
    }
  }

  build() {
    Row({ space: 10 }) {
      Text(this.icon)
        .fontSize(19)
        .width(38)
        .height(38)
        .textAlign(TextAlign.Center)
        .backgroundColor(this.fault ? Theme.dangerSoft : this.stateBg)
        .borderRadius(11)

      Column({ space: 3 }) {
        Row({ space: 6 }) {
          Text(this.name)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.text)
          StatusTag({ text: this.status, color: this.stateColor, bgColor: this.stateBg })
        }
        .width('100%')

        Text(this.typeLabel + ' · ' + this.detail)
          .fontSize(9)
          .fontColor(this.fault ? Theme.danger : Theme.textSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text('›').fontSize(17).fontColor(Theme.textLight)
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .onClick(() => {
      this.open();
    })
  }
}

@Component
export struct TwinMetricCell {
  @Prop icon: string = '';
  @Prop label: string = '';
  @Prop value: string = '';
  @Prop unit: string = '';
  @Prop statusText: string = '';
  @Prop statusColor: string = Theme.success;
  @Prop statusBg: string = Theme.successSoft;

  build() {
    Column({ space: 5 }) {
      Row({ space: 4 }) {
        Text(this.icon).fontSize(12)
        Text(this.label).fontSize(9).fontColor(Theme.textSecondary).layoutWeight(1)
        if (this.statusText.length > 0) {
          Text(this.statusText)
            .fontSize(8)
            .fontColor(this.statusColor)
            .backgroundColor(this.statusBg)
            .borderRadius(6)
            .padding({ left: 5, right: 5, top: 1, bottom: 1 })
        }
      }
      .width('100%')

      Row({ space: 2 }) {
        Text(this.value).fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.text)
        Text(this.unit).fontSize(8).fontColor(Theme.textSecondary).margin({ bottom: 2 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)
    }
    .layoutWeight(1)
    .padding(9)
    .backgroundColor(Theme.surfaceAlt)
    .borderRadius(10)
  }
}
