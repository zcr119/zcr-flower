import { router } from '@kit.ArkUI';
import { AppCard, ScreenHeader, StatCell, StatusTag, eventBg, eventColor } from '../components/Common';
import {
  actionLabel,
  AutomationRule,
  compareSymbol,
  metricLabel,
  metricUnit,
  RunMode,
  runModeLabel,
  SystemEvent
} from '../models/Models';
import { AutomationService } from '../services/AutomationService';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Entry
@Component
struct AutomationPage {
  @StorageLink('ghVersion') version: number = 0;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  private enabledCount(): number {
    let count = 0;
    for (let i = 0; i < this.store.rules.length; i++) {
      if (this.store.rules[i].enabled) {
        count++;
      }
    }
    return count;
  }

  private totalTriggers(): number {
    let total = 0;
    for (let i = 0; i < this.store.rules.length; i++) {
      total += this.store.rules[i].triggerCount;
    }
    return total;
  }

  private sortedRules(): AutomationRule[] {
    const list = this.store.rules.slice();
    list.sort((a: AutomationRule, b: AutomationRule) => a.priority - b.priority);
    return list;
  }

  private deviceName(deviceId: string): string {
    const device = this.store.findDevice(deviceId);
    return device === null ? '未知设备' : device.name;
  }

  private conditionText(rule: AutomationRule): string {
    return metricLabel(rule.metric) + ' ' + compareSymbol(rule.operator) + ' ' +
      rule.threshold.toString() + ' ' + metricUnit(rule.metric);
  }

  private actionText(rule: AutomationRule): string {
    return actionLabel(rule.action) + ' ' + this.deviceName(rule.deviceId);
  }

  private recentTriggers(): SystemEvent[] {
    const list = this.store.events.filter((event: SystemEvent) => event.name.startsWith('规则触发'));
    return list.slice(0, 5);
  }

