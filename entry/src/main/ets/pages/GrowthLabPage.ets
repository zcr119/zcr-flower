import { AppCard, ScreenHeader, StatusTag, healthBg, healthColor, healthLabel } from '../components/Common';
import {
  GrowthRecord,
  Plant,
  RunMode,
  runModeLabel
} from '../models/Models';
import { getPlantProfile, stageInfoFor } from '../models/PlantLibrary';
import { AuditService } from '../services/AuditService';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { PlantService } from '../services/PlantService';
import { SettingsService } from '../services/SettingsService';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

const SPEEDS: number[] = [1, 5, 30, 120];

@Entry
@Component
struct GrowthLabPage {
  @StorageLink('ghVersion') version: number = 0;
  @State selectedPlantId: string = '';
  @State compareAIndex: number = 0;
  @State compareBIndex: number = 1;
  @State targetTemp: number = 24;
  @State targetHumidity: number = 65;
  @State targetCo2: number = 700;
  @State targetSoil: number = 60;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    this.selectedPlantId = this.store.plants.length > 0 ? this.store.plants[0].id : '';
    this.compareAIndex = 0;
    this.compareBIndex = this.store.plants.length > 1 ? 1 : 0;
    this.targetTemp = this.store.climateTargets.temperature;
    this.targetHumidity = this.store.climateTargets.humidity;
    this.targetCo2 = this.store.climateTargets.co2;
    this.targetSoil = this.store.climateTargets.soilMoisture;
  }

  private selectedPlant(): Plant | null {
    return this.store.findPlant(this.selectedPlantId);
  }

  private activeSelectedPlant(): Plant {
    const plant = this.store.findPlant(this.selectedPlantId);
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

  private plantAt(index: number): Plant | null {
    if (index >= 0 && index < this.store.plants.length) {
      return this.store.plants[index];
    }
    return null;
  }

  private setSpeed(speed: number): void {
    if (this.store.speed === speed) {
      return;
    }
    this.store.speed = speed;
    GreenhouseStore.getInstance().speed = speed;
    AuditService.log('仿真控制', '仿真速度调整为 ' + speed + '×');
    SettingsService.save().catch((error: Error) => {
      console.error('保存仿真速度失败: ' + error.message);
    });
    GreenhouseStore.getInstance().bump();
  }

  private speedHint(speed: number): string {
    if (speed === 1) {
      return '1 仿真小时/周期';
    }
    if (speed === 5) {
      return '5 仿真小时/周期';
    }
    if (speed === 30) {
      return '约 1.25 仿真天/周期';
    }
    return '约 5 仿真天/周期';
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
  }

  private compareOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let i = 0; i < this.store.plants.length; i++) {
      options.push({ value: this.store.plants[i].name + ' · ' + this.store.plants[i].stage });
    }
    return options;
  }

  private compareValue(index: number): string {
    if (index >= 0 && index < this.store.plants.length) {
      return this.store.plants[index].name + ' · ' + this.store.plants[index].stage;
    }
    return '暂无植物';
  }

  private growthRecords(): GrowthRecord[] {
    const records = this.store.growthHistory.filter((record: GrowthRecord) =>
      record.plantId === this.selectedPlantId);
    records.sort((a: GrowthRecord, b: GrowthRecord) => b.createdAt - a.createdAt);
    return records.slice(0, 6);
  }

  private stagePercent(plant: Plant): number {
    const profile = getPlantProfile(plant.speciesKey);
    const stage = stageInfoFor(profile, plant.progress);
    return Math.max(0, Math.min(100,
      Math.round((plant.progress - stage.start) / Math.max(1, stage.end - stage.start) * 100)));
  }

  @Builder
  speedChip(speed: number) {
    Column({ space: 3 }) {
      Text(speed + '×')
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.store.speed === speed ? Color.White : Theme.text)
      Text(this.speedHint(speed))
        .fontSize(8)
        .fontColor(this.store.speed === speed ? '#DCEDC8' : Theme.textSecondary)
    }
    .layoutWeight(1)
    .padding({ top: 9, bottom: 9 })
    .backgroundColor(this.store.speed === speed ? Theme.primary : Theme.mint)
    .borderRadius(12)
    .onClick(() => {
      this.setSpeed(speed);
    })
  }

  @Builder
  plantChip(plant: Plant) {
    Row({ space: 5 }) {
      Text(plant.icon).fontSize(15)
      Text(plant.name)
        .fontSize(11)
        .fontColor(this.selectedPlantId === plant.id ? Color.White : Theme.text)
    }
    .padding({ left: 10, right: 10, top: 7, bottom: 7 })
    .backgroundColor(this.selectedPlantId === plant.id ? Theme.primary : Theme.card)
    .borderRadius(14)
    .onClick(() => {
      this.selectedPlantId = plant.id;
    })
  }

  @Builder
  compareCard(plant: Plant | null, title: string) {
    Column({ space: 8 }) {
      Text(title).fontSize(9).fontColor(Theme.textLight)
      if (plant === null) {
        Text('暂无植物').fontSize(11).fontColor(Theme.textSecondary)
      } else {
        Row({ space: 6 }) {
          Text(plant.icon).fontSize(18)
          Text(plant.name).fontSize(13).fontWeight(FontWeight.Bold).fontColor(Theme.text)
          Blank()
          StatusTag({
            text: healthLabel(plant.health),
            color: healthColor(plant.health),
            bgColor: healthBg(plant.health)
          })
        }
        .width('100%')
        Text(plant.stage).fontSize(9).fontColor(Theme.green)
        Progress({ value: plant.progress, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(5)
          .color(Theme.green)
          .backgroundColor('#EDF3EE')
        Row() {
          Text('进度 ' + plant.progress.toFixed(1) + '%').fontSize(9).fontColor(Theme.textSecondary)
          Blank()
          Text('适宜度 ' + PlantService.evaluateHealth(plant, this.store.env, this.store.simTimeMs).score)
            .fontSize(9)
            .fontColor(Theme.primary)
        }
        .width('100%')
      }
    }
    .layoutWeight(1)
    .padding(12)
    .backgroundColor(Theme.mint)
    .borderRadius(13)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      ScreenHeader({ title: '生长实验室', subtitle: '调整仿真速度与环境条件，观察植物响应', showBack: true })

      Scroll() {
        Column({ space: 14 }) {
          AppCard({ cardTitle: '仿真速度', cardSubtitle: '统一仿真引擎将按倍速推进环境与植物生长' }) {
            Row({ space: 8 }) {
              ForEach(SPEEDS, (speed: number) => {
                this.speedChip(speed)
              }, (speed: number) => speed.toString())
            }
            .width('100%')
            Text('当前速度：' + this.store.speed + '× · 仿真时间 ' + Formatter.dateTime(this.store.simTimeMs))
              .fontSize(10)
              .fontColor(Theme.textSecondary)
          }

          AppCard({ cardTitle: '选择观察植物', cardSubtitle: '植物生长进度与健康度由环境实时计算' }) {
            if (this.store.plants.length === 0) {
              Text('暂无植物，请先在植物管理中添加').fontSize(11).fontColor(Theme.textSecondary)
            } else {
              Scroll() {
                Row({ space: 8 }) {
                  ForEach(this.store.plants, (plant: Plant) => {
                    this.plantChip(plant)
                  }, (plant: Plant) => plant.id + '-' + this.version)
                }
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .width('100%')

              if (this.selectedPlant() !== null) {
                Row({ space: 14 }) {
                  Text(this.activeSelectedPlant().icon)
                    .fontSize(38)
                    .width(72)
                    .height(72)
                    .textAlign(TextAlign.Center)
                    .backgroundColor(Theme.greenSoft)
                    .borderRadius(18)
                  Column({ space: 4 }) {
                    Row({ space: 6 }) {
                      Text(this.activeSelectedPlant().name)
                        .fontSize(17)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(Theme.text)
                      Text(this.activeSelectedPlant().stage)
                        .fontSize(9)
                        .fontColor(Theme.green)
                        .backgroundColor(Theme.greenSoft)
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                        .borderRadius(7)
                    }
                    Text('整体进度 ' + this.activeSelectedPlant().progress.toFixed(1) + '% · 阶段进度 ' +
                      this.stagePercent(this.activeSelectedPlant()) + '%')
                      .fontSize(10)
                      .fontColor(Theme.textSecondary)
                    Text('预计 ' + PlantService.estimateDaysToMature(this.activeSelectedPlant()) + ' 个仿真日后成熟')
                      .fontSize(10)
                      .fontColor(Theme.textSecondary)
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)

                  Stack() {
                    Progress({
                      value: this.activeSelectedPlant().health,
                      total: 100,
                      type: ProgressType.Ring
                    })
                      .width(64)
                      .height(64)
                      .color(healthColor(this.activeSelectedPlant().health))
                      .backgroundColor('#EDF3EE')
                      .style({ strokeWidth: 6 })
                    Text(Math.round(this.activeSelectedPlant().health).toString())
                      .fontSize(16)
                      .fontWeight(FontWeight.Bold)
                  }
                  .width(64)
                  .height(64)
                }
                .width('100%')
                .padding(12)
                .backgroundColor(Theme.mint)
                .borderRadius(14)
              }
            }
          }

          AppCard({ cardTitle: '环境条件实验', cardSubtitle: '实验模式下自动暂停规则，手动调整环境目标' }) {
            Row() {
              Column({ space: 2 }) {
                Text('当前模式：' + runModeLabel(this.store.mode)).fontSize(12).fontColor(Theme.text)
                Text(this.store.mode === RunMode.EXPERIMENT
                  ? '环境目标调整已生效，观察植物健康度与生长速度变化'
                  : '进入实验模式后可调整目标环境参数')
                  .fontSize(9)
                  .fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Button(this.store.mode === RunMode.EXPERIMENT ? '恢复自动模式' : '进入实验模式')
                .height(32)
                .fontSize(10)
                .fontColor(Theme.primary)
                .backgroundColor(Theme.greenSoft)
                .borderRadius(9)
                .onClick(() => {
                  this.changeMode(this.store.mode === RunMode.EXPERIMENT ? RunMode.AUTO : RunMode.EXPERIMENT);
                })
            }
            .width('100%')

            Row() {
              Text('目标温度').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetTemp + ' ℃').fontSize(11).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetTemp, min: 15, max: 32, step: 1, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.warning)
              .enabled(this.store.mode === RunMode.EXPERIMENT)
              .onChange((value: number, mode: SliderChangeMode) => {
                this.targetTemp = Math.round(value);
                this.store.climateTargets.temperature = this.targetTemp;
                if (mode === SliderChangeMode.End) {
                  SettingsService.save().catch((error: Error) => {
                    console.error('保存环境目标失败: ' + error.message);
                  });
                }
              })

            Row() {
              Text('目标湿度').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetHumidity + ' %').fontSize(11).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetHumidity, min: 40, max: 90, step: 5, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.blue)
              .enabled(this.store.mode === RunMode.EXPERIMENT)
              .onChange((value: number, mode: SliderChangeMode) => {
                this.targetHumidity = Math.round(value);
                this.store.climateTargets.humidity = this.targetHumidity;
                if (mode === SliderChangeMode.End) {
                  SettingsService.save().catch((error: Error) => {
                    console.error('保存环境目标失败: ' + error.message);
                  });
                }
              })

            Row() {
              Text('目标 CO₂').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetCo2 + ' ppm').fontSize(11).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetCo2, min: 400, max: 1500, step: 50, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.teal)
              .enabled(this.store.mode === RunMode.EXPERIMENT)
              .onChange((value: number, mode: SliderChangeMode) => {
                this.targetCo2 = Math.round(value);
                this.store.climateTargets.co2 = this.targetCo2;
                if (mode === SliderChangeMode.End) {
                  SettingsService.save().catch((error: Error) => {
                    console.error('保存环境目标失败: ' + error.message);
                  });
                }
              })

            Row() {
              Text('目标土壤湿度').fontSize(11).fontColor(Theme.textSecondary)
              Blank()
              Text(this.targetSoil + ' %').fontSize(11).fontColor(Theme.primary).fontWeight(FontWeight.Bold)
            }
            .width('100%')
            Slider({ value: this.targetSoil, min: 30, max: 90, step: 5, style: SliderStyle.OutSet })
              .width('100%')
              .selectedColor(Theme.green)
              .enabled(this.store.mode === RunMode.EXPERIMENT)
              .onChange((value: number, mode: SliderChangeMode) => {
                this.targetSoil = Math.round(value);
                this.store.climateTargets.soilMoisture = this.targetSoil;
                if (mode === SliderChangeMode.End) {
                  SettingsService.save().catch((error: Error) => {
                    console.error('保存环境目标失败: ' + error.message);
                  });
                }
              })
          }

          AppCard({ cardTitle: '生长对比', cardSubtitle: '不同植物在相同环境条件下的响应对比' }) {
            Row({ space: 10 }) {
              Column({ space: 4 }) {
                Text('植物 A').fontSize(9).fontColor(Theme.textSecondary)
                Select(this.compareOptions())
                  .selected(this.compareAIndex)
                  .value(this.compareValue(this.compareAIndex))
                  .width('100%')
                  .backgroundColor(Theme.mint)
                  .borderRadius(10)
                  .onSelect((index: number) => {
                    this.compareAIndex = index;
                  })
              }
              .layoutWeight(1)
              Column({ space: 4 }) {
                Text('植物 B').fontSize(9).fontColor(Theme.textSecondary)
                Select(this.compareOptions())
                  .selected(this.compareBIndex)
                  .value(this.compareValue(this.compareBIndex))
                  .width('100%')
                  .backgroundColor(Theme.mint)
                  .borderRadius(10)
                  .onSelect((index: number) => {
                    this.compareBIndex = index;
                  })
              }
              .layoutWeight(1)
            }
            .width('100%')

            if (this.store.plants.length < 2) {
              Text('至少需要两种植物才能进行生长对比').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              Row({ space: 10 }) {
                this.compareCard(this.plantAt(this.compareAIndex), 'A')
                this.compareCard(this.plantAt(this.compareBIndex), 'B')
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
            }
          }

          AppCard({ cardTitle: '历史生长记录', cardSubtitle: '该植物最近 6 条生长快照' }) {
            if (this.growthRecords().length === 0) {
              Text('暂无生长记录，仿真运行后将自动写入').fontSize(10).fontColor(Theme.textSecondary)
            } else {
              ForEach(this.growthRecords(), (record: GrowthRecord, index: number) => {
                Column({ space: 5 }) {
                  Row({ space: 8 }) {
                    Text(record.stage).fontSize(9).fontColor(Theme.green)
                    Text(Formatter.dateTime(record.createdAt)).fontSize(9).fontColor(Theme.textLight)
                    Blank()
                    Text('健康 ' + Math.round(record.health) + ' · 进度 ' + record.progress.toFixed(1) + '%')
                      .fontSize(9)
                      .fontColor(Theme.textSecondary)
                  }
                  .width('100%')
                  if (index < this.growthRecords().length - 1) {
                    Divider().color(Theme.border)
                  }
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
