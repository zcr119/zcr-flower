import { router, promptAction } from '@kit.ArkUI';
import { AppCard, InfoRow, ScreenHeader, StatusTag } from '../components/Common';
import {
  Device,
  DeviceRunState,
  DeviceType,
  deviceTypeLabel,
  OperationLog
} from '../models/Models';
import { DeviceService } from '../services/DeviceService';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Entry
@Component
struct DeviceDetailPage {
  @StorageLink('ghVersion') version: number = 0;
  @State deviceId: string = '';
  @State powerValue: number = 500;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    const params = router.getParams();
    if (params !== null && params !== undefined) {
      this.deviceId = (params as Record<string, string>)['id'];
      const device = this.store.findDevice(this.deviceId);
      if (device !== null) {
        this.powerValue = Math.round(device.power);
      }
    }
  }

  private device(): Device | null {
    return this.store.findDevice(this.deviceId);
  }

  private activeDevice(): Device {
    const device = this.store.findDevice(this.deviceId);
    if (device !== null) {
      return device;
    }
    return {
      id: '',
      name: '',
      type: DeviceType.FAN,
      icon: '⚙️',
      isOn: false,
      state: DeviceRunState.STANDBY,
      power: 0,
      health: 0,
      fault: false,
      runMinutes: 0,
      energyKwh: 0,
      faultReason: ''
    };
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

  private relatedLogs(device: Device): OperationLog[] {
    const logs = this.store.operations.filter((log: OperationLog) => log.description.indexOf(device.name) >= 0);
    return logs.slice(0, 5);
  }

  private confirmFault(): void {
    const device = this.device();
    if (device === null) {
      return;
    }
    AlertDialog.show({
      title: '模拟设备故障',
      message: '将把「' + device.name + '」置为故障状态并停止运行，用于验证故障保护逻辑。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '模拟故障',
        fontColor: Theme.danger,
        action: () => {
          DeviceService.simulateFault(this.deviceId, '用户手动模拟设备故障');
          promptAction.showToast({ message: '设备已模拟为故障状态' });
        }
      }
    });
  }

  build() {
    Column() {
      if (this.device() === null) {
        ScreenHeader({ title: '设备详情', showBack: true })
        Column({ space: 12 }) {
          Text('⚙️').fontSize(42)
          Text('未找到该设备').fontSize(13).fontColor(Theme.textSecondary)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        ScreenHeader({ title: '设备详情', subtitle: deviceTypeLabel(this.activeDevice().type), showBack: true })
        Scroll() {
          Column({ space: 14 }) {
            Row({ space: 14 }) {
              Text(this.activeDevice().icon)
                .fontSize(40)
                .width(78)
                .height(78)
                .textAlign(TextAlign.Center)
                .backgroundColor(this.activeDevice().fault ? Theme.dangerSoft : Theme.greenSoft)
                .borderRadius(20)
              Column({ space: 6 }) {
                Row({ space: 8 }) {
                  Text(this.activeDevice().name)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.text)
                  StatusTag({
                    text: this.stateText(this.activeDevice()),
                    color: this.stateColor(this.activeDevice()),
                    bgColor: this.stateBg(this.activeDevice())
                  })
                }
                Text(deviceTypeLabel(this.activeDevice().type) + ' · ' + this.activeDevice().id)
                  .fontSize(10)
                  .fontColor(Theme.textSecondary)
                Text('健康度 ' + Math.round(this.activeDevice().health) + '%')
                  .fontSize(10)
                  .fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Toggle({ type: ToggleType.Switch, isOn: this.activeDevice().isOn && !this.activeDevice().fault })
                .selectedColor(Theme.green)
                .enabled(!this.activeDevice().fault)
                .onChange((value: boolean) => {
                  DeviceService.setOn(this.deviceId, value, 'manual');
                })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.card)
            .borderRadius(20)
            .shadow({ radius: 14, color: '#0F1B2A10', offsetX: 0, offsetY: 5 })

            AppCard({ cardTitle: '设备状态', cardSubtitle: '设备状态会实时影响温室环境仿真' }) {
              Progress({ value: this.activeDevice().health, total: 100, type: ProgressType.Linear })
                .width('100%')
                .height(8)
                .color(this.activeDevice().health >= 60 ? Theme.green : Theme.warning)
                .backgroundColor('#EDF3EE')
              InfoRow({ label: '设备编号', value: this.activeDevice().id })
              InfoRow({ label: '设备类型', value: deviceTypeLabel(this.activeDevice().type) })
              InfoRow({ label: '运行状态', value: this.stateText(this.activeDevice()), valueColor: this.stateColor(this.activeDevice()) })
              InfoRow({ label: '额定功率', value: Math.round(this.activeDevice().power) + ' W' })
              InfoRow({ label: '健康度', value: Math.round(this.activeDevice().health) + ' %' })
              InfoRow({ label: '累计运行', value: Formatter.duration(this.activeDevice().runMinutes) })
              InfoRow({ label: '累计能耗', value: this.activeDevice().energyKwh.toFixed(2) + ' kWh' })
              if (this.activeDevice().fault) {
                InfoRow({ label: '故障原因', value: this.activeDevice().faultReason, valueColor: Theme.danger })
              }
            }

            AppCard({ cardTitle: '功率参数', cardSubtitle: '调整额定功率将影响能耗仿真（50~3000 W）' }) {
              Row() {
                Text('额定功率').fontSize(12).fontColor(Theme.textSecondary)
                Blank()
                Text(Math.round(this.powerValue) + ' W')
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.primary)
              }
              .width('100%')
              Slider({ value: this.powerValue, min: 50, max: 3000, step: 50, style: SliderStyle.OutSet })
                .width('100%')
                .selectedColor(Theme.green)
                .onChange((value: number) => {
                  this.powerValue = Math.round(value);
                })
              Button('应用功率参数')
                .width('100%')
                .height(40)
                .backgroundColor(Theme.greenSoft)
                .fontColor(Theme.primary)
                .fontSize(12)
                .borderRadius(11)
                .onClick(() => {
                  if (DeviceService.setPower(this.deviceId, this.powerValue)) {
                    promptAction.showToast({ message: '功率已更新' });
                  } else {
                    promptAction.showToast({ message: '功率未变化' });
                  }
                })
            }

            AppCard({ cardTitle: '故障模拟与维护', cardSubtitle: '验证设备故障时的保护与自动化避让' }) {
              if (this.activeDevice().fault) {
                Text('设备当前处于故障状态，自动化规则不会执行该设备的动作。完成检修后恢复运行。')
                  .fontSize(11)
                  .fontColor(Theme.danger)
                Button('完成检修并恢复')
                  .width('100%')
                  .height(42)
                  .backgroundColor(Theme.primary)
                  .fontColor(Color.White)
                  .fontSize(13)
                  .borderRadius(12)
                  .onClick(() => {
                    DeviceService.repair(this.deviceId);
                    promptAction.showToast({ message: '设备已修复' });
                  })
              } else {
                Text('模拟故障将立即停止设备运行并产生告警，用于测试系统的故障保护能力。')
                  .fontSize(11)
                  .fontColor(Theme.textSecondary)
                Button('模拟设备故障')
                  .width('100%')
                  .height(42)
                  .backgroundColor(Theme.dangerSoft)
                  .fontColor(Theme.danger)
                  .fontSize(13)
                  .borderRadius(12)
                  .onClick(() => {
                    this.confirmFault();
                  })
              }
            }

            AppCard({ cardTitle: '相关操作记录', cardSubtitle: '最近 5 条设备操作' }) {
              if (this.relatedLogs(this.activeDevice()).length === 0) {
                Text('暂无该设备的操作记录').fontSize(11).fontColor(Theme.textSecondary)
              } else {
                ForEach(this.relatedLogs(this.activeDevice()), (log: OperationLog, index: number) => {
                  Column({ space: 5 }) {
                    Row() {
                      Text(log.category)
                        .fontSize(9)
                        .fontColor(Theme.green)
                        .backgroundColor(Theme.greenSoft)
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                        .borderRadius(7)
                      Blank()
                      Text(Formatter.dateTime(log.createdAt)).fontSize(9).fontColor(Theme.textLight)
                    }
                    .width('100%')
                    Text(log.description).fontSize(10).fontColor(Theme.text)
                    if (index < this.relatedLogs(this.activeDevice()).length - 1) {
                      Divider().color(Theme.border)
                    }
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Start)
                  .padding({ top: 4, bottom: 4 })
                }, (log: OperationLog) => log.id + '-' + this.version)
              }
            }
          }
          .width('100%')
          .padding({ bottom: 24 })
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 14, right: 14 })
    .backgroundColor(Theme.bg)
  }
}
