import { ActionTile, AppCard, ScreenHeader, StatusTag } from '../components/Common';
import { AutomationRule, OperationLog, runModeLabel } from '../models/Models';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Component
export struct MorePage {
  @StorageLink('ghVersion') version: number = 0;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  build() {
    Column() {
      ScreenHeader({ title: '控制中心', subtitle: '全部功能模块与系统状态', showBack: false })

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 12 }) {
            Row() {
              Column({ space: 3 }) {
                Text(this.store.greenhouseName)
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
                Text(runModeLabel(this.store.mode) + ' · ' + this.store.speed + '× 仿真倍速')
                  .fontSize(11)
                  .fontColor('#DCEDC8')
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              StatusTag({
                text: this.store.automationEnabled ? '自动化开' : '自动化关',
                color: '#FFFFFF',
                bgColor: '#26FFFFFF'
              })
            }
            .width('100%')

            Row({ space: 16 }) {
              Column({ space: 1 }) {
                Text(this.store.plants.length.toString()).fontSize(20).fontWeight(FontWeight.Bold).fontColor(Color.White)
                Text('植物品种').fontSize(9).fontColor('#C8E6C9')
              }
              Column({ space: 1 }) {
                Text(this.store.runningDeviceCount().toString()).fontSize(20).fontWeight(FontWeight.Bold).fontColor(Color.White)
                Text('运行设备').fontSize(9).fontColor('#C8E6C9')
              }
              Column({ space: 1 }) {
                Text(this.store.rules.filter((rule: AutomationRule) => rule.enabled).length.toString())
                  .fontSize(20).fontWeight(FontWeight.Bold).fontColor(Color.White)
                Text('启用规则').fontSize(9).fontColor('#C8E6C9')
              }
              Column({ space: 1 }) {
                Text(Formatter.number(this.store.totalEnergyKwh(), 1)).fontSize(20)
                  .fontWeight(FontWeight.Bold).fontColor(Color.White)
                Text('累计能耗 kWh').fontSize(9).fontColor('#C8E6C9')
              }
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(20)
          .linearGradient({ angle: 140, colors: [['#1B5E20', 0.0], ['#2E7D32', 0.55], ['#4CAF50', 1.0]] })

          AppCard({ cardTitle: '功能模块', cardSubtitle: '温室控制与实验室功能' }) {
            ActionTile({
              icon: '🏡', title: '数字孪生温室', subtitle: '设备、植物与环境实时映射',
              routeUrl: 'pages/DigitalTwinPage', accent: Theme.green
            })
            ActionTile({
              icon: '⚙️', title: '自动化控制', subtitle: '阈值规则、优先级与冷却时间',
              routeUrl: 'pages/AutomationPage', accent: Theme.primary
            })
            ActionTile({
              icon: '🚰', title: '灌溉与营养管理', subtitle: '水肥余量、定时灌溉与记录',
              routeUrl: 'pages/IrrigationPage', accent: Theme.blue
            })
            ActionTile({
              icon: '🧪', title: '生长实验室', subtitle: '环境实验、生长预测与对比',
              routeUrl: 'pages/GrowthLabPage', accent: Theme.teal
            })
            ActionTile({
              icon: '📊', title: '数据统计', subtitle: '历史曲线、能耗与实验报告',
              routeUrl: 'pages/StatisticsPage', accent: Theme.purple
            })
            ActionTile({
              icon: '⚙️', title: '系统设置', subtitle: '温室名称、运行模式与数据管理',
              routeUrl: 'pages/SettingsPage', accent: Theme.primary
            })
          }

          AppCard({ cardTitle: '最近操作', cardSubtitle: '本地操作日志' }) {
            if (this.store.operations.length === 0) {
              Text('暂无操作记录').fontSize(11).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.store.operations.slice(0, 5), (log: OperationLog, index: number) => {
                Column({ space: 6 }) {
                  Row({ space: 8 }) {
                    Text(log.category)
                      .fontSize(9)
                      .fontColor(Theme.green)
                      .backgroundColor(Theme.greenSoft)
                      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                      .borderRadius(7)
                    Text(Formatter.time(log.createdAt)).fontSize(9).fontColor(Theme.textLight)
                  }
                  Text(log.description)
                    .fontSize(11)
                    .fontColor(Theme.text)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  if (index < 4) {
                    Divider().color(Theme.border)
                  }
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .padding({ top: 5, bottom: 5 })
              }, (log: OperationLog) => log.id + '-' + this.version)
            }
          }

          Text('智能温室实验室 v1.0.0 · 本地仿真数据')
            .fontSize(9)
            .fontColor(Theme.textLight)
            .width('100%')
            .textAlign(TextAlign.Center)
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
