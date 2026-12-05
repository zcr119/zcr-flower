import { router } from '@kit.ArkUI';
import {
  ActionTile,
  AppCard,
  MetricTile,
  StatCell,
  StatusTag,
  eventBg,
  eventColor,
  healthBg,
  healthColor
} from '../components/Common';
import { AlertBanner, DashboardStat, DeviceStatusDot, ResourceMeter, ScoreRing } from '../components/DashboardWidgets';
import {
  DashboardAlert,
  DashboardService,
  DashboardSummary
} from '../services/DashboardService';
import {
  Device,
  eventLevelLabel,
  metricIcon,
  metricLabel,
  MetricType,
  metricUnit,
  metricValue,
  Plant,
  runModeShortLabel
} from '../models/Models';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Component
export struct DashboardPage {
  @StorageLink('ghVersion') version: number = 0;
  @StorageLink('ghSnapshot') @Watch('onStoreChanged') store: GreenhouseStore = GreenhouseStore.getInstance();
  @State dashboard: DashboardSummary = DashboardService.summary(GreenhouseStore.getInstance());

  aboutToAppear(): void {
    this.refreshDashboard();
  }

  private onStoreChanged(): void {
    this.refreshDashboard();
  }

  private refreshDashboard(): void {
    this.dashboard = DashboardService.summary(this.store);
  }

  private scoreColor(score: number): string {
    if (score >= 85) {
      return Theme.success;
    }
    if (score >= 70) {
      return Theme.green;
    }
    if (score >= 55) {
      return Theme.warning;
    }
    return Theme.danger;
  }

  private scoreSoft(score: number): string {
    if (score >= 85) {
      return Theme.successSoft;
    }
    if (score >= 70) {
      return Theme.greenSoft;
    }
    if (score >= 55) {
      return Theme.warningSoft;
    }
    return Theme.dangerSoft;
  }

  private heroScoreColor(score: number): string {
    if (score >= 85) {
      return '#A5D6A7';
    }
    if (score >= 70) {
      return '#C5E1A5';
    }
    if (score >= 55) {
      return '#FFE082';
    }
    return '#FFAB91';
  }

  private metricMin(metric: MetricType): number {
    if (metric === MetricType.TEMPERATURE) {
      return 15;
    }
    if (metric === MetricType.HUMIDITY) {
      return 40;
    }
    if (metric === MetricType.LIGHT) {
      return 10000;
    }
    if (metric === MetricType.CO2) {
      return 400;
    }
    if (metric === MetricType.SOIL_MOISTURE) {
      return 35;
    }
    return 15;
  }

  private metricMax(metric: MetricType): number {
    if (metric === MetricType.TEMPERATURE) {
      return 32;
    }
    if (metric === MetricType.HUMIDITY) {
      return 85;
    }
    if (metric === MetricType.LIGHT) {
      return 75000;
    }
    if (metric === MetricType.CO2) {
      return 1200;
    }
    if (metric === MetricType.SOIL_MOISTURE) {
      return 85;
    }
    return 28;
  }

  private metricText(metric: MetricType): string {
    if (this.store.isSensorFault(metric)) {
      return '--';
    }
    const value = metricValue(this.store.env, metric);
    if (metric === MetricType.LIGHT) {
      return Formatter.light(value);
    }
    if (metric === MetricType.CO2 || metric === MetricType.SOIL_MOISTURE) {
      return Math.round(value).toString();
    }
    return value.toFixed(1);
  }

  private metricStatus(metric: MetricType): string {
    if (this.store.isSensorFault(metric)) {
      return '异常';
    }
    const value = metricValue(this.store.env, metric);
    if (metric === MetricType.LIGHT) {
      const hour = new Date(this.store.simTimeMs).getHours();
      if (hour < 6 || hour >= 18) {
        return '夜间';
      }
    }
    if (value < this.metricMin(metric)) {
      return '偏低';
    }
    if (value > this.metricMax(metric)) {
      return '偏高';
    }
    return '正常';
  }

  private statusColor(status: string): string {
    if (status === '正常') {
      return Theme.success;
    }
    if (status === '夜间') {
      return Theme.blue;
    }
    if (status === '异常') {
      return Theme.danger;
    }
    return Theme.warning;
  }

  private statusBg(status: string): string {
    if (status === '正常') {
      return Theme.successSoft;
    }
    if (status === '夜间') {
      return Theme.blueSoft;
    }
    if (status === '异常') {
      return Theme.dangerSoft;
    }
    return Theme.warningSoft;
  }

