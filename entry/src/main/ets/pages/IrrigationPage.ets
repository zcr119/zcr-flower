import { promptAction } from '@kit.ArkUI';
import { AppCard, ScreenHeader, StatusTag } from '../components/Common';
import { Device, IrrigationRecord } from '../models/Models';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { IrrigationService } from '../services/IrrigationService';
import { SettingsService } from '../services/SettingsService';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Entry
@Component
struct IrrigationPage {
  @StorageLink('ghVersion') version: number = 0;
  @State durationSec: number = 15;
  @State targetSoil: number = 65;
  @State autoThreshold: number = 35;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    this.durationSec = this.store.irrigationConfig.durationSec;
    this.targetSoil = this.store.irrigationConfig.targetSoil;
    this.autoThreshold = this.store.irrigationConfig.autoThreshold;
  }

  private pump(): Device | null {
    return this.store.findDevice('dev-irrigation-pump');
  }

  private pumpFault(): boolean {
    const device = this.pump();
    return device !== null && device.fault;
  }

  private startIrrigation(): void {
    const success = IrrigationService.startManual(this.durationSec, this.targetSoil);
    promptAction.showToast({ message: success ? '灌溉已启动' : '灌溉启动失败，请查看异常提示' });
  }

  private modeText(record: IrrigationRecord): string {
    return record.mode === 'manual' ? '手动' : '自动';
  }

  private resourceValue(isWater: boolean): number {
    return isWater ? this.store.resources.waterLiters : this.store.resources.nutrientLiters;
  }

  private resourceCapacity(isWater: boolean): number {
    return isWater ? this.store.resources.waterCapacity : this.store.resources.nutrientCapacity;
  }

  @Builder
  resourceBar(icon: string, label: string, color: string, isWater: boolean) {
    Column({ space: 6 }) {
      Row({ space: 8 }) {
        Text(icon).fontSize(16)
        Text(label).fontSize(12).fontColor(Theme.text)
        Blank()
        Text(Formatter.number(this.resourceValue(isWater), 1) + ' / ' +
          this.resourceCapacity(isWater) + ' L')
          .fontSize(11)
          .fontColor(Theme.textSecondary)
        Text(isWater ? '补水' : '补充')
          .fontSize(10)
          .fontColor(Color.White)
          .backgroundColor(color)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .borderRadius(8)
          .onClick(() => {
            if (isWater) {
              IrrigationService.refillWater();
              promptAction.showToast({ message: '蓄水箱已注满' });
            } else {
              IrrigationService.refillNutrient();
              promptAction.showToast({ message: '营养液已补充' });
            }
          })
      }
      .width('100%')
      Progress({ value: this.resourceValue(isWater), total: this.resourceCapacity(isWater), type: ProgressType.Linear })
        .width('100%')
        .height(8)
        .color(color)
        .backgroundColor('#EEF2EF')
    }
    .width('100%')
  }

  build() {
    Column() {
      ScreenHeader({
        title: '灌溉与营养',
        subtitle: '水量 ' + this.store.resources.waterLiters.toFixed(0) + ' L · 营养液 ' +
        this.store.resources.nutrientLiters.toFixed(1) + ' L',
        showBack: true
      })

      Scroll() {
        Column({ space: 14 }) {
          if (this.pumpFault()) {
            Row({ space: 8 }) {
              Text('⚠️').fontSize(16)
              Text('灌溉水泵处于故障状态，手动与自动灌溉均无法执行。请到设备详情完成检修。')
                .fontSize(10)
                .fontColor(Theme.danger)
                .layoutWeight(1)
            }
            .width('100%')
            .padding(12)
            .backgroundColor(Theme.dangerSoft)
            .borderRadius(12)
          }

          if (this.store.resources.waterLiters < 20) {
            Row({ space: 8 }) {
              Text('💧').fontSize(16)
              Text('蓄水量偏低，剩余 ' + this.store.resources.waterLiters.toFixed(1) +
                ' L，低于 5 L 时灌溉将被拒绝。')
                .fontSize(10)
                .fontColor(Theme.warning)
                .layoutWeight(1)
            }
            .width('100%')
            .padding(12)
            .backgroundColor(Theme.warningSoft)
            .borderRadius(12)
          }

          AppCard({ cardTitle: '水肥资源', cardSubtitle: '灌溉与营养液供给会实时消耗库存' }) {
            this.resourceBar('💧', '蓄水箱', Theme.blue, true)
            this.resourceBar('🧪', '营养液储罐', Theme.teal, false)
          }

          AppCard({ cardTitle: '手动灌溉', cardSubtitle: '设置时长与目标土壤湿度后启动' }) {
            Row({ space: 10 }) {
              Text(this.store.irrigationRunning ? '🚿' : '💤').fontSize(26)
              Column({ space: 3 }) {
                Text(this.store.irrigationRunning ? '灌溉进行中' : '灌溉待机')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.store.irrigationRunning ? Theme.blue : Theme.text)
                Text(this.store.irrigationRunning
                  ? '剩余 ' + this.store.irrigationSecondsRemaining + ' 秒 · 当前土壤湿度 ' +
                    Math.round(this.store.env.soilMoisture) + '%'
                  : '当前土壤湿度 ' + Math.round(this.store.env.soilMoisture) + '% · 目标 ' + this.targetSoil + '%')
                  .fontSize(10)
                  .fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              StatusTag({
                text: this.store.irrigationRunning ? '运行中' : '待机',
                color: this.store.irrigationRunning ? Theme.blue : Theme.textSecondary,
                bgColor: this.store.irrigationRunning ? Theme.blueSoft : '#F1F4F2'
              })
            }
            .width('100%')

            Row() {
              Text('灌溉时长').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.durationSec + ' 秒').fontSize(12).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.durationSec, min: 5, max: 60, step: 5, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.blue)
              .onChange((value: number) => {
                this.durationSec = Math.round(value);
              })

            Row() {
              Text('目标土壤湿度').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetSoil + '%').fontSize(12).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetSoil, min: 40, max: 90, step: 5, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.green)
              .onChange((value: number) => {
                this.targetSoil = Math.round(value);
                this.store.irrigationConfig.targetSoil = this.targetSoil;
              })

            Row({ space: 10 }) {
              Button('启动灌溉')
                .layoutWeight(1)
                .height(42)
                .backgroundColor(Theme.primary)
                .fontColor(Color.White)
                .fontSize(13)
                .borderRadius(12)
                .enabled(!this.pumpFault())
                .onClick(() => {
                  this.startIrrigation();
                })
              Button('停止灌溉')
                .layoutWeight(1)
                .height(42)
                .backgroundColor(Theme.dangerSoft)
                .fontColor(Theme.danger)
                .fontSize(13)
                .borderRadius(12)
                .onClick(() => {
                  IrrigationService.stopManual();
                  promptAction.showToast({ message: '灌溉已停止' });
                })
            }
            .width('100%')

            Text('灌溉会提升土壤湿度并消耗蓄水；当蓄水低于 5 L 或水泵故障时启动请求会被拒绝。')
              .fontSize(9)
              .fontColor(Theme.textLight)
          }

          AppCard({ cardTitle: '自动灌溉', cardSubtitle: '仅自动模式且自动化开启时生效' }) {
            Row() {
              Column({ space: 2 }) {
                Text('按土壤湿度自动灌溉').fontSize(13).fontColor(Theme.text)
                Text('湿度低于阈值时自动启动 20 秒灌溉，冷却 120 分钟').fontSize(9).fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Toggle({ type: ToggleType.Switch, isOn: this.store.irrigationConfig.autoEnabled })
                .selectedColor(Theme.green)
                .onChange((value: boolean) => {
                  IrrigationService.setAutoIrrigation(value);
                })
            }
            .width('100%')

            Row() {
              Text('触发阈值').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text('土壤湿度 < ' + this.autoThreshold + '%')
                .fontSize(12)
                .fontColor(Theme.primary)
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.autoThreshold, min: 25, max: 60, step: 5, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.green)
              .onChange((value: number, mode: SliderChangeMode) => {
                this.autoThreshold = Math.round(value);
                this.store.irrigationConfig.autoThreshold = this.autoThreshold;
                if (mode === SliderChangeMode.End) {
                  SettingsService.save().catch((error: Error) => {
                    console.error('保存灌溉设置失败: ' + error.message);
                  });
                }
              })
          }

          AppCard({ cardTitle: '灌溉记录', cardSubtitle: '最近 8 次实际灌溉操作' }) {
            if (this.store.irrigationHistory.length === 0) {
              Text('暂无灌溉记录，启动灌溉后将自动保存').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.store.irrigationHistory.slice(0, 8), (record: IrrigationRecord, index: number) => {
                Column({ space: 5 }) {
                  Row({ space: 8 }) {
                    Text(this.modeText(record))
                      .fontSize(9)
                      .fontColor(record.mode === 'manual' ? Theme.blue : Theme.green)
                      .backgroundColor(record.mode === 'manual' ? Theme.blueSoft : Theme.greenSoft)
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .borderRadius(7)
                    Text(Formatter.dateTime(record.startedAt)).fontSize(9).fontColor(Theme.textLight)
                    Blank()
                    Text(record.durationSec + ' 秒').fontSize(9).fontColor(Theme.textSecondary)
                    Text(record.waterUsed.toFixed(2) + ' L')
                      .fontSize(9)
                      .fontColor(Theme.blue)
                      .fontWeight(FontWeight.Medium)
                  }
                  .width('100%')
                  if (index < this.store.irrigationHistory.slice(0, 8).length - 1) {
                    Divider().color(Theme.border)
                  }
                }
                .width('100%')
                .padding({ top: 4, bottom: 4 })
              }, (record: IrrigationRecord) => record.id + '-' + this.version)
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
    .width('100%')
    .height('100%')
    .padding({ left: 14, right: 14 })
    .backgroundColor(Theme.bg)
  }
}
