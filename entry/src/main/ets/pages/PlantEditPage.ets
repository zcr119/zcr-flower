import { router, promptAction } from '@kit.ArkUI';
import { ScreenHeader } from '../components/Common';
import { Plant, PlantProfile } from '../models/Models';
import { getPlantProfile, PLANT_PROFILES } from '../models/PlantLibrary';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { PlantService } from '../services/PlantService';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Entry
@Component
struct PlantEditPage {
  @StorageLink('ghVersion') version: number = 0;
  @State plantId: string = '';
  @State isEdit: boolean = false;
  @State name: string = '番茄';
  @State speciesKey: string = 'tomato';
  @State quantityText: string = '1';
  @State daysText: string = '0';
  @State notes: string = '';
  @State errorText: string = '';
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    const params = router.getParams();
    if (params !== null && params !== undefined) {
      const id = (params as Record<string, string>)['id'];
      const plant: Plant | null = this.store.findPlant(id);
      if (plant !== null) {
        this.plantId = id;
        this.isEdit = true;
        this.name = plant.name;
        this.speciesKey = plant.speciesKey;
        this.quantityText = plant.quantity.toString();
        this.daysText = Math.max(0,
          Math.floor((Date.now() - plant.plantedAt) / (24 * 60 * 60 * 1000))).toString();
        this.notes = plant.notes;
        return;
      }
    }
    this.name = getPlantProfile(this.speciesKey).name;
  }

  private selectedProfile(): PlantProfile {
    return getPlantProfile(this.speciesKey);
  }

  private selectSpecies(profile: PlantProfile): void {
    this.speciesKey = profile.key;
    this.name = profile.name;
  }

  private save(): void {
    const trimmed = this.name.trim();
    if (trimmed.length === 0) {
      this.errorText = '请输入植物名称';
      return;
    }
    if (trimmed.length > 20) {
      this.errorText = '植物名称不能超过 20 个字符';
      return;
    }
    const quantity = Number(this.quantityText);
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > 999) {
      this.errorText = '种植数量需为 1~999 的整数';
      return;
    }
    const days = Number(this.daysText);
    if (!Number.isInteger(days) || days < 0 || days > 365) {
      this.errorText = '已种植天数需为 0~365 的整数';
      return;
    }
    this.errorText = '';
    if (this.isEdit) {
      PlantService.updatePlant(this.plantId, trimmed, quantity, days, this.notes);
      promptAction.showToast({ message: '植物资料已更新' });
    } else {
      PlantService.addPlant(trimmed, this.speciesKey, quantity, days, this.notes);
      promptAction.showToast({ message: '植物已添加' });
    }
    router.back();
  }

  @Builder
  speciesChip(profile: PlantProfile) {
    Column({ space: 3 }) {
      Text(profile.icon).fontSize(20)
      Text(profile.name)
        .fontSize(10)
        .fontColor(this.speciesKey === profile.key ? Theme.primary : Theme.textSecondary)
        .fontWeight(this.speciesKey === profile.key ? FontWeight.Bold : FontWeight.Normal)
    }
    .width(62)
    .padding({ top: 8, bottom: 8 })
    .backgroundColor(this.speciesKey === profile.key ? Theme.greenSoft : Theme.mint)
    .borderRadius(13)
    .border({
      width: this.speciesKey === profile.key ? 1.5 : 0,
      color: this.speciesKey === profile.key ? Theme.green : Theme.border
    })
    .onClick(() => {
      if (!this.isEdit) {
        this.selectSpecies(profile);
      }
    })
  }

  @Builder
  fieldLabel(label: string) {
    Text(label)
      .fontSize(11)
      .fontColor(Theme.textSecondary)
      .width('100%')
  }

  build() {
    Column() {
      ScreenHeader({
        title: this.isEdit ? '编辑植物资料' : '添加植物',
        subtitle: this.isEdit ? '修改基础信息，生长进度保持不变' : '选择品种并填写种植信息',
        showBack: true
      })

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 8 }) {
            Text('植物品种')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.text)
            if (this.isEdit) {
              Row({ space: 10 }) {
                Text(this.selectedProfile().icon).fontSize(28)
                Column({ space: 3 }) {
                  Text(this.selectedProfile().name).fontSize(15).fontWeight(FontWeight.Bold)
                  Text('品种创建后不可更改；如需更换请新建植物').fontSize(10).fontColor(Theme.textSecondary)
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .padding(12)
              .backgroundColor(Theme.mint)
              .borderRadius(14)
            } else {
              Scroll() {
                Row({ space: 8 }) {
                  ForEach(PLANT_PROFILES, (profile: PlantProfile) => {
                    this.speciesChip(profile)
                  }, (profile: PlantProfile) => profile.key)
                }
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .width('100%')
            }
          }
          .width('100%')
          .padding(14)
          .backgroundColor(Theme.card)
          .borderRadius(18)

          Column({ space: 10 }) {
            Text('基础信息')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.text)

            this.fieldLabel('植物名称')
            TextInput({ text: this.name, placeholder: '例如：番茄' })
              .width('100%').height(44)
              .backgroundColor(Theme.mint)
              .borderRadius(12)
              .fontSize(13)
              .maxLength(20)
              .onChange((value: string) => {
                this.name = value;
                this.errorText = '';
              })

            Row({ space: 10 }) {
              Column({ space: 6 }) {
                this.fieldLabel('种植数量（株）')
                TextInput({ text: this.quantityText, placeholder: '1~999' })
                  .type(InputType.Number)
                  .width('100%').height(44)
                  .backgroundColor(Theme.mint)
                  .borderRadius(12)
                  .fontSize(13)
                  .onChange((value: string) => {
                    this.quantityText = value;
                    this.errorText = '';
                  })
              }
              .layoutWeight(1)

              Column({ space: 6 }) {
                this.fieldLabel('已种植天数（天）')
                TextInput({ text: this.daysText, placeholder: '0~365' })
                  .type(InputType.Number)
                  .width('100%').height(44)
                  .backgroundColor(Theme.mint)
                  .borderRadius(12)
                  .fontSize(13)
                  .onChange((value: string) => {
                    this.daysText = value;
                    this.errorText = '';
                  })
              }
              .layoutWeight(1)
            }
            .width('100%')

            this.fieldLabel('备注（可选）')
            TextArea({ text: this.notes, placeholder: '记录种植位置、批次或实验标记' })
              .width('100%').height(84)
              .backgroundColor(Theme.mint)
              .borderRadius(12)
              .fontSize(12)
              .onChange((value: string) => {
                this.notes = value;
              })

            if (this.errorText.length > 0) {
              Text(this.errorText).fontSize(11).fontColor(Theme.danger)
            }
          }
          .width('100%')
          .padding(14)
          .backgroundColor(Theme.card)
          .borderRadius(18)
          .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            Row({ space: 8 }) {
              Text(this.selectedProfile().icon).fontSize(24)
              Text(this.selectedProfile().name + ' · ' + this.selectedProfile().category)
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.text)
              Blank()
              Text(this.selectedProfile().totalDays + ' 天周期')
                .fontSize(10)
                .fontColor(Theme.green)
            }
            .width('100%')
            Text(this.selectedProfile().description)
              .fontSize(10)
              .fontColor(Theme.textSecondary)
              .lineHeight(16)
            Text('适宜温度 ' + this.selectedProfile().needs.tempMin.toFixed(0) + '~' +
              this.selectedProfile().needs.tempMax.toFixed(0) + '℃ · 湿度 ' +
              this.selectedProfile().needs.humidityMin.toFixed(0) + '~' +
              this.selectedProfile().needs.humidityMax.toFixed(0) + '% · 光照 ' +
              Formatter.light(this.selectedProfile().needs.lightMin) + '~' +
              Formatter.light(this.selectedProfile().needs.lightMax) + ' lx')
              .fontSize(10)
              .fontColor(Theme.textSecondary)
          }
          .width('100%')
          .padding(14)
          .backgroundColor(Theme.card)
          .borderRadius(18)
          .alignItems(HorizontalAlign.Start)

          Button(this.isEdit ? '保存修改' : '添加植物')
            .width('100%')
            .height(46)
            .backgroundColor(Theme.primary)
            .fontColor(Color.White)
            .fontSize(14)
            .borderRadius(14)
            .onClick(() => {
              this.save();
            })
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
