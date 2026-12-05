import { promptAction } from '@kit.ArkUI';
import { AppCard, InfoRow, ScreenHeader, StatusTag } from '../components/Common';
import {
  RunMode,
  runModeDescription,
  runModeLabel,
  SelfTestResult
} from '../models/Models';
import { AppBootstrap } from '../services/AppBootstrap';
import { AuditService } from '../services/AuditService';
import { AutomationService } from '../services/AutomationService';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { SelfTestService } from '../services/SelfTestService';
import { SettingsService } from '../services/SettingsService';
import { Theme } from '../utils/Theme';

const SPEED_OPTIONS: number[] = [1, 5, 30, 120];

@Entry
@Component
struct SettingsPage {
  @StorageLink('ghVersion') version: number = 0;
  @State name: string = '';
  @State errorText: string = '';
  @State targetTemp: number = 24;
  @State targetHumidity: number = 65;
  @State targetCo2: number = 700;
  @State targetSoil: number = 60;
  @State tests: SelfTestResult[] = [];
  @State testsRan: boolean = false;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    this.name = this.store.greenhouseName;
    this.syncTargets();
  }

  private syncTargets(): void {
    this.targetTemp = this.store.climateTargets.temperature;
    this.targetHumidity = this.store.climateTargets.humidity;
    this.targetCo2 = this.store.climateTargets.co2;
    this.targetSoil = this.store.climateTargets.soilMoisture;
  }

  private saveName(): void {
    const trimmed = this.name.trim();
    if (trimmed.length === 0) {
      this.errorText = '温室名称不能为空';
      return;
    }
    if (trimmed.length > 20) {
      this.errorText = '温室名称不能超过 20 个字符';
      return;
    }
    this.errorText = '';
    this.store.greenhouseName = trimmed;
    GreenhouseStore.getInstance().greenhouseName = trimmed;
    AuditService.log('系统设置', '温室名称修改为「' + trimmed + '」');
    SettingsService.save().catch((error: Error) => {
      console.error('保存设置失败: ' + error.message);
    });
    GreenhouseStore.getInstance().bump();
    promptAction.showToast({ message: '温室名称已保存' });
  }

  private changeMode(mode: RunMode): void {
    if (this.store.mode === mode) {
      return;
    }
    this.store.mode = mode;
    GreenhouseStore.getInstance().mode = mode;
    AuditService.log('系统设置', '运行模式切换为' + runModeLabel(mode));
    SettingsService.save().catch((error: Error) => {
      console.error('保存运行模式失败: ' + error.message);
    });
    GreenhouseStore.getInstance().bump();
    promptAction.showToast({ message: '已切换为' + runModeLabel(mode) });
  }

  private setSpeed(speed: number): void {
    if (this.store.speed === speed) {
      return;
    }
    this.store.speed = speed;
    GreenhouseStore.getInstance().speed = speed;
    AuditService.log('系统设置', '仿真速度调整为 ' + speed + '×');
    SettingsService.save().catch((error: Error) => {
      console.error('保存仿真速度失败: ' + error.message);
    });
    GreenhouseStore.getInstance().bump();
  }

  private saveClimateTargets(): void {
    this.store.climateTargets.temperature = this.targetTemp;
    this.store.climateTargets.humidity = this.targetHumidity;
    this.store.climateTargets.co2 = this.targetCo2;
    this.store.climateTargets.soilMoisture = this.targetSoil;
    SettingsService.save().catch((error: Error) => {
      console.error('保存环境参数失败: ' + error.message);
    });
    AuditService.log('系统设置', '更新默认环境参数');
    GreenhouseStore.getInstance().bump();
    promptAction.showToast({ message: '默认环境参数已保存' });
  }

  private runTests(): void {
    this.tests = SelfTestService.run();
    this.testsRan = true;
  }

  private passedCount(): number {
    let count = 0;
    for (let i = 0; i < this.tests.length; i++) {
      if (this.tests[i].passed) {
        count++;
      }
    }
    return count;
  }

  private confirmReset(): void {
    AlertDialog.show({
      title: '重置全部数据',
      message: '将清空植物、设备、规则、历史记录与设置，并恢复初始示例数据。此操作不可恢复。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认重置',
        fontColor: Theme.danger,
        action: () => {
          AppBootstrap.resetData().then(() => {
            this.name = GreenhouseStore.getInstance().greenhouseName;
            this.syncTargets();
            this.tests = [];
            this.testsRan = false;
            promptAction.showToast({ message: '数据已重置为初始状态' });
          }).catch((error: Error) => {
            promptAction.showToast({ message: '重置失败：' + error.message });
          });
        }
      }
    });
  }

  @Builder
  modeOption(mode: RunMode) {
    Row({ space: 10 }) {
      Text(this.store.mode === mode ? '●' : '○')
        .fontSize(16)
        .fontColor(this.store.mode === mode ? Theme.primary : Theme.textLight)
      Column({ space: 2 }) {
        Text(runModeLabel(mode))
          .fontSize(13)
          .fontWeight(this.store.mode === mode ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.store.mode === mode ? Theme.primary : Theme.text)
        Text(runModeDescription(mode))
          .fontSize(9)
          .fontColor(Theme.textSecondary)
          .maxLines(2)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      if (this.store.mode === mode) {
        StatusTag({ text: '当前', color: Theme.primary, bgColor: Theme.greenSoft })
      }
    }
    .width('100%')
    .padding(10)
    .backgroundColor(this.store.mode === mode ? Theme.greenSoft : Theme.mint)
    .borderRadius(12)
    .onClick(() => {
      this.changeMode(mode);
    })
  }

  @Builder
  speedChip(speed: number) {
    Text(speed + '×')
      .layoutWeight(1)
      .textAlign(TextAlign.Center)
      .fontSize(12)
      .fontColor(this.store.speed === speed ? Color.White : Theme.textSecondary)
      .padding({ top: 8, bottom: 8 })
      .backgroundColor(this.store.speed === speed ? Theme.primary : Theme.mint)
      .borderRadius(10)
      .onClick(() => {
        this.setSpeed(speed);
      })
  }

  @Builder
  fieldLabel(label: string) {
    Text(label).fontSize(11).fontColor(Theme.textSecondary).width('100%')
  }

  build() {
    Column() {
      ScreenHeader({ title: '系统设置', subtitle: '温室配置、运行模式与数据管理', showBack: true })

      Scroll() {
        Column({ space: 14 }) {
          AppCard({ cardTitle: '温室名称', cardSubtitle: '显示在首页与系统状态中' }) {
            TextInput({ text: this.name, placeholder: '请输入温室名称' })
              .width('100%')
              .height(44)
              .backgroundColor(Theme.mint)
              .borderRadius(12)
              .fontSize(13)
              .maxLength(20)
              .onChange((value: string) => {
                this.name = value;
                this.errorText = '';
              })
            if (this.errorText.length > 0) {
              Text(this.errorText).fontSize(10).fontColor(Theme.danger)
            }
            Button('保存名称')
              .width('100%')
              .height(40)
              .backgroundColor(Theme.primary)
              .fontColor(Color.White)
              .fontSize(12)
              .borderRadius(11)
              .onClick(() => {
                this.saveName();
              })
          }

          AppCard({ cardTitle: '运行模式', cardSubtitle: '模式会实际影响设备控制与仿真行为' }) {
            this.modeOption(RunMode.MANUAL)
            this.modeOption(RunMode.AUTO)
            this.modeOption(RunMode.EXPERIMENT)
          }

          AppCard({ cardTitle: '自动化与通知' }) {
            Row() {
              Column({ space: 2 }) {
                Text('自动化总开关').fontSize(13).fontColor(Theme.text)
                Text('关闭后所有自动化规则与自动灌溉停止执行').fontSize(9).fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Toggle({ type: ToggleType.Switch, isOn: this.store.automationEnabled })
                .selectedColor(Theme.green)
                .onChange((value: boolean) => {
                  AutomationService.setAutomationEnabled(value);
                })
            }
            .width('100%')

            Divider().color(Theme.border)

            Row() {
              Column({ space: 2 }) {
                Text('异常通知').fontSize(13).fontColor(Theme.text)
                Text('环境异常与设备故障时在应用内弹出提示').fontSize(9).fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Toggle({ type: ToggleType.Switch, isOn: this.store.notificationsEnabled })
                .selectedColor(Theme.green)
                .onChange((value: boolean) => {
                  this.store.notificationsEnabled = value;
                  GreenhouseStore.getInstance().notificationsEnabled = value;
                  SettingsService.save().catch((error: Error) => {
                    console.error('保存通知设置失败: ' + error.message);
                  });
                  GreenhouseStore.getInstance().bump();
                })
            }
            .width('100%')
          }

          AppCard({ cardTitle: '仿真速度', cardSubtitle: '所有页面共享统一的仿真引擎与倍速' }) {
            Row({ space: 8 }) {
              ForEach(SPEED_OPTIONS, (speed: number) => {
                this.speedChip(speed)
              }, (speed: number) => speed.toString())
            }
            .width('100%')
            Text('当前速度 ' + this.store.speed + '× · 1× 表示每个仿真周期推进 1 仿真小时')
              .fontSize(9)
              .fontColor(Theme.textSecondary)
          }

          AppCard({ cardTitle: '默认环境参数', cardSubtitle: '仿真环境会向目标值靠拢，实验模式可快速调整' }) {
            Row() {
              Text('目标温度').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetTemp + ' ℃').fontSize(12).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetTemp, min: 15, max: 32, step: 1, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.warning)
              .onChange((value: number) => {
                this.targetTemp = Math.round(value);
              })

            Row() {
              Text('目标湿度').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetHumidity + ' %').fontSize(12).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetHumidity, min: 40, max: 90, step: 5, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.blue)
              .onChange((value: number) => {
                this.targetHumidity = Math.round(value);
              })

            Row() {
              Text('目标 CO₂').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetCo2 + ' ppm').fontSize(12).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetCo2, min: 400, max: 1500, step: 50, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.teal)
              .onChange((value: number) => {
                this.targetCo2 = Math.round(value);
              })

            Row() {
              Text('目标土壤湿度').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetSoil + ' %').fontSize(12).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetSoil, min: 30, max: 90, step: 5, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.green)
              .onChange((value: number) => {
                this.targetSoil = Math.round(value);
              })

            Button('保存默认参数')
              .width('100%')
              .height(40)
              .backgroundColor(Theme.greenSoft)
              .fontColor(Theme.primary)
              .fontSize(12)
              .borderRadius(11)
              .onClick(() => {
                this.saveClimateTargets();
              })
          }

          AppCard({ cardTitle: '逻辑自检', cardSubtitle: '在设备上执行规则边界、健康度、灌溉与模式权限测试' }) {
            Button('运行逻辑自检')
              .width('100%')
              .height(40)
              .backgroundColor(Theme.blueSoft)
              .fontColor(Theme.blue)
              .fontSize(12)
              .borderRadius(11)
              .onClick(() => {
                this.runTests();
              })
            if (this.testsRan) {
              Row({ space: 8 }) {
                StatusTag({
                  text: this.passedCount() === this.tests.length ? '全部通过' : '存在失败',
                  color: this.passedCount() === this.tests.length ? Theme.success : Theme.danger,
                  bgColor: this.passedCount() === this.tests.length ? Theme.successSoft : Theme.dangerSoft
                })
                Text('通过 ' + this.passedCount() + ' / ' + this.tests.length + ' 项')
                  .fontSize(10)
                  .fontColor(Theme.textSecondary)
              }
              .width('100%')
              ForEach(this.tests, (result: SelfTestResult, index: number) => {
                Column({ space: 3 }) {
                  Row({ space: 6 }) {
                    Text(result.passed ? '✓' : '✕')
                      .fontSize(11)
                      .fontColor(result.passed ? Theme.success : Theme.danger)
                    Text(result.name)
                      .fontSize(10)
                      .fontColor(Theme.text)
                      .layoutWeight(1)
                    Text(result.passed ? '通过' : '失败')
                      .fontSize(9)
                      .fontColor(result.passed ? Theme.success : Theme.danger)
                  }
                  .width('100%')
                  Text(result.detail).fontSize(9).fontColor(Theme.textLight)
                  if (index < this.tests.length - 1) {
                    Divider().color(Theme.border)
                  }
                }
                .width('100%')
                .padding({ top: 4, bottom: 4 })
                .alignItems(HorizontalAlign.Start)
              }, (result: SelfTestResult) => result.name)
            }
            Text('提示：自检仅验证纯逻辑函数，持久化与跨模块联动需在应用内实际操作验证。')
              .fontSize(9)
              .fontColor(Theme.textLight)
          }

          AppCard({ cardTitle: '数据管理', cardSubtitle: '重置会清空数据库并恢复示例数据' }) {
            InfoRow({ label: '植物品种', value: this.store.plants.length + ' 种' })
            InfoRow({ label: '环境历史采样', value: this.store.envHistory.length + ' 条' })
            InfoRow({ label: '灌溉记录', value: this.store.irrigationHistory.length + ' 条' })
            InfoRow({ label: '系统事件', value: this.store.events.length + ' 条' })
            Button('重置全部数据')
              .width('100%')
              .height(42)
              .backgroundColor(Theme.dangerSoft)
              .fontColor(Theme.danger)
              .fontSize(12)
              .borderRadius(11)
              .onClick(() => {
                this.confirmReset();
              })
          }

          AppCard({ cardTitle: '关于应用' }) {
            Row({ space: 10 }) {
              Text('🌿')
                .fontSize(26)
                .width(50)
                .height(50)
                .textAlign(TextAlign.Center)
                .backgroundColor(Theme.greenSoft)
                .borderRadius(14)
              Column({ space: 3 }) {
                Text('智能温室实验室').fontSize(15).fontWeight(FontWeight.Bold).fontColor(Theme.text)
                Text('Smart Greenhouse Laboratory').fontSize(9).fontColor(Theme.textSecondary)
                Text('植物生长与自动化控制系统 · v1.0.0').fontSize(9).fontColor(Theme.textSecondary)
                Text('作者：张晨蕊 · 学号：202403136').fontSize(9).fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            Text('本应用为 HarmonyOS 原生课程设计项目，全部数据由本地仿真引擎生成并持久化到本机数据库，不连接真实传感器、继电器或灌溉设备。')
              .fontSize(9)
              .fontColor(Theme.textSecondary)
              .lineHeight(15)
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
