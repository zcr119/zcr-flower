import { Theme } from '../utils/Theme';
import { LoadingView } from '../components/Common';
import { DashboardPage } from './DashboardPage';
import { EnvironmentPage } from './EnvironmentPage';
import { PlantsPage } from './PlantsPage';
import { DevicesPage } from './DevicesPage';
import { MorePage } from './MorePage';

@Entry
@Component
struct Index {
  @StorageLink('ghVersion') version: number = 0;
  @StorageLink('ghReady') appReady: boolean = false;
  @StorageLink('ghError') initError: string = '';
  @State currentTab: number = 0;

  @Builder
  tabItem(index: number, title: string, icon: string) {
    Column({ space: 3 }) {
      Text(icon)
        .fontSize(19)
        .opacity(this.currentTab === index ? 1 : 0.5)
      Text(title)
        .fontSize(10)
        .fontColor(this.currentTab === index ? Theme.primary : Theme.textSecondary)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Normal)
    }
    .width('100%')
    .height(56)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      if (!this.appReady) {
        if (this.initError.length > 0) {
          Column({ space: 12 }) {
            Text('⚠️').fontSize(44)
            Text('初始化失败')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.text)
            Text(this.initError)
              .fontSize(11)
              .fontColor(Theme.textSecondary)
              .textAlign(TextAlign.Center)
              .maxLines(6)
            Text('请重启应用；若问题持续，请检查本机存储空间。')
              .fontSize(10)
              .fontColor(Theme.textLight)
              .textAlign(TextAlign.Center)
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .padding(28)
        } else {
          LoadingView()
        }
      } else {
        Tabs({ barPosition: BarPosition.End, index: this.currentTab }) {
          TabContent() {
            DashboardPage()
          }.tabBar(this.tabItem(0, '总览', '🌿'))

          TabContent() {
            EnvironmentPage()
          }.tabBar(this.tabItem(1, '环境', '🌡️'))

          TabContent() {
            PlantsPage()
          }.tabBar(this.tabItem(2, '植物', '🪴'))

          TabContent() {
            DevicesPage()
          }.tabBar(this.tabItem(3, '设备', '⚙️'))

          TabContent() {
            MorePage()
          }.tabBar(this.tabItem(4, '更多', '🧭'))
        }
        .barHeight(60)
        .barBackgroundColor(Theme.card)
        .scrollable(false)
        .onChange((index: number) => {
          this.currentTab = index;
        })
        .width('100%')
        .height('100%')
        .backgroundColor(Theme.bg)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.bg)
  }
}
