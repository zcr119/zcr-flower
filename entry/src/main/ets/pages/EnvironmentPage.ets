import { AppCard, ScreenHeader, StatusTag, healthColor } from '../components/Common';
import { LineChart } from '../components/LineChart';
import {
  EnvironmentRecord,
  EventLevel,
  metricIcon,
  metricLabel,
  MetricType,
  metricUnit,
  metricValue,
  Plant,
  recordValue
} from '../models/Models';
import { AuditService } from '../services/AuditService';
import { EventService } from '../services/EventService';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { PlantService } from '../services/PlantService';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Component
export struct EnvironmentPage {
  @StorageLink('ghVersion') version: number = 0;
  @State selectedMetric: MetricType = MetricType.TEMPERATURE;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();
  private metrics: MetricType[] = [
    MetricType.TEMPERATURE,
    MetricType.HUMIDITY,
    MetricType.LIGHT,
    MetricType.CO2,
    MetricType.SOIL_MOISTURE,
    MetricType.SOIL_TEMP
  ];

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

  private displayValue(metric: MetricType): string {
    if (this.store.isSensorFault(metric)) {
      return '--';
    }
    const value = metricValue(this.store.env, metric);
    if (metric === MetricType.LIGHT) {
      return Formatter.light(value);
    }
    if (metric === MetricType.CO2 || metric === MetricType.HUMIDITY || metric === MetricType.SOIL_MOISTURE) {
      return Math.round(value).toString();
    }
    return value.toFixed(1);
  }

  private statusText(metric: MetricType): string {
    if (this.store.isSensorFault(metric)) {
      return '异常';
    }
    const value = metricValue(this.store.env, metric);
    if (metric === MetricType.LIGHT) {
      const hour = new Date(this.store.simTimeMs).getHours();
      if (hour < 6 || hour >= 18) {
        return '夜间';
      }
      if (value < this.metricMin(metric)) {
        return '偏低';
      }
      if (value > this.metricMax(metric)) {
        return '偏高';
      }
      return '正常';
    }
    if (value < this.metricMin(metric)) {
      return '偏低';
    }
    if (value > this.metricMax(metric)) {
      return '偏高';
    }
    return '正常';
  }

  private statusColor(text: string): string {
    if (text === '正常') {
      return Theme.success;
    }
    if (text === '夜间') {
      return Theme.blue;
    }
    if (text === '异常') {
      return Theme.danger;
    }
    return Theme.warning;
  }

  private statusBg(text: string): string {
    if (text === '正常') {
      return Theme.successSoft;
    }
    if (text === '夜间') {
      return Theme.blueSoft;
    }
    if (text === '异常') {
      return Theme.dangerSoft;
    }
    return Theme.warningSoft;
  }

  private rangeText(metric: MetricType): string {
    if (metric === MetricType.LIGHT) {
      return '白天常规 10000~75000 lx';
    }
    return '常规适宜 ' + this.metricMin(metric).toFixed(0) + '~' +
      this.metricMax(metric).toFixed(0) + ' ' + metricUnit(metric);
  }

  private suitableCount(): number {
    let count = 0;
    for (let i = 0; i < this.store.plants.length; i++) {
      const evaluation = PlantService.evaluateHealth(this.store.plants[i], this.store.env, this.store.simTimeMs);
      if (evaluation.suitable) {
        count++;
      }
    }
    return count;
  }

  private averageSuitability(): number {
    if (this.store.plants.length === 0) {
      return 0;
    }
    let sum = 0;
    for (let i = 0; i < this.store.plants.length; i++) {
      sum += PlantService.evaluateHealth(this.store.plants[i], this.store.env, this.store.simTimeMs).score;
    }
    return Math.round(sum / this.store.plants.length);
  }

  private chartValues(): number[] {
    const values: number[] = [];
    const history = this.store.envHistory.slice(-60);
    for (let i = 0; i < history.length; i++) {
      values.push(recordValue(history[i], this.selectedMetric));
    }
    return values;
  }

  private chartStart(): string {
    const history = this.store.envHistory.slice(-60);
    return history.length > 0 ? Formatter.time(history[0].createdAt) : '';
  }

  private chartEnd(): string {
    const history = this.store.envHistory.slice(-60);
    return history.length > 0 ? Formatter.time(history[history.length - 1].createdAt) : '';
  }

  private chartColor(): string {
    if (this.selectedMetric === MetricType.TEMPERATURE) {
      return '#EF6C00';
    }
    if (this.selectedMetric === MetricType.HUMIDITY) {
      return '#1976D2';
    }
    if (this.selectedMetric === MetricType.LIGHT) {
      return '#F9A825';
    }
    if (this.selectedMetric === MetricType.CO2) {
      return '#00897B';
    }
    if (this.selectedMetric === MetricType.SOIL_MOISTURE) {
      return '#43A047';
    }
    return '#8D6E63';
  }