  private metricAccent(metric: MetricType): string {
    if (metric === MetricType.TEMPERATURE) {
      return Theme.warning;
    }
    if (metric === MetricType.HUMIDITY) {
      return Theme.blue;
    }
    if (metric === MetricType.LIGHT) {
      return '#F9A825';
    }
    if (metric === MetricType.CO2) {
      return Theme.teal;
    }
    if (metric === MetricType.SOIL_MOISTURE) {
      return Theme.green;
    }
    return '#8D6E63';
  }

  private automationColor(status: string): string {
    if (status === '运行中') {
      return Theme.success;
    }
    return Theme.warning;
  }

  private automationBg(status: string): string {
    if (status === '运行中') {
      return Theme.successSoft;
    }
    return Theme.warningSoft;
  }

  private lastTriggerText(): string {
    const at = this.dashboard.automation.lastTriggerAt;
    return at > 0 ? Formatter.dateTime(at) : '尚未触发';
  }

  @Builder
  heroBlock() {
    Column({ space: 14 }) {
      Row() {
        Row({ space: 10 }) {
          Text('🌿')
            .fontSize(27)
            .width(48)
            .height(48)
            .textAlign(TextAlign.Center)
            .backgroundColor('#22FFFFFF')
            .borderRadius(15)
          Column({ space: 3 }) {
            Text(this.store.greenhouseName)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
            Row({ space: 6 }) {
              Text('●').fontSize(9).fontColor('#A5D6A7')
              Text('系统运行中 · ' + runModeShortLabel(this.store.mode) + '模式')
                .fontSize(11)
                .fontColor('#DCEDC8')
            }
          }
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)

        Text('⚙️')
          .fontSize(20)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .backgroundColor('#22FFFFFF')
          .borderRadius(12)
          .onClick(() => {
            router.pushUrl({ url: 'pages/SettingsPage' });
          })
      }
      .width('100%')

      Row({ space: 12 }) {
        Column({ space: 8 }) {
          Row({ space: 6 }) {
            Text('温室整体健康').fontSize(12).fontColor('#DCEDC8')
            StatusTag({
              text: this.dashboard.overallLevel,
              color: '#FFFFFF',
              bgColor: '#26FFFFFF'
            })
          }
          Text(this.dashboard.overallAdvice)
            .fontSize(11)
            .fontColor('#DCEDC8')
            .lineHeight(17)
            .maxLines(3)
          Text(Formatter.dateTime(this.store.simTimeMs) + ' · 仿真 ' + this.store.speed + '×')
            .fontSize(10)
            .fontColor('#B9D8B9')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        ScoreRing({
          score: this.dashboard.overallScore,
          ringSize: 94,
          color: this.heroScoreColor(this.dashboard.overallScore),
          trackColor: '#24FFFFFF',
          textColor: '#FFFFFF',
          labelColor: '#C8E6C9',
          label: '综合评分'
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 6 }) {
        Text('环境 ' + this.dashboard.environmentScore)
          .fontSize(9)
          .fontColor('#E8F5E9')
          .backgroundColor('#1AFFFFFF')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(9)
        Text('植物 ' + this.dashboard.plantScore)
          .fontSize(9)
          .fontColor('#E8F5E9')
          .backgroundColor('#1AFFFFFF')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(9)
        Text('设备 ' + this.dashboard.deviceScore)
          .fontSize(9)
          .fontColor('#E8F5E9')
          .backgroundColor('#1AFFFFFF')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(9)
        Text('资源 ' + this.dashboard.resourceScore + '%')
          .fontSize(9)
          .fontColor('#E8F5E9')
          .backgroundColor('#1AFFFFFF')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(9)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .borderRadius(24)
    .linearGradient({
      angle: 140,
      colors: [[Theme.primaryDeep, 0.0], [Theme.primary, 0.5], [Theme.green, 1.0]]
    })
    .shadow({ radius: 20, color: '#1B5E2038', offsetX: 0, offsetY: 9 })
  }

  @Builder
  alertBlock() {
    if (this.dashboard.alertCount > 0) {
      AlertBanner({
        icon: this.dashboard.dangerCount > 0 ? '🚨' : '⚠️',
        title: '待处理异常 ' + this.dashboard.alertCount + ' 条',
        detail: this.dashboard.alerts[0].name + '：' + this.dashboard.alerts[0].description,
        extra: eventLevelLabel(this.dashboard.alerts[0].level),
        color: eventColor(this.dashboard.alerts[0].level),
        bgColor: eventBg(this.dashboard.alerts[0].level)
      })
    } else {
      AlertBanner({
        icon: '✅',
        title: '环境运行平稳',
        detail: '当前没有未处理异常，设备与自动化状态正常。',
        extra: '',
        color: Theme.success,
        bgColor: Theme.successSoft
      })
    }
  }

  @Builder
  overviewBlock() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        DashboardStat({
          icon: '🌡️',
          label: '环境评分',
          value: this.dashboard.environmentScore.toString(),
          unit: '分',
          hint: this.dashboard.plant.species > 0 ? '植物适宜度均值' : '暂无植物',
          color: this.scoreColor(this.dashboard.environmentScore),
          bgColor: this.scoreSoft(this.dashboard.environmentScore)
        })
        DashboardStat({
          icon: '🪴',
          label: '植物健康',
          value: this.dashboard.plantScore.toString(),
          unit: '分',
          hint: this.dashboard.plant.species + ' 种 · ' + this.dashboard.plant.quantity + ' 株',
          color: this.scoreColor(this.dashboard.plantScore),
          bgColor: this.scoreSoft(this.dashboard.plantScore)
        })
      }
      .width('100%')

      Row({ space: 10 }) {
        DashboardStat({
          icon: '⚙️',
          label: '设备健康',
          value: this.dashboard.deviceScore.toString(),
          unit: '分',
          hint: this.dashboard.devices.running + ' 运行 · ' + this.dashboard.devices.fault + ' 故障',
          color: this.scoreColor(this.dashboard.deviceScore),
          bgColor: this.scoreSoft(this.dashboard.deviceScore)
        })
        DashboardStat({
          icon: '💧',
          label: '资源保障',
          value: this.dashboard.resourceScore.toString(),
          unit: '%',
          hint: '水 ' + this.dashboard.resources.waterPercent + '% · 肥 ' +
            this.dashboard.resources.nutrientPercent + '%',
          color: this.scoreColor(this.dashboard.resourceScore),
          bgColor: this.scoreSoft(this.dashboard.resourceScore)
        })
      }
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  metricTile(metric: MetricType) {
    MetricTile({
      label: metricLabel(metric),
      value: this.metricText(metric),
      unit: metricUnit(metric),
      icon: metricIcon(metric),
      accentColor: this.metricAccent(metric),
      statusText: this.metricStatus(metric),
      statusColor: this.statusColor(this.metricStatus(metric)),
      statusBg: this.statusBg(this.metricStatus(metric))
    })
  }

  @Builder
  metricRow(left: MetricType, right: MetricType) {
    Row({ space: 12 }) {
      this.metricTile(left)
      this.metricTile(right)
    }
    .width('100%')
  }

  @Builder
  sectionTitle(title: string, subtitle: string) {
    Row() {
      Column({ space: 2 }) {
        Text(title).fontSize(16).fontWeight(FontWeight.Bold).fontColor(Theme.text)
        Text(subtitle).fontSize(10).fontColor(Theme.textSecondary)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text('实时')
        .fontSize(9)
        .fontColor(Theme.green)
        .backgroundColor(Theme.greenSoft)
        .padding({ left: 7, right: 7, top: 3, bottom: 3 })
        .borderRadius(8)
    }
    .width('100%')
    .padding({ left: 2, right: 2 })
  }

  @Builder
  resourceBlock() {
    AppCard({ cardTitle: '资源与能耗', cardSubtitle: '水量、营养液与电力实时统计' }) {
      ResourceMeter({
        icon: '💧',
        label: '蓄水箱',
        valueText: Formatter.number(this.dashboard.resources.waterLiters, 1) + ' / ' +
          this.dashboard.resources.waterCapacity + ' L',
        percent: this.dashboard.resources.waterPercent,
        color: Theme.blue,
        softColor: Theme.blueSoft
      })
      ResourceMeter({
        icon: '🧪',
        label: '营养液',
        valueText: Formatter.number(this.dashboard.resources.nutrientLiters, 1) + ' / ' +
          this.dashboard.resources.nutrientCapacity + ' L',
        percent: this.dashboard.resources.nutrientPercent,
        color: Theme.teal,
        softColor: Theme.tealSoft
      })

      Divider().color(Theme.border)

      Row() {
        StatCell({
          label: '实时功率',
          value: Math.round(this.dashboard.resources.currentPower).toString(),
          unit: 'W',
          color: Theme.primary
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '累计能耗',
          value: this.dashboard.resources.totalEnergyKwh.toFixed(1),
          unit: 'kWh',
          color: Theme.purple
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '运行设备',
          value: this.dashboard.devices.running.toString(),
          unit: '台',
          color: Theme.success
        })
      }
      .width('100%')

      Row({ space: 8 }) {
        DeviceStatusDot({ label: '运行', value: this.dashboard.devices.running, color: Theme.success })
        DeviceStatusDot({ label: '待机', value: this.dashboard.devices.standby, color: Theme.textLight })
        DeviceStatusDot({
          label: '故障',
          value: this.dashboard.devices.fault,
          color: this.dashboard.devices.fault > 0 ? Theme.danger : Theme.success
        })
      }
      .width('100%')
    }
  }

  @Builder
  plantBlock() {
    AppCard({ cardTitle: '植物健康', cardSubtitle: '健康分级、生长阶段与实时进度' }) {
      Row() {
        StatCell({
          label: '健康',
          value: this.dashboard.plant.healthy.toString(),
          unit: '种',
          color: Theme.success
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '亚健康',
          value: this.dashboard.plant.subHealthy.toString(),
          unit: '种',
          color: Theme.warning
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '受胁迫',
          value: this.dashboard.plant.stressed.toString(),
          unit: '种',
          color: Theme.danger
        })
      }
      .width('100%')

      Text('平均健康度 ' + this.dashboard.plant.averageHealth + '% · 共 ' +
        this.dashboard.plant.species + ' 种 / ' + this.dashboard.plant.quantity + ' 株 · 生长中 ' +
        this.dashboard.plant.growingSpecies + ' 种 · 已成熟 ' + this.dashboard.plant.matureSpecies + ' 种')
        .fontSize(10)
        .fontColor(Theme.textSecondary)

      Divider().color(Theme.border)

      ForEach(this.store.plants.slice(0, 3), (plant: Plant) => {
        Row({ space: 10 }) {
          Text(plant.icon).fontSize(20)
          Column({ space: 4 }) {
            Row({ space: 6 }) {
              Text(plant.name).fontSize(12).fontColor(Theme.text).fontWeight(FontWeight.Medium)
              Text(plant.stage).fontSize(9).fontColor(Theme.green)
            }
            Progress({ value: plant.progress, total: 100, type: ProgressType.Linear })
              .width('100%')
              .height(5)
              .color(Theme.green)
              .backgroundColor('#EDF3EE')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          Text(Math.round(plant.progress).toString() + '%')
            .fontSize(11)
            .fontColor(Theme.textSecondary)
          StatusTag({
            text: Math.round(plant.health).toString(),
            color: healthColor(plant.health),
            bgColor: healthBg(plant.health)
          })
        }
        .width('100%')
      }, (plant: Plant) => plant.id + '-' + this.version)
    }
  }

  @Builder
  automationBlock() {
    AppCard({ cardTitle: '自动化运行', cardSubtitle: '规则、触发与模式状态' }) {
      Row({ space: 8 }) {
        StatusTag({
          text: this.dashboard.automation.status,
          color: this.automationColor(this.dashboard.automation.status),
          bgColor: this.automationBg(this.dashboard.automation.status)
        })
        Text(this.dashboard.automation.enabledRules + ' 条启用规则')
          .fontSize(10)
          .fontColor(Theme.textSecondary)
          .layoutWeight(1)
        Text('管理 ›')
          .fontSize(10)
          .fontColor(Theme.green)
          .onClick(() => {
            router.pushUrl({ url: 'pages/AutomationPage' });
          })
      }
      .width('100%')

      Row() {
        StatCell({
          label: '启用规则',
          value: this.dashboard.automation.enabledRules.toString(),
          unit: '条',
          color: Theme.primary
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '累计触发',
          value: this.dashboard.automation.totalTriggers.toString(),
          unit: '次',
          color: Theme.blue
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '规则总数',
          value: this.dashboard.automation.totalRules.toString(),
          unit: '条',
          color: Theme.textSecondary
        })
      }
      .width('100%')

      Text('最近触发：' + this.lastTriggerText())
        .fontSize(9)
        .fontColor(Theme.textLight)

      if (this.dashboard.automation.status !== '运行中') {
        Text('当前自动化未处于运行状态：' + this.dashboard.automation.status + '。请检查运行模式与自动化总开关。')
          .fontSize(9)
          .fontColor(Theme.warning)
          .width('100%')
          .padding(9)
          .backgroundColor(Theme.warningSoft)
          .borderRadius(10)
      }
    }
  }

  @Builder
  eventBlock() {
    AppCard({ cardTitle: '实时异常', cardSubtitle: '未处理的告警与异常' }) {
      if (this.dashboard.alertCount === 0) {
        Row({ space: 8 }) {
          Text('✅').fontSize(16)
          Text('当前环境运行平稳，无未处理异常').fontSize(12).fontColor(Theme.textSecondary)
        }
        .width('100%')
        .padding({ top: 4, bottom: 4 })
      } else {
        Row({ space: 8 }) {
          Text(this.dashboard.alertCount + ' 条待处理').fontSize(10).fontColor(Theme.warning)
          Blank()
          if (this.dashboard.dangerCount > 0) {
            Text(this.dashboard.dangerCount + ' 条严重')
              .fontSize(9)
              .fontColor(Theme.danger)
              .backgroundColor(Theme.dangerSoft)
              .padding({ left: 7, right: 7, top: 3, bottom: 3 })
              .borderRadius(8)
          }
        }
        .width('100%')

        ForEach(this.dashboard.alerts, (alert: DashboardAlert) => {
          Row({ space: 10 }) {
            Text('●').fontSize(9).fontColor(eventColor(alert.level))
            Column({ space: 2 }) {
              Row({ space: 6 }) {
                Text(alert.name).fontSize(12).fontColor(Theme.text).fontWeight(FontWeight.Medium)
                StatusTag({
                  text: eventLevelLabel(alert.level),
                  color: eventColor(alert.level),
                  bgColor: eventBg(alert.level)
                })
              }
              Text(alert.description)
                .fontSize(10)
                .fontColor(Theme.textSecondary)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Text(Formatter.time(alert.createdAt)).fontSize(9).fontColor(Theme.textLight)
          }
          .width('100%')
          .padding(10)
          .backgroundColor(eventBg(alert.level))
          .borderRadius(12)
        }, (alert: DashboardAlert) => alert.id + '-' + this.version)
      }
    }
  }

  @Builder
  shortcutBlock() {
    AppCard({ cardTitle: '快捷入口', cardSubtitle: '常用控制与实验功能' }) {
      Row({ space: 10 }) {
        Column() {
          ActionTile({
            icon: '⚙️',
            title: '自动化控制',
            subtitle: '规则与阈值',
            routeUrl: 'pages/AutomationPage',
            accent: Theme.primary
          })
        }
        .layoutWeight(1)

        Column() {
          ActionTile({
            icon: '🚰',
            title: '灌溉管理',
            subtitle: '水肥与记录',
            routeUrl: 'pages/IrrigationPage',
            accent: Theme.blue
          })
        }
        .layoutWeight(1)
      }
      .width('100%')

      Row({ space: 10 }) {
        Column() {
          ActionTile({
            icon: '🧪',
            title: '生长实验室',
            subtitle: '环境对比实验',
            routeUrl: 'pages/GrowthLabPage',
            accent: Theme.teal
          })
        }
        .layoutWeight(1)

        Column() {
          ActionTile({
            icon: '📊',
            title: '数据统计',
            subtitle: '趋势与报告',
            routeUrl: 'pages/StatisticsPage',
            accent: Theme.purple
          })
        }
        .layoutWeight(1)
      }
      .width('100%')

      Row({ space: 10 }) {
        Column() {
          ActionTile({
            icon: '🏡',
            title: '数字孪生温室',
            subtitle: '设备、植物与环境的实时场景映射',
            routeUrl: 'pages/DigitalTwinPage',
            accent: Theme.green
          })
        }
        .layoutWeight(1)
      }
      .width('100%')
    }
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        this.heroBlock()
        this.alertBlock()
        this.overviewBlock()

        this.sectionTitle('环境指标', '实时仿真传感数据')
        this.metricRow(MetricType.TEMPERATURE, MetricType.HUMIDITY)
        this.metricRow(MetricType.LIGHT, MetricType.CO2)
        this.metricRow(MetricType.SOIL_MOISTURE, MetricType.SOIL_TEMP)

        this.resourceBlock()
        this.plantBlock()
        this.automationBlock()
        this.eventBlock()
        this.shortcutBlock()

        Text('所有数据均为本地仿真生成，不连接真实温室设备')
          .fontSize(9)
          .fontColor(Theme.textLight)
          .width('100%')
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 8, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .backgroundColor(Theme.bg)
  }
}
