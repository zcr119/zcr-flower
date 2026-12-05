import { router } from '@kit.ArkUI';
import { EmptyState, ScreenHeader, StatusTag, healthBg, healthColor, healthLabel } from '../components/Common';
import { Plant } from '../models/Models';
import { categoryList } from '../models/PlantLibrary';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Theme } from '../utils/Theme';

@Component
export struct PlantsPage {
  @StorageLink('ghVersion') version: number = 0;
  @State filter: string = '全部';
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  private filters(): string[] {
    const list: string[] = ['全部'];
    const categories = categoryList();
    for (let i = 0; i < categories.length; i++) {
      list.push(categories[i]);
    }
    return list;
  }

  private filteredPlants(): Plant[] {
    if (this.filter === '全部') {
      return this.store.plants;
    }
    return this.store.plants.filter((plant: Plant) => plant.category === this.filter);
  }

  private plantedDays(plant: Plant): number {
    return Math.max(0, Math.floor((Date.now() - plant.plantedAt) / (24 * 60 * 60 * 1000)));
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
        router.pushUrl({ url: 'pages/PlantEditPage' });
      })
  }

  @Builder
  filterChip(category: string) {
    Text(category)
      .fontSize(11)
      .fontColor(this.filter === category ? Color.White : Theme.textSecondary)
      .backgroundColor(this.filter === category ? Theme.primary : Theme.card)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .borderRadius(14)
      .onClick(() => {
        this.filter = category;
      })
  }

  @Builder
  plantCard(plant: Plant) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Text(plant.icon)
          .fontSize(29)
          .width(52)
          .height(52)
          .textAlign(TextAlign.Center)
          .backgroundColor(Theme.greenSoft)
          .borderRadius(16)

        Column({ space: 4 }) {
          Row({ space: 6 }) {
            Text(plant.name)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.text)
            StatusTag({ text: plant.category, color: Theme.blue, bgColor: Theme.blueSoft })
          }
          Text('× ' + plant.quantity + ' 株 · 已种植 ' + this.plantedDays(plant) + ' 天')
            .fontSize(10)
            .fontColor(Theme.textSecondary)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        StatusTag({
          text: healthLabel(plant.health) + ' ' + Math.round(plant.health),
          color: healthColor(plant.health),
          bgColor: healthBg(plant.health)
        })
      }
      .width('100%')

      Row({ space: 8 }) {
        Text(plant.stage)
          .fontSize(10)
          .fontColor(Theme.green)
          .backgroundColor(Theme.greenSoft)
          .borderRadius(9)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
        Progress({ value: plant.progress, total: 100, type: ProgressType.Linear })
          .layoutWeight(1)
          .height(6)
          .color(Theme.green)
          .backgroundColor('#EDF3EE')
        Text(Math.round(plant.progress).toString() + '%')
          .fontSize(10)
          .fontColor(Theme.textSecondary)
      }
      .width('100%')

      Row() {
        Text('适宜 ' + plant.needs.tempMin.toFixed(0) + '~' + plant.needs.tempMax.toFixed(0) + '℃ · 湿度 ' +
          plant.needs.humidityMin.toFixed(0) + '~' + plant.needs.humidityMax.toFixed(0) + '%')
          .fontSize(9)
          .fontColor(Theme.textLight)
          .layoutWeight(1)
        Text('查看详情 ›')
          .fontSize(11)
          .fontColor(Theme.green)
          .onClick(() => {
            router.pushUrl({ url: 'pages/PlantDetailPage', params: { id: plant.id } });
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
        title: '植物管理',
        subtitle: this.store.plants.length + ' 个品种 · ' + this.store.totalPlantQuantity() + ' 株在册',
        showBack: false
      }) {
        this.addButton()
      }

      Scroll() {
        Column({ space: 12 }) {
          Scroll() {
            Row({ space: 8 }) {
              ForEach(this.filters(), (category: string) => {
                this.filterChip(category)
              }, (category: string) => category)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')

          if (this.filteredPlants().length === 0) {
            AppCardEmpty()
          } else {
            ForEach(this.filteredPlants(), (plant: Plant) => {
              this.plantCard(plant)
            }, (plant: Plant) => plant.id + '-' + this.version)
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

@Component
struct AppCardEmpty {
  build() {
    Column() {
      EmptyState({
        icon: '🪴',
        message: '该分类下暂无植物',
        hint: '点击右上角添加植物，或切换分类查看'
      })
    }
    .width('100%')
    .backgroundColor(Theme.card)
    .borderRadius(18)
  }
}
