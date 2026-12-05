import { router } from '@kit.ArkUI';
import { ScreenHeader, StatCell, StatusTag } from '../components/Common';
import { Device, DeviceRunState, deviceTypeLabel, RunMode, runModeDescription, runModeLabel } from '../models/Models';
import { DeviceService } from '../services/DeviceService';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Theme } from '../utils/Theme';

@Component
export struct DevicesPage {
  @StorageLink('ghVersion') version: number = 0;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  private modeIcon(): string {
    if (this.store.mode === RunMode.MANUAL) {
      return '🖐️';
    }
    if (this.store.mode === RunMode.EXPERIMENT) {
      return '🧪';
    }
    return '⚙️';
  }

  private modeDetail(): string {
    if (this.store.mode === RunMode.AUTO) {
      return this.store.automationEnabled ? '自动化规则执行中' : '自动化总开关已关闭';
    }
    return '自动化规则暂停执行';
  }

  private stateText(device: Device): string {
    if (device.fault) {
      return '故障';
    }
    if (device.isOn) {
      return '运行中';
    }
    return '待机';
  }

  private stateColor(device: Device): string {
    if (device.fault) {
      return Theme.danger;
    }
    if (device.isOn) {
      return Theme.success;
    }
    return Theme.textSecondary;
  }

  private stateBg(device: Device): string {
    if (device.fault) {
      return Theme.dangerSoft;
    }
    if (device.isOn) {
      return Theme.successSoft;
    }
    return '#F1F4F2';
  }

  @Builder
  deviceCard(device: Device) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Text(device.icon)
          .fontSize(24)
          .width(48)
          .height(48)
          .textAlign(TextAlign.Center)
          .backgroundColor(device.fault ? Theme.dangerSoft : (device.isOn ? Theme.greenSoft : Theme.mint))
          .borderRadius(15)

        Column({ space: 3 }) {
          Row({ space: 6 }) {
            Text(device.name)
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.text)
            StatusTag({
              text: this.stateText(device),
              color: this.stateColor(device),
              bgColor: this.stateBg(device)
            })
          }
          Text(deviceTypeLabel(device.type) + ' · ' + Math.round(device.power) + ' W · 健康 ' +
            Math.round(device.health) + '%')
            .fontSize(10)
            .fontColor(Theme.textSecondary)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Toggle({ type: ToggleType.Switch, isOn: device.isOn && !device.fault })
          .selectedColor(Theme.green)
          .enabled(!device.fault)
          .onChange((value: boolean) => {
            DeviceService.setOn(device.id, value, 'manual');
          })
      }
      .width('100%')

      if (device.fault) {
        Text('故障原因：' + device.faultReason)
          .fontSize(10)
          .fontColor(Theme.danger)
          .width('100%')
      } else {
        Row({ space: 8 }) {
          Text('累计运行 ' + Math.round(device.runMinutes / 60) + ' h')
            .fontSize(9)
            .fontColor(Theme.textLight)
          Blank()
          Text('能耗 ' + device.energyKwh.toFixed(2) + ' kWh')
            .fontSize(9)
            .fontColor(Theme.textLight)
          Text('详情 ›')
            .fontSize(11)
            .fontColor(Theme.green)
            .onClick(() => {
              router.pushUrl({ url: 'pages/DeviceDetailPage', params: { id: device.id } });
            })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Theme.card)
    .borderRadius(18)
    .border({ width: device.fault ? 1 : 0, color: Theme.dangerSoft })
    .shadow({ radius: 14, color: '#0F1B2A10', offsetX: 0, offsetY: 5 })
  }

  build() {
    Column() {
      ScreenHeader({
        title: '设备控制',
        subtitle: this.store.runningDeviceCount() + ' 台运行中 · ' + this.store.faultDeviceCount() + ' 台故障',
        showBack: false
      })

      Scroll() {
        Column({ space: 12 }) {
          Row({ space: 12 }) {
            Text(this.modeIcon()).fontSize(26)
            Column({ space: 3 }) {
              Text(runModeLabel(this.store.mode) + ' · ' + this.modeDetail())
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.text)
              Text(runModeDescription(this.store.mode))
                .fontSize(10)
                .fontColor(Theme.textSecondary)
                .maxLines(2)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            StatusTag({
              text: this.store.automationEnabled ? '自动化开' : '自动化关',
              color: this.store.automationEnabled ? Theme.success : Theme.textSecondary,
              bgColor: this.store.automationEnabled ? Theme.successSoft : '#F1F4F2'
            })
          }
          .width('100%')
          .padding(14)
          .backgroundColor(Theme.card)
          .borderRadius(16)
          .shadow({ radius: 12, color: '#0F1B2A10', offsetX: 0, offsetY: 4 })

          Row() {
            StatCell({ label: '运行中', value: this.store.runningDeviceCount().toString(), unit: '台', color: Theme.success })
            Divider().vertical(true).height(28).color(Theme.border)
            StatCell({
              label: '待机',
              value: (this.store.devices.length - this.store.runningDeviceCount() -
                this.store.faultDeviceCount()).toString(),
              unit: '台', color: Theme.textSecondary
            })
            Divider().vertical(true).height(28).color(Theme.border)
            StatCell({
              label: '故障', value: this.store.faultDeviceCount().toString(), unit: '台',
              color: this.store.faultDeviceCount() > 0 ? Theme.danger : Theme.success
            })
            Divider().vertical(true).height(28).color(Theme.border)
            StatCell({
              label: '总功率', value: Math.round(this.store.runningPower()).toString(),
              unit: 'W', color: Theme.primary
            })
          }
          .width('100%')
          .padding({ top: 12, bottom: 12 })
          .backgroundColor(Theme.card)
          .borderRadius(16)

          ForEach(this.store.devices, (device: Device) => {
            this.deviceCard(device)
          }, (device: Device) => device.id + '-' + this.version)

          Text('提示：自动模式下手动操作设备会进入 120 分钟仿真避让期，期间自动化不会覆盖手动操作')
            .fontSize(9)
            .fontColor(Theme.textLight)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: 4 })
        }
        .width('100%')
        .padding({ bottom: 24 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 14, right: 14 })
    .backgroundColor(Theme.bg)
  }
}