  private sensorFaultValue(key: string): boolean {
    if (key === 'temperature') {
      return this.store.sensorFault.temperature;
    }
    if (key === 'humidity') {
      return this.store.sensorFault.humidity;
    }
    if (key === 'light') {
      return this.store.sensorFault.light;
    }
    if (key === 'co2') {
      return this.store.sensorFault.co2;
    }
    return this.store.sensorFault.soil;
  }

  private toggleSensor(key: string, value: boolean): void {
    let label = '';
    if (key === 'temperature') {
      this.store.sensorFault.temperature = value;
      label = '温度传感器';
    } else if (key === 'humidity') {
      this.store.sensorFault.humidity = value;
      label = '湿度传感器';
    } else if (key === 'light') {
      this.store.sensorFault.light = value;
      label = '光照传感器';
    } else if (key === 'co2') {
      this.store.sensorFault.co2 = value;
      label = 'CO₂ 传感器';
    } else {
      this.store.sensorFault.soil = value;
      label = '土壤传感器';
    }
    if (value) {
      EventService.raise('sensor-fault-' + key, '传感器异常', EventLevel.WARNING,
        label + '被模拟为故障，当前读数不可用，相关自动化规则将被跳过');
    } else {
      EventService.resolve('sensor-fault-' + key);
    }
    AuditService.log('环境监测', (value ? '开启' : '关闭') + label + '异常模拟');
    GreenhouseStore.getInstance().bump();
  }

  @Builder
  metricChip(metric: MetricType) {
    Text(metricShort(metric))
      .fontSize(11)
      .fontColor(this.selectedMetric === metric ? Color.White : Theme.textSecondary)
      .backgroundColor(this.selectedMetric === metric ? Theme.primary : Theme.mint)
      .padding({ left: 11, right: 11, top: 6, bottom: 6 })
      .borderRadius(14)
      .onClick(() => {
        this.selectedMetric = metric;
      })
  }

