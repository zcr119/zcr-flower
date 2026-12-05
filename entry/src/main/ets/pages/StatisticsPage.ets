import { AppCard, ScreenHeader, StatCell, StatusTag, eventBg, eventColor, healthBg, healthColor } from '../components/Common';
import { LineChart } from '../components/LineChart';
import {
  Device,
  EnvironmentRecord,
  GrowthRecord,
  IrrigationRecord,
  Plant,
  SystemEvent
} from '../models/Models';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { EnvironmentSummary, StatisticsService } from '../services/StatisticsService';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

const EMPTY_SUMMARY: EnvironmentSummary = {
  count: 0,
  temperatureAvg: 0,
  temperatureMin: 0,
  temperatureMax: 0,
  humidityAvg: 0,
  lightAvg: 0,
  co2Avg: 0,
  soilAvg: 0
};

const RANGE_LABELS: string[] = ['近 1 小时', '近 6 小时', '近 24 小时', '全部'];
const RANGE_VALUES: number[] = [3600000, 21600000, 86400000, 0];
const METRIC_KEYS: string[] = ['temperature', 'humidity', 'light', 'co2', 'soilMoisture'];

@Entry
@Component
struct StatisticsPage {
  @StorageLink('ghVersion') version: number = 0;
  @State records: EnvironmentRecord[] = [];
  @State summary: EnvironmentSummary = EMPTY_SUMMARY;
  @State eventCount: number = 0;
  @State selectedMetric: string = 'temperature';
  @State rangeIndex: number = 1;
  @State loading: boolean = false;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    this.loading = true;
    StatisticsService.loadSeries(RANGE_VALUES[this.rangeIndex]).then((records: EnvironmentRecord[]) => {
      this.records = records;
      this.summary = StatisticsService.summarize(records);
      StatisticsService.countEvents(RANGE_VALUES[this.rangeIndex]).then((count: number) => {
        this.eventCount = count;
      });
      this.loading = false;
    }).catch((error: Error) => {
      console.error('加载统计数据失败: ' + error.message);
      this.loading = false;
    });
  }

  private selectRange(index: number): void {
    this.rangeIndex = index;
    this.reload();
  }

  private metricLabelOf(key: string): string {
    if (key === 'temperature') {
      return '温度';
    }
    if (key === 'humidity') {
      return '湿度';
    }
    if (key === 'light') {
      return '光照';
    }
    if (key === 'co2') {
      return 'CO₂';
    }
    return '土壤湿度';
  }

  private metricColor(): string {
    if (this.selectedMetric === 'temperature') {
      return '#EF6C00';
    }
    if (this.selectedMetric === 'humidity') {
      return '#1976D2';
    }
    if (this.selectedMetric === 'light') {
      return '#F9A825';
    }
    if (this.selectedMetric === 'co2') {
      return '#00897B';
    }
    return '#43A047';
  }

  private chartValues(): number[] {
    return StatisticsService.seriesValues(this.records, this.selectedMetric);
  }

  private startLabel(): string {
    return this.records.length > 0 ? Formatter.monthDay(this.records[0].createdAt) + ' ' +
      Formatter.time(this.records[0].createdAt) : '';
  }

  private endLabel(): string {
    if (this.records.length === 0) {
      return '';
    }
    const last = this.records[this.records.length - 1];
    return Formatter.monthDay(last.createdAt) + ' ' + Formatter.time(last.createdAt);
  }

  private totalTriggers(): number {
    let total = 0;
    for (let i = 0; i < this.store.rules.length; i++) {
      total += this.store.rules[i].triggerCount;
    }
    return total;
  }

  private enabledRules(): number {
    let count = 0;
    for (let i = 0; i < this.store.rules.length; i++) {
      if (this.store.rules[i].enabled) {
        count++;
      }
    }
    return count;
  }

  private sortedPlants(): Plant[] {
    const list = this.store.plants.slice();
    list.sort((a: Plant, b: Plant) => b.progress - a.progress);
    return list;
  }

  private energyDevices(): Device[] {
    const list = this.store.devices.slice();
    list.sort((a: Device, b: Device) => b.energyKwh - a.energyKwh);
    return list;
  }

  private maxEnergy(): number {
    let max = 0.001;
    for (let i = 0; i < this.store.devices.length; i++) {
      if (this.store.devices[i].energyKwh > max) {
        max = this.store.devices[i].energyKwh;
      }
    }
    return max;
  }

  private recentGrowth(): GrowthRecord[] {
    const list = this.store.growthHistory.slice();
    list.sort((a: GrowthRecord, b: GrowthRecord) => b.createdAt - a.createdAt);
    return list.slice(0, 6);
  }

  @Builder
  refreshButton() {
    Text('刷新')
      .fontSize(11)
      .fontColor(Theme.primary)
      .backgroundColor(Theme.card)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .borderRadius(10)
      .onClick(() => {
        this.reload();
      })
  }

  @Builder
  rangeChip(index: number) {
    Text(RANGE_LABELS[index])
      .fontSize(10)
      .fontColor(this.rangeIndex === index ? Color.White : Theme.textSecondary)
      .backgroundColor(this.rangeIndex === index ? Theme.primary : Theme.card)
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .borderRadius(12)
      .onClick(() => {
        this.selectRange(index);
      })
  }

  @Builder
  metricChip(key: string) {
    Text(this.metricLabelOf(key))
      .fontSize(10)
      .fontColor(this.selectedMetric === key ? Color.White : Theme.textSecondary)
      .backgroundColor(this.selectedMetric === key ? Theme.primary : Theme.mint)
      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
      .borderRadius(12)
      .onClick(() => {
        this.selectedMetric = key;
      })
  }

  build() {
    Column() {
      ScreenHeader({ title: '数据统计', subtitle: '基于本地数据库保存的真实仿真记录', showBack: true }) {
        this.refreshButton()
      }

      Scroll() {
        Column({ space: 14 }) {
          Scroll() {
            Row({ space: 8 }) {
              ForEach(RANGE_LABELS, (label: string, index: number) => {
                this.rangeChip(index)
              }, (label: string) => label)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')

          AppCard({ cardTitle: '环境趋势曲线', cardSubtitle: '数据点 ' + this.records.length + ' 个 · 时间范围 ' + RANGE_LABELS[this.rangeIndex] }) {
            Scroll() {
              Row({ space: 8 }) {
                ForEach(METRIC_KEYS, (key: string) => {
                  this.metricChip(key)
                }, (key: string) => key)
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .width('100%')

            if (this.loading) {
              Row({ space: 8 }) {
                LoadingProgress().width(20).height(20).color(Theme.green)
                Text('正在读取历史数据...').fontSize(10).fontColor(Theme.textSecondary)
              }
              .width('100%')
              .height(120)
              .justifyContent(FlexAlign.Center)
            } else {
              LineChart({
                values: this.chartValues(),
                startLabel: this.startLabel(),
                endLabel: this.endLabel(),
                lineColor: this.metricColor(),
                fillColor: 'rgba(67, 160, 71, 0.14)',
                redrawKey: this.records.length * 1000 + this.version
              })
            }
            Text(this.metricLabelOf(this.selectedMetric) + ' 历史曲线 · 数据来自环境历史记录表')
              .fontSize(9)
              .fontColor(Theme.textLight)
          }

          AppCard({ cardTitle: '统计摘要', cardSubtitle: '所选时间范围内的环境统计' }) {
            Row() {
              StatCell({
                label: '平均温度', value: this.summary.temperatureAvg.toFixed(1),
                unit: '℃', color: Theme.warning
              })
              Divider().vertical(true).height(28).color(Theme.border)
              StatCell({
                label: '平均湿度', value: this.summary.humidityAvg.toFixed(0),
                unit: '%', color: Theme.blue
              })
              Divider().vertical(true).height(28).color(Theme.border)
              StatCell({
                label: '平均 CO₂', value: this.summary.co2Avg.toFixed(0),
                unit: 'ppm', color: Theme.teal
              })
            }
            .width('100%')
            Row() {
              StatCell({
                label: '平均土壤湿度', value: this.summary.soilAvg.toFixed(0),
                unit: '%', color: Theme.green
              })
              Divider().vertical(true).height(28).color(Theme.border)
              StatCell({
                label: '温度区间',
                value: this.summary.temperatureMin.toFixed(1) + '~' + this.summary.temperatureMax.toFixed(1),
                unit: '℃', color: Theme.text
              })
              Divider().vertical(true).height(28).color(Theme.border)
              StatCell({ label: '异常事件', value: this.eventCount.toString(), unit: '次', color: Theme.danger })
            }
            .width('100%')
            Text('共 ' + this.summary.count + ' 条环境采样记录参与统计')
              .fontSize(9)
              .fontColor(Theme.textLight)
          }

          AppCard({ cardTitle: '植物生长对比', cardSubtitle: '当前各植物进度与健康度' }) {
            if (this.sortedPlants().length === 0) {
              Text('暂无植物数据').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.sortedPlants(), (plant: Plant) => {
                Row({ space: 10 }) {
                  Text(plant.icon).fontSize(18)
                  Column({ space: 4 }) {
                    Row({ space: 6 }) {
                      Text(plant.name).fontSize(11).fontColor(Theme.text).layoutWeight(1)
                      Text(plant.stage).fontSize(9).fontColor(Theme.green)
                      StatusTag({
                        text: Math.round(plant.health).toString(),
                        color: healthColor(plant.health),
                        bgColor: healthBg(plant.health)
                      })
                    }
                    Progress({ value: plant.progress, total: 100, type: ProgressType.Linear })
                      .width('100%')
                      .height(5)
                      .color(Theme.green)
                      .backgroundColor('#EDF3EE')
                  }
                  .layoutWeight(1)
                  Text(plant.progress.toFixed(1) + '%')
                    .fontSize(9)
                    .fontColor(Theme.textSecondary)
                    .width(42)
                    .textAlign(TextAlign.End)
                }
                .width('100%')
                .padding({ top: 5, bottom: 5 })
              }, (plant: Plant) => plant.id + '-' + this.version)
            }
          }

          AppCard({ cardTitle: '设备能耗排行', cardSubtitle: '累计能耗（仿真）' }) {
            ForEach(this.energyDevices(), (device: Device) => {
              Row({ space: 10 }) {
                Text(device.icon).fontSize(16)
                Column({ space: 4 }) {
                  Row() {
                    Text(device.name).fontSize(10).fontColor(Theme.text)
                    Blank()
                    Text(device.energyKwh.toFixed(2) + ' kWh')
                      .fontSize(9)
                      .fontColor(Theme.textSecondary)
                  }
                  .width('100%')
                  Progress({ value: device.energyKwh, total: this.maxEnergy(), type: ProgressType.Linear })
                    .width('100%')
                    .height(4)
                    .color(Theme.purple)
                    .backgroundColor('#F0EDF4')
                }
                .layoutWeight(1)
              }
              .width('100%')
              .padding({ top: 4, bottom: 4 })
            }, (device: Device) => device.id + '-' + this.version)
            Text('累计总能耗 ' + this.store.totalEnergyKwh().toFixed(2) + ' kWh')
              .fontSize(9)
              .fontColor(Theme.textLight)
          }

          AppCard({ cardTitle: '自动化与异常', cardSubtitle: '触发次数与告警统计' }) {
            Row() {
              StatCell({ label: '累计触发', value: this.totalTriggers().toString(), unit: '次', color: Theme.primary })
              Divider().vertical(true).height(28).color(Theme.border)
              StatCell({ label: '启用规则', value: this.enabledRules().toString(), unit: '条', color: Theme.success })
              Divider().vertical(true).height(28).color(Theme.border)
              StatCell({ label: '异常事件', value: this.eventCount.toString(), unit: '次', color: Theme.danger })
            }
            .width('100%')

            Divider().color(Theme.border)

            if (this.store.events.length === 0) {
              Text('暂无系统事件').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.store.events.slice(0, 5), (event: SystemEvent) => {
                Row({ space: 8 }) {
                  Text('●').fontSize(8).fontColor(eventColor(event.level))
                  Column({ space: 2 }) {
                    Text(event.name).fontSize(10).fontColor(Theme.text)
                    Text(event.description).fontSize(9).fontColor(Theme.textSecondary).maxLines(1)
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  Text(Formatter.time(event.createdAt)).fontSize(8).fontColor(Theme.textLight)
                }
                .width('100%')
              }, (event: SystemEvent) => event.id + '-' + this.version)
            }
          }

          AppCard({ cardTitle: '灌溉记录', cardSubtitle: '最近 5 次灌溉操作' }) {
            if (this.store.irrigationHistory.length === 0) {
              Text('暂无灌溉记录').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.store.irrigationHistory.slice(0, 5), (record: IrrigationRecord) => {
                Row({ space: 8 }) {
                  Text(record.mode === 'manual' ? '手动' : '自动')
                    .fontSize(8)
                    .fontColor(record.mode === 'manual' ? Theme.blue : Theme.green)
                    .backgroundColor(record.mode === 'manual' ? Theme.blueSoft : Theme.greenSoft)
                    .padding({ left: 5, right: 5, top: 2, bottom: 2 })
                    .borderRadius(6)
                  Text(Formatter.dateTime(record.startedAt)).fontSize(9).fontColor(Theme.textLight).layoutWeight(1)
                  Text(record.durationSec + ' 秒').fontSize(9).fontColor(Theme.textSecondary)
                  Text(record.waterUsed.toFixed(1) + ' L').fontSize(9).fontColor(Theme.blue)
                }
                .width('100%')
                .padding({ top: 4, bottom: 4 })
              }, (record: IrrigationRecord) => record.id + '-' + this.version)
            }
          }

          AppCard({ cardTitle: '实验记录', cardSubtitle: '最近 6 条生长快照' }) {
            if (this.recentGrowth().length === 0) {
              Text('暂无生长记录').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.recentGrowth(), (record: GrowthRecord) => {
                Row({ space: 8 }) {
                  Text(record.plantName).fontSize(10).fontColor(Theme.text).width(52)
                  Text(record.stage).fontSize(9).fontColor(Theme.green)
                  Blank()
                  Text('健康 ' + Math.round(record.health) + ' · 进度 ' + record.progress.toFixed(1) + '%')
                    .fontSize(9)
                    .fontColor(Theme.textSecondary)
                  Text(Formatter.time(record.createdAt)).fontSize(8).fontColor(Theme.textLight)
                }
                .width('100%')
                .padding({ top: 4, bottom: 4 })
              }, (record: GrowthRecord) => record.id + '-' + this.version)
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
