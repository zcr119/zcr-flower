import { router, promptAction } from '@kit.ArkUI';
import {
  AppCard,
  InfoRow,
  ScreenHeader,
  StatusTag,
  healthBg,
  healthColor,
  healthLabel
} from '../components/Common';
import {
  GrowthRecord,
  GrowthStageDef,
  Plant
} from '../models/Models';
import { getPlantProfile, stageInfoFor } from '../models/PlantLibrary';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { PlantService } from '../services/PlantService';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Entry
@Component
struct PlantDetailPage {
  @StorageLink('ghVersion') version: number = 0;
  @State plantId: string = '';
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    const params = router.getParams();
    if (params !== null && params !== undefined) {
      this.plantId = (params as Record<string, string>)['id'];
    }
  }

  private plant(): Plant | null {
    return this.store.findPlant(this.plantId);
  }

  private activePlant(): Plant {
    const plant = this.store.findPlant(this.plantId);
    if (plant !== null) {
      return plant;
    }
    const profile = getPlantProfile('tomato');
    return {
      id: '',
      name: '',
      speciesKey: profile.key,
      category: '',
      icon: '🌱',
      quantity: 0,
      plantedAt: Date.now(),
      stage: '',
      stageIndex: 0,
      progress: 0,
      health: 0,
      needs: profile.needs,
      lastWateredAt: 0,
      lastFertilizedAt: 0,
      lastPrunedAt: 0,
      notes: ''
    };
  }

  private plantedDays(plant: Plant): number {
    return Math.max(0, Math.floor((Date.now() - plant.plantedAt) / (24 * 60 * 60 * 1000)));
  }

  private stagePercent(plant: Plant): number {
    const profile = getPlantProfile(plant.speciesKey);
    const stage = stageInfoFor(profile, plant.progress);
    return Math.max(0, Math.min(100,
      Math.round((plant.progress - stage.start) / Math.max(1, stage.end - stage.start) * 100)));
  }

  private growthRecords(): GrowthRecord[] {
    const records = this.store.growthHistory.filter((record: GrowthRecord) => record.plantId === this.plantId);
    records.sort((a: GrowthRecord, b: GrowthRecord) => b.createdAt - a.createdAt);
    return records.slice(0, 6);
  }

  private deletePlant(plant: Plant): void {
    AlertDialog.show({
      title: '删除植物',
      message: '将删除「' + plant.name + '」及其全部生长记录，此操作不可恢复。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Theme.danger,
        action: () => {
          PlantService.deletePlant(this.plantId);
          promptAction.showToast({ message: '已删除植物' });
          router.back();
        }
      }
    });
  }

  @Builder
  stageStep(stage: GrowthStageDef, index: number, plant: Plant) {
    Column({ space: 5 }) {
      Text(index < plant.stageIndex ? '✓' : (index + 1).toString())
        .fontSize(10)
        .fontColor(index <= plant.stageIndex ? Color.White : Theme.textLight)
        .width(24)
        .height(24)
        .textAlign(TextAlign.Center)
        .backgroundColor(index === plant.stageIndex ? Theme.primary :
          (index < plant.stageIndex ? Theme.green : '#E7EEE8'))
        .borderRadius(12)
      Text(stage.name)
        .fontSize(9)
        .fontColor(index === plant.stageIndex ? Theme.primary : Theme.textSecondary)
        .fontWeight(index === plant.stageIndex ? FontWeight.Bold : FontWeight.Normal)
    }
    .width(56)
  }

  @Builder
  careButton(icon: string, label: string, action: string) {
    Column({ space: 4 }) {
      Text(icon).fontSize(20)
      Text(label).fontSize(11).fontColor(Theme.text)
    }
    .layoutWeight(1)
    .padding({ top: 10, bottom: 10 })
    .backgroundColor(Theme.mint)
    .borderRadius(12)
    .onClick(() => {
      PlantService.care(this.plantId, action);
      promptAction.showToast({ message: label + '完成' });
    })
  }

  @Builder
  heroCard(plant: Plant) {
    Row({ space: 14 }) {
      Text(plant.icon)
        .fontSize(44)
        .width(82)
        .height(82)
        .textAlign(TextAlign.Center)
        .backgroundColor('#22FFFFFF')
        .borderRadius(20)
      Column({ space: 6 }) {
        Row({ space: 8 }) {
          Text(plant.name)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
          StatusTag({ text: plant.category, color: '#FFFFFF', bgColor: '#26FFFFFF' })
        }
        Text('× ' + plant.quantity + ' 株 · ' + plant.stage)
          .fontSize(11)
          .fontColor('#DCEDC8')
        Text('种植于 ' + Formatter.date(plant.plantedAt) + ' · 已生长 ' + this.plantedDays(plant) + ' 天')
          .fontSize(10)
          .fontColor('#C8E6C9')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Stack() {
        Progress({ value: plant.health, total: 100, type: ProgressType.Ring })
          .width(68)
          .height(68)
          .color(healthColor(plant.health))
          .backgroundColor('#33FFFFFF')
          .style({ strokeWidth: 6 })
        Column({ space: 0 }) {
          Text(Math.round(plant.health).toString())
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
          Text('健康度').fontSize(8).fontColor('#DCEDC8')
        }
      }
      .width(68)
      .height(68)
    }
    .width('100%')
    .padding(16)
    .borderRadius(22)
    .linearGradient({ angle: 140, colors: [['#143D16', 0.0], ['#2E7D32', 0.6], ['#66BB6A', 1.0]] })
    .shadow({ radius: 16, color: '#1B5E2036', offsetX: 0, offsetY: 7 })
  }

  build() {
    Column() {
      if (this.plant() === null) {
        ScreenHeader({ title: '植物详情', showBack: true })
        Column({ space: 12 }) {
          Text('🪴').fontSize(42)
          Text('未找到该植物，可能已被删除').fontSize(13).fontColor(Theme.textSecondary)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        ScreenHeader({ title: '植物详情', subtitle: this.activePlant().category, showBack: true })
        Scroll() {
          Column({ space: 14 }) {
            this.heroCard(this.activePlant())

            AppCard({
              cardTitle: '生长阶段',
              cardSubtitle: '当前 ' + this.activePlant().stage + ' · 阶段进度 ' + this.stagePercent(this.activePlant()) + '%'
            }) {
              Progress({ value: this.activePlant().progress, total: 100, type: ProgressType.Linear })
                .width('100%')
                .height(8)
                .color(Theme.green)
                .backgroundColor('#EDF3EE')
              Row() {
                Text('整体生长进度').fontSize(10).fontColor(Theme.textSecondary)
                Blank()
                Text(Formatter.number(this.activePlant().progress, 1) + '%')
                  .fontSize(11)
                  .fontColor(Theme.primary)
                  .fontWeight(FontWeight.Bold)
              }
              .width('100%')

              Scroll() {
                Row({ space: 4 }) {
                  ForEach(getPlantProfile(this.activePlant().speciesKey).stages, (stage: GrowthStageDef, index: number) => {
                    this.stageStep(stage, index, this.activePlant())
                  }, (stage: GrowthStageDef) => stage.name)
                }
                .padding({ left: 2, right: 2 })
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .width('100%')

              Row() {
                Text('预计 ' + PlantService.estimateDaysToMature(this.activePlant()) + ' 个仿真日后成熟')
                  .fontSize(10)
                  .fontColor(Theme.textSecondary)
                Blank()
                Text(Formatter.date(this.store.simTimeMs +
                  PlantService.estimateDaysToMature(this.activePlant()) * 24 * 60 * 60 * 1000))
                  .fontSize(10)
                  .fontColor(Theme.green)
              }
              .width('100%')
            }

            AppCard({ cardTitle: '当前环境适宜度', cardSubtitle: '按该植物专属阈值实时评估' }) {
              Row({ space: 14 }) {
                Stack() {
                  Progress({
                    value: PlantService.evaluateHealth(this.activePlant(), this.store.env, this.store.simTimeMs).score,
                    total: 100,
                    type: ProgressType.Ring
                  })
                    .width(70)
                    .height(70)
                    .color(healthColor(PlantService.evaluateHealth(this.activePlant(), this.store.env,
                      this.store.simTimeMs).score))
                    .backgroundColor('#EDF3EE')
                    .style({ strokeWidth: 7 })
                  Text(PlantService.evaluateHealth(this.activePlant(), this.store.env, this.store.simTimeMs).score.toString())
                    .fontSize(19)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.text)
                }
                .width(70)
                .height(70)

                Column({ space: 5 }) {
                  StatusTag({
                    text: healthLabel(this.activePlant().health) + ' · 健康 ' + Math.round(this.activePlant().health),
                    color: healthColor(this.activePlant().health),
                    bgColor: healthBg(this.activePlant().health)
                  })
                  if (PlantService.evaluateHealth(this.activePlant(), this.store.env, this.store.simTimeMs).issues.length === 0) {
                    Text('当前环境各项指标均处于适宜范围').fontSize(11).fontColor(Theme.textSecondary)
                  } else {
                    ForEach(PlantService.evaluateHealth(this.activePlant(), this.store.env, this.store.simTimeMs).issues,
                      (issue: string) => {
                        Text('• ' + issue).fontSize(10).fontColor(Theme.warning).maxLines(2)
                      }, (issue: string) => issue)
                  }
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
            }

            AppCard({ cardTitle: '养护记录', cardSubtitle: '浇水、施肥与修剪会改善植物状态' }) {
              Row() {
                this.careButton('💧', '浇水', 'water')
                this.careButton('🌾', '施肥', 'fertilize')
                this.careButton('✂️', '修剪', 'prune')
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)

              Divider().color(Theme.border)
              InfoRow({
                label: '上次浇水',
                value: this.activePlant().lastWateredAt > 0 ? Formatter.dateTime(this.activePlant().lastWateredAt) : '暂无记录'
              })
              InfoRow({
                label: '上次施肥',
                value: this.activePlant().lastFertilizedAt > 0 ? Formatter.dateTime(this.activePlant().lastFertilizedAt) : '暂无记录'
              })
              InfoRow({
                label: '上次修剪',
                value: this.activePlant().lastPrunedAt > 0 ? Formatter.dateTime(this.activePlant().lastPrunedAt) : '暂无记录'
              })
            }

            AppCard({ cardTitle: '适宜环境需求', cardSubtitle: '该作物的独立环境阈值' }) {
              InfoRow({
                label: '空气温度',
                value: this.activePlant().needs.tempMin.toFixed(0) + ' ~ ' + this.activePlant().needs.tempMax.toFixed(0) + ' ℃'
              })
              InfoRow({
                label: '空气湿度',
                value: this.activePlant().needs.humidityMin.toFixed(0) + ' ~ ' +
                  this.activePlant().needs.humidityMax.toFixed(0) + ' %'
              })
              InfoRow({
                label: '光照强度',
                value: Formatter.light(this.activePlant().needs.lightMin) + ' ~ ' +
                  Formatter.light(this.activePlant().needs.lightMax) + ' lx'
              })
              InfoRow({
                label: 'CO₂ 浓度',
                value: this.activePlant().needs.co2Min.toFixed(0) + ' ~ ' +
                  this.activePlant().needs.co2Max.toFixed(0) + ' ppm'
              })
              InfoRow({
                label: '土壤湿度',
                value: this.activePlant().needs.soilMin.toFixed(0) + ' ~ ' +
                  this.activePlant().needs.soilMax.toFixed(0) + ' %'
              })
              InfoRow({
                label: '土壤温度',
                value: this.activePlant().needs.soilTempMin.toFixed(0) + ' ~ ' +
                  this.activePlant().needs.soilTempMax.toFixed(0) + ' ℃'
              })
            }

            AppCard({ cardTitle: '生长记录', cardSubtitle: '最近 6 条环境快照' }) {
              if (this.growthRecords().length === 0) {
                Text('暂无生长记录，仿真运行后将自动记录').fontSize(11).fontColor(Theme.textSecondary)
              } else {
                ForEach(this.growthRecords(), (record: GrowthRecord, index: number) => {
                  Column({ space: 6 }) {
                    Row() {
                      Text(record.stage)
                        .fontSize(10)
                        .fontColor(Theme.green)
                        .backgroundColor(Theme.greenSoft)
                        .padding({ left: 7, right: 7, top: 2, bottom: 2 })
                        .borderRadius(8)
                      Blank()
                      Text(Formatter.dateTime(record.createdAt)).fontSize(9).fontColor(Theme.textLight)
                    }
                    .width('100%')
                    Text('健康 ' + Math.round(record.health) + '% · 进度 ' + record.progress.toFixed(1) +
                      '% · 温度 ' + record.temperature.toFixed(1) + '℃ · 湿度 ' + Math.round(record.humidity) +
                      '% · 土壤 ' + Math.round(record.soilMoisture) + '%')
                      .fontSize(10)
                      .fontColor(Theme.textSecondary)
                    if (index < this.growthRecords().length - 1) {
                      Divider().color(Theme.border)
                    }
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Start)
                  .padding({ top: 5, bottom: 5 })
                }, (record: GrowthRecord) => record.id + '-' + this.version)
              }
            }

            Row({ space: 10 }) {
              Button('编辑资料')
                .layoutWeight(1)
                .height(44)
                .backgroundColor(Theme.primary)
                .fontColor(Color.White)
                .fontSize(13)
                .borderRadius(12)
                .onClick(() => {
                  router.pushUrl({ url: 'pages/PlantEditPage', params: { id: this.plantId } });
                })
              Button('删除植物')
                .layoutWeight(1)
                .height(44)
                .backgroundColor(Theme.dangerSoft)
                .fontColor(Theme.danger)
                .fontSize(13)
                .borderRadius(12)
                .onClick(() => {
                  this.deletePlant(this.activePlant());
                })
            }
            .width('100%')

            Text(this.activePlant().notes)
              .fontSize(10)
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
    }
    .width('100%')
    .height('100%')
    .padding({ left: 14, right: 14 })
    .backgroundColor(Theme.bg)
  }
}