  @Builder
  metricRow(metric: MetricType, showDivider: boolean) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Text(metricIcon(metric))
          .fontSize(21)
          .width(42)
          .height(42)
          .textAlign(TextAlign.Center)
          .backgroundColor(Theme.mint)
          .borderRadius(13)
        Column({ space: 3 }) {
          Row({ space: 6 }) {
            Text(metricLabel(metric)).fontSize(13).fontColor(Theme.text).fontWeight(FontWeight.Medium)
            StatusTag({
              text: this.statusText(metric),
              color: this.statusColor(this.statusText(metric)),
              bgColor: this.statusBg(this.statusText(metric))
            })
          }
          Text(this.rangeText(metric)).fontSize(9).fontColor(Theme.textLight)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Row({ space: 2 }) {
          Text(this.displayValue(metric))
            .fontSize(21)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.text)
          Text(metricUnit(metric)).fontSize(9).fontColor(Theme.textSecondary).margin({ bottom: 3 })
        }
        .alignItems(VerticalAlign.Bottom)
      }
      .width('100%')
      if (showDivider) {
        Divider().color(Theme.border)
      }
    }
    .width('100%')
  }

  @Builder
  sensorRow(label: string, key: string) {
    Row({ space: 8 }) {
      Text(label).fontSize(12).fontColor(Theme.text).layoutWeight(1)
      Text(this.sensorFaultValue(key) ? '模拟异常中' : '运行正常')
        .fontSize(10)
        .fontColor(this.sensorFaultValue(key) ? Theme.danger : Theme.textLight)
      Toggle({ type: ToggleType.Switch, isOn: this.sensorFaultValue(key) })
        .selectedColor(Theme.danger)
        .onChange((value: boolean) => {
          this.toggleSensor(key, value);
        })
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  plantSuitabilityRow(plant: Plant) {
    Row({ space: 10 }) {
      Text(plant.icon).fontSize(22)
      Column({ space: 3 }) {
        Row({ space: 6 }) {
          Text(plant.name).fontSize(12).fontColor(Theme.text).fontWeight(FontWeight.Medium)
          Text(plant.stage).fontSize(9).fontColor(Theme.green)
        }
        if (PlantService.evaluateHealth(plant, this.store.env, this.store.simTimeMs).issues.length > 0) {
          Text(PlantService.evaluateHealth(plant, this.store.env, this.store.simTimeMs).issues[0])
            .fontSize(9)
            .fontColor(Theme.warning)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        } else {
          Text('当前环境适宜该作物生长').fontSize(9).fontColor(Theme.textSecondary)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text(PlantService.evaluateHealth(plant, this.store.env, this.store.simTimeMs).score.toString())
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(healthColor(PlantService.evaluateHealth(plant, this.store.env, this.store.simTimeMs).score))
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
  }

  build() {
    Column() {
      ScreenHeader({ title: '环境监测', subtitle: '传感器实时数据 · 异常模拟 · 趋势查看', showBack: false })

      Scroll() {
        Column({ space: 14 }) {
          Row({ space: 12 }) {
            Text(this.store.plants.length > 0 && this.suitableCount() === this.store.plants.length ? '✅' : '⚠️')
              .fontSize(26)
            Column({ space: 3 }) {
              Text(this.suitableCount().toString() + ' / ' + this.store.plants.length.toString() + ' 种植物环境适宜')
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.text)
              Text('平均适宜度 ' + this.averageSuitability() + '% · 综合评分 ' +
                this.averageSuitability() + ' 分')
                .fontSize(10)
                .fontColor(Theme.textSecondary)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            StatusTag({
              text: this.suitableCount() === this.store.plants.length ? '整体适宜' : '需关注',
              color: this.suitableCount() === this.store.plants.length ? Theme.success : Theme.warning,
              bgColor: this.suitableCount() === this.store.plants.length ? Theme.successSoft : Theme.warningSoft
            })
          }
          .width('100%')
          .padding(14)
          .backgroundColor(Theme.card)
          .borderRadius(16)
          .shadow({ radius: 12, color: '#0F1B2A10', offsetX: 0, offsetY: 4 })

          AppCard({ cardTitle: '环境趋势', cardSubtitle: '最近 60 条采样 · 来自本地数据库' }) {
            Scroll() {
              Row({ space: 8 }) {
                ForEach(this.metrics, (metric: MetricType) => {
                  this.metricChip(metric)
                }, (metric: MetricType) => metric)
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .width('100%')

            LineChart({
              values: this.chartValues(),
              startLabel: this.chartStart(),
              endLabel: this.chartEnd(),
              lineColor: this.chartColor(),
              fillColor: 'rgba(67, 160, 71, 0.14)',
              redrawKey: this.store.tickCount
            })
            Text('当前选择：' + metricLabel(this.selectedMetric) + ' · 单位 ' + metricUnit(this.selectedMetric))
              .fontSize(10)
              .fontColor(Theme.textSecondary)
          }

          AppCard({ cardTitle: '实时环境数据', cardSubtitle: '各项指标与常规适宜范围' }) {
            ForEach(this.metrics, (metric: MetricType, index: number) => {
              this.metricRow(metric, index < this.metrics.length - 1)
            }, (metric: MetricType) => metric)
          }

          AppCard({ cardTitle: '水培营养液', cardSubtitle: '营养液温度与 pH 监测' }) {
            Row() {
              Column({ space: 2 }) {
                Text(this.store.env.nutrientTemp.toFixed(1) + ' ℃')
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.text)
                Text('营养液温度').fontSize(10).fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)

              Divider().vertical(true).height(36).color(Theme.border)

              Column({ space: 2 }) {
                Text(this.store.env.ph.toFixed(2))
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.store.env.ph >= 5.5 && this.store.env.ph <= 6.8 ? Theme.success : Theme.warning)
                Text('pH 值（适宜 5.5~6.8）').fontSize(10).fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)
            }
            .width('100%')
          }

          AppCard({ cardTitle: '植物适宜度', cardSubtitle: '不同植物采用独立的环境阈值评估' }) {
            if (this.store.plants.length === 0) {
              Text('暂无植物，添加植物后可查看适宜度').fontSize(11).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.store.plants, (plant: Plant, index: number) => {
                this.plantSuitabilityRow(plant)
                if (index < this.store.plants.length - 1) {
                  Divider().color(Theme.border)
                }
              }, (plant: Plant) => plant.id + '-' + this.version)
            }
          }

          AppCard({ cardTitle: '传感器异常模拟', cardSubtitle: '模拟故障后数据不可用，自动化将跳过对应指标' }) {
            this.sensorRow('空气温度传感器', 'temperature')
            Divider().color(Theme.border)
            this.sensorRow('空气湿度传感器', 'humidity')
            Divider().color(Theme.border)
            this.sensorRow('光照传感器', 'light')
            Divider().color(Theme.border)
            this.sensorRow('CO₂ 传感器', 'co2')
            Divider().color(Theme.border)
            this.sensorRow('土壤传感器', 'soil')
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 4, bottom: 24 })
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

function metricShort(metric: MetricType): string {
  if (metric === MetricType.TEMPERATURE) {
    return '温度';
  }
  if (metric === MetricType.HUMIDITY) {
    return '湿度';
  }
  if (metric === MetricType.LIGHT) {
    return '光照';
  }
  if (metric === MetricType.CO2) {
    return 'CO₂';
  }
  if (metric === MetricType.SOIL_MOISTURE) {
    return '土壤';
  }
  return '地温';
}