  private confirmDelete(rule: AutomationRule): void {
    AlertDialog.show({
      title: '删除规则',
      message: '确定删除「' + rule.name + '」吗？删除后该规则将不再执行。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Theme.danger,
        action: () => {
          AutomationService.removeRule(rule.id);
        }
      }
    });
  }

  @Builder
  addButton() {
    Text('＋')
      .fontSize(22)
      .fontColor(Color.White)
      .width(40)
      .height(40)
      .textAlign(TextAlign.Center)
      .backgroundColor(Theme.primary)
      .borderRadius(13)
      .onClick(() => {
        router.pushUrl({ url: 'pages/RuleEditPage' });
      })
  }

  @Builder
  ruleCard(rule: AutomationRule) {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Text(rule.name)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.text)
          .layoutWeight(1)
        Text('P' + rule.priority)
          .fontSize(9)
          .fontColor(rule.priority <= 2 ? Theme.danger : Theme.textSecondary)
          .backgroundColor(rule.priority <= 2 ? Theme.dangerSoft : '#F1F4F2')
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(7)
        Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
          .selectedColor(Theme.green)
          .onChange((value: boolean) => {
            AutomationService.setRuleEnabled(rule.id, value);
          })
      }
      .width('100%')

      Column({ space: 5 }) {
        Row({ space: 6 }) {
          Text('当').fontSize(10).fontColor(Theme.textLight).width(14)
          Text(this.conditionText(rule))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.primary)
        }
        .width('100%')
        Row({ space: 6 }) {
          Text('则').fontSize(10).fontColor(Theme.textLight).width(14)
          Text(this.actionText(rule))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.blue)
        }
        .width('100%')
      }
      .width('100%')
      .padding(10)
      .backgroundColor(Theme.mint)
      .borderRadius(11)
      .alignItems(HorizontalAlign.Start)

      Row({ space: 10 }) {
        Text('冷却 ' + rule.cooldownMinutes + ' 分钟').fontSize(9).fontColor(Theme.textLight)
        Text('已触发 ' + rule.triggerCount + ' 次').fontSize(9).fontColor(Theme.textLight)
        Blank()
        Text('编辑')
          .fontSize(10)
          .fontColor(Theme.blue)
          .onClick(() => {
            router.pushUrl({ url: 'pages/RuleEditPage', params: { id: rule.id } });
          })
        Text('删除')
          .fontSize(10)
          .fontColor(Theme.danger)
          .onClick(() => {
            this.confirmDelete(rule);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Theme.card)
    .borderRadius(18)
    .shadow({ radius: 14, color: '#0F1B2A10', offsetX: 0, offsetY: 5 })
  }

  build() {
    Column() {
      ScreenHeader({
        title: '自动化控制',
        subtitle: this.enabledCount() + ' 条规则启用 · 累计触发 ' + this.totalTriggers() + ' 次',
        showBack: true
      }) {
        this.addButton()
      }

      Scroll() {
        Column({ space: 14 }) {
          AppCard({ cardTitle: '自动化总开关', cardSubtitle: '关闭后所有规则立即停止执行' }) {
            Row({ space: 10 }) {
              Column({ space: 3 }) {
                Text(this.store.automationEnabled ? '自动化运行中' : '自动化已关闭')
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.store.automationEnabled ? Theme.success : Theme.textSecondary)
                Text('优先级数字越小越先执行；冷却时间内不会重复触发')
                  .fontSize(9)
                  .fontColor(Theme.textSecondary)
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

            if (this.store.mode !== RunMode.AUTO) {
              Row({ space: 8 }) {
                Text('⚠️').fontSize(15)
                Text('当前为' + runModeLabel(this.store.mode) + '，自动化规则不会执行。请到系统设置切换为自动模式。')
                  .fontSize(10)
                  .fontColor(Theme.warning)
                  .layoutWeight(1)
              }
              .width('100%')
              .padding(10)
              .backgroundColor(Theme.warningSoft)
              .borderRadius(10)
            }
          }

          Row() {
            StatCell({ label: '规则总数', value: this.store.rules.length.toString(), unit: '条', color: Theme.primary })
            Divider().vertical(true).height(30).color(Theme.border)
            StatCell({ label: '已启用', value: this.enabledCount().toString(), unit: '条', color: Theme.success })
            Divider().vertical(true).height(30).color(Theme.border)
            StatCell({ label: '累计触发', value: this.totalTriggers().toString(), unit: '次', color: Theme.blue })
          }
          .width('100%')
          .padding({ top: 14, bottom: 14 })
          .backgroundColor(Theme.card)
          .borderRadius(16)

          Row() {
            Text('规则列表').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.text)
            Blank()
            Text('按优先级排序').fontSize(9).fontColor(Theme.textLight)
          }
          .width('100%')
          .padding({ left: 2, right: 2 })

          if (this.sortedRules().length === 0) {
            Column({ space: 8 }) {
              Text('⚙️').fontSize(32)
              Text('暂无自动化规则').fontSize(12).fontColor(Theme.textSecondary)
              Text('点击右上角添加规则，实现环境自动控制').fontSize(10).fontColor(Theme.textLight)
            }
            .width('100%')
            .padding({ top: 30, bottom: 30 })
            .backgroundColor(Theme.card)
            .borderRadius(18)
          } else {
            ForEach(this.sortedRules(), (rule: AutomationRule) => {
              this.ruleCard(rule)
            }, (rule: AutomationRule) => rule.id + '-' + this.version)
          }

          AppCard({ cardTitle: '最近触发记录', cardSubtitle: '规则实际执行设备控制的记录' }) {
            if (this.recentTriggers().length === 0) {
              Text('暂无触发记录，仿真运行并满足条件后自动记录').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.recentTriggers(), (event: SystemEvent, index: number) => {
                Column({ space: 4 }) {
                  Row({ space: 8 }) {
                    Text('●').fontSize(8).fontColor(eventColor(event.level))
                    Text(event.name).fontSize(11).fontColor(Theme.text).layoutWeight(1)
                    Text(Formatter.time(event.createdAt)).fontSize(9).fontColor(Theme.textLight)
                  }
                  .width('100%')
                  Text(event.description).fontSize(9).fontColor(Theme.textSecondary).maxLines(2)
                  if (index < this.recentTriggers().length - 1) {
                    Divider().color(Theme.border)
                  }
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .padding({ top: 5, bottom: 5 })
              }, (event: SystemEvent) => event.id + '-' + this.version)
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
