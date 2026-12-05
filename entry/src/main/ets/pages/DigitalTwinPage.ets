import { router } from '@kit.ArkUI';
import {
  AppCard,
  ScreenHeader,
  StatCell,
  StatusTag
} from '../components/Common';
import {
  PlantSceneTile,
  TankGauge,
  TwinDeviceBadge,
  TwinDeviceListRow,
  TwinMetricCell
} from '../components/DigitalTwinWidgets';
import {
  Device,
  DeviceType,
  EventLevel,
  MetricType,
  Plant,
  SystemEvent,
  deviceTypeLabel,
  metricValue,
  runModeLabel
} from '../models/Models';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Formatter } from '../utils/Formatter';
import { Theme } from '../utils/Theme';

@Entry
@Component
struct DigitalTwinPage {
  @StorageLink('ghVersion') version: number = 0;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();
  @State showSensorPanel: boolean = false;
  private pageScroller: Scroller = new Scroller();

  private deviceOf(type: DeviceType): Device | null {
    return this.store.findDeviceByType(type);
  }

  private deviceIdOf(type: DeviceType): string {
    const device = this.deviceOf(type);
    return device === null ? '' : device.id;
  }

  private deviceActive(type: DeviceType): boolean {
    const device = this.deviceOf(type);
    return device !== null && device.isOn && !device.fault;
  }

  private deviceFault(type: DeviceType): boolean {
    const device = this.deviceOf(type);
    return device !== null && device.fault;
  }

  private deviceStateText(device: Device | null): string {
    if (device === null) {
      return '未安装';
    }
    if (device.fault) {
      return '故障';
    }
    return device.isOn ? '运行中' : '待机';
  }

  private deviceStateColor(device: Device | null): string {
    if (device === null) {
      return Theme.textLight;
    }
    if (device.fault) {
      return Theme.danger;
    }
    if (device.isOn) {
      return Theme.success;
    }
    return Theme.textSecondary;
  }

  private deviceStateBg(device: Device | null): string {
    if (device === null) {
      return '#F1F4F2';
    }
    if (device.fault) {
      return Theme.dangerSoft;
    }
    if (device.isOn) {
      return Theme.successSoft;
    }
    return '#F1F4F2';
  }

  private deviceDetail(device: Device): string {
    if (device.fault) {
      return device.faultReason;
    }
    return Math.round(device.power) + ' W · 健康 ' + Math.round(device.health) + '%';
  }

  private deviceRoute(device: Device): string {
    return device.type === DeviceType.IRRIGATION_PUMP ? 'pages/IrrigationPage' : 'pages/DeviceDetailPage';
  }

  private deviceRouteId(device: Device): string {
    return device.type === DeviceType.IRRIGATION_PUMP ? '' : device.id;
  }

  private topAlert(): SystemEvent | null {
    for (let i = 0; i < this.store.events.length; i++) {
      const event = this.store.events[i];
      if (!event.handled && event.level !== EventLevel.INFO) {
        return event;
      }
    }
    return null;
  }

  private sensorFaultCount(): number {
    let count = 0;
    if (this.store.sensorFault.temperature) {
      count++;
    }
    if (this.store.sensorFault.humidity) {
      count++;
    }
    if (this.store.sensorFault.light) {
      count++;
    }
    if (this.store.sensorFault.co2) {
      count++;
    }
    if (this.store.sensorFault.soil) {
      count++;
    }
    return count;
  }

  private envValue(metric: MetricType): string {
    if (this.store.isSensorFault(metric)) {
      return '--';
    }
    const value = metricValue(this.store.env, metric);
    if (metric === MetricType.TEMPERATURE || metric === MetricType.SOIL_TEMP) {
      return value.toFixed(1);
    }
    if (metric === MetricType.LIGHT) {
      return Formatter.light(value);
    }
    return Math.round(value).toString();
  }

  private envUnit(metric: MetricType): string {
    if (metric === MetricType.TEMPERATURE || metric === MetricType.SOIL_TEMP) {
      return '℃';
    }
    if (metric === MetricType.HUMIDITY || metric === MetricType.SOIL_MOISTURE) {
      return '%';
    }
    if (metric === MetricType.LIGHT) {
      return 'lx';
    }
    return 'ppm';
  }

  private metricStatus(metric: MetricType): string {
    if (this.store.isSensorFault(metric)) {
      return '故障';
    }
    const value = metricValue(this.store.env, metric);
    if (metric === MetricType.TEMPERATURE) {
      return value > 35 || value < 12 ? '异常' : '正常';
    }
    if (metric === MetricType.HUMIDITY) {
      return value > 92 || value < 25 ? '异常' : '正常';
    }
    if (metric === MetricType.LIGHT) {
      return value < 1 ? '夜间' : '正常';
    }
    if (metric === MetricType.CO2) {
      return value > 1600 || value < 350 ? '异常' : '正常';
    }
    if (metric === MetricType.SOIL_MOISTURE) {
      return value < 20 ? '缺水' : '正常';
    }
    return '';
  }

  private metricStatusColor(metric: MetricType): string {
    const status = this.metricStatus(metric);
    if (status === '异常' || status === '故障' || status === '缺水') {
      return Theme.danger;
    }
    if (status === '夜间') {
      return Theme.blue;
    }
    return Theme.success;
  }

  private metricStatusBg(metric: MetricType): string {
    const status = this.metricStatus(metric);
    if (status === '异常' || status === '故障' || status === '缺水') {
      return Theme.dangerSoft;
    }
    if (status === '夜间') {
      return Theme.blueSoft;
    }
    return Theme.successSoft;
  }

  private waterPercent(): number {
    if (this.store.resources.waterCapacity <= 0) {
      return 0;
    }
    return Math.max(0, Math.min(100,
      this.store.resources.waterLiters / this.store.resources.waterCapacity * 100));
  }

  private nutrientPercent(): number {
    if (this.store.resources.nutrientCapacity <= 0) {
      return 0;
    }
    return Math.max(0, Math.min(100,
      this.store.resources.nutrientLiters / this.store.resources.nutrientCapacity * 100));
  }

  private plantWarningText(plant: Plant): string {
    if (this.store.env.soilMoisture < plant.needs.soilMin) {
      return '土壤缺水';
    }
    if (plant.health < 70) {
      return '长势受胁迫';
    }
    return '';
  }

  private plantAverageHealth(): number {
    if (this.store.plants.length === 0) {
      return 0;
    }
    let total = 0;
    for (let i = 0; i < this.store.plants.length; i++) {
      total += this.store.plants[i].health;
    }
    return total / this.store.plants.length;
  }

  private plantWarningCount(): number {
    let count = 0;
    for (let i = 0; i < this.store.plants.length; i++) {
      if (this.plantWarningText(this.store.plants[i]).length > 0) {
        count++;
      }
    }
    return count;
  }

  private plantWarningSummary(): string {
    let text = '';
    for (let i = 0; i < this.store.plants.length; i++) {
      const plant = this.store.plants[i];
      const warning = this.plantWarningText(plant);
      if (warning.length > 0) {
        if (text.length > 0) {
          text += '、';
        }
        text += plant.name + '（' + warning + '）';
      }
    }
    return text;
  }

  private sceneSubtitle(): string {
    return this.store.greenhouseName + ' · ' + this.store.runningDeviceCount() + ' 台设备运行 · ' +
      this.store.totalPlantQuantity() + ' 株植物';
  }

  private sceneAlertText(): string {
    const alert = this.topAlert();
    if (alert === null) {
      return '环境稳定 · ' + runModeLabel(this.store.mode) +
        (this.store.automationEnabled ? ' · 自动化开启' : ' · 自动化关闭');
    }
    return alert.name + '：' + alert.description;
  }

  @Builder
  roof() {
    Column() {
      Row() {
        ForEach([20, 30, 42, 30, 20], (height: number, index: number) => {
          Column()
            .layoutWeight(1)
            .height(height)
            .backgroundColor(index === 2 ? '#D4EDF9' : '#E2F4FC')
            .border({ width: 1, color: '#FFFFFF' })
        }, (height: number, index: number) => 'roof-' + index)
      }
      .width('100%')
      .height(44)
      .alignItems(VerticalAlign.Bottom)

      Row()
        .width('100%')
        .height(3)
        .backgroundColor('#FFFFFF')
    }
    .width('100%')
  }

  @Builder
  sceneRibbon() {
    Row({ space: 5 }) {
      Text(this.topAlert() === null ? '●' : '⚠️')
        .fontSize(this.topAlert() === null ? 8 : 11)
        .fontColor(this.topAlert() === null ? Theme.success : Theme.warning)
      Text(this.sceneAlertText())
        .fontSize(8)
        .fontColor(this.topAlert() === null ? Theme.textSecondary : Theme.warning)
        .layoutWeight(1)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.topAlert() === null ? '实时' : '环境异常')
        .fontSize(7)
        .fontColor(this.topAlert() === null ? Theme.success : Theme.warning)
        .backgroundColor('#B3FFFFFF')
        .borderRadius(6)
        .padding({ left: 5, right: 5, top: 1, bottom: 1 })
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 4, bottom: 4 })
    .backgroundColor(this.topAlert() === null ? '#E8F5E9' : Theme.warningSoft)
  }

  @Builder
  growLightNode() {
    Column({ space: 3 }) {
      TwinDeviceBadge({
        icon: '💡',
        label: 'LED 补光灯',
        status: this.deviceStateText(this.deviceOf(DeviceType.GROW_LIGHT)),
        stateColor: this.deviceStateColor(this.deviceOf(DeviceType.GROW_LIGHT)),
        active: this.deviceActive(DeviceType.GROW_LIGHT),
        fault: this.deviceFault(DeviceType.GROW_LIGHT),
        accentColor: '#F9A825',
        activeBg: '#FFF8E1',
        routeUrl: 'pages/DeviceDetailPage',
        routeId: this.deviceIdOf(DeviceType.GROW_LIGHT)
      })
      Row()
        .width('100%')
        .height(3)
        .backgroundColor(this.deviceActive(DeviceType.GROW_LIGHT) ? '#FFD54F' : '#DCE7DE')
        .borderRadius(2)
    }
    .layoutWeight(1)
  }

  @Builder
  sensorNode() {
    Column({ space: 2 }) {
      Row() {
        Text('🌡️').fontSize(13)
        Blank()
        Text(this.sensorFaultCount() > 0 ? '⚠' : '●')
          .fontSize(this.sensorFaultCount() > 0 ? 10 : 7)
          .fontColor(this.sensorFaultCount() > 0 ? Theme.danger : Theme.blue)
      }
      .width('100%')

      Text('环境传感器').fontSize(8).fontColor(Theme.text).fontWeight(FontWeight.Medium)
      Text(this.envValue(MetricType.TEMPERATURE) + '℃')
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.text)
      Text('湿 ' + this.envValue(MetricType.HUMIDITY) + '% · CO₂ ' + this.envValue(MetricType.CO2))
        .fontSize(7)
        .fontColor(Theme.textSecondary)
        .maxLines(1)
    }
    .width(82)
    .padding(6)
    .backgroundColor(this.topAlert() === null ? Theme.blueSoft : Theme.warningSoft)
    .borderRadius(11)
    .border({ width: 1, color: this.topAlert() === null ? '#BBDEFB' : Theme.warning })
    .onClick(() => {
      this.showSensorPanel = !this.showSensorPanel;
      if (this.showSensorPanel) {
        this.pageScroller.scrollTo({
          xOffset: 0,
          yOffset: 480,
          animation: { duration: 300, curve: Curve.EaseOut }
        });
      }
    })
  }

  @Builder
  rack() {
    Column({ space: 5 }) {
      Row() {
        Text('🌿 种植架 · 水培槽')
          .fontSize(8)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.primary)
        Blank()
        Text(this.store.plants.length + ' 种 / ' + this.store.totalPlantQuantity() + ' 株')
          .fontSize(7)
          .fontColor(Theme.textSecondary)
      }
      .width('100%')

      if (this.store.plants.length === 0) {
        Column({ space: 2 }) {
          Text('🪴').fontSize(22)
          Text('暂无植物，请到植物页添加').fontSize(8).fontColor(Theme.textSecondary)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Row({ space: 7 }) {
            ForEach(this.store.plants, (plant: Plant) => {
              PlantSceneTile({
                plantId: plant.id,
                icon: plant.icon,
                name: plant.name,
                quantity: plant.quantity,
                health: plant.health,
                warning: this.plantWarningText(plant).length > 0,
                warningText: this.plantWarningText(plant)
              })
            }, (plant: Plant) => plant.id + '-' + this.version)
          }
          .padding({ left: 1, right: 1 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .height(118)
      }

      Row({ space: 4 }) {
        Row()
          .height(3)
          .layoutWeight(1)
          .backgroundColor('#C8E6C9')
          .borderRadius(2)
        Text('水培槽')
          .fontSize(6)
          .fontColor(Theme.textSecondary)
      }
      .width('100%')
    }
    .width('100%')
    .layoutWeight(1)
    .padding(7)
    .backgroundColor(this.deviceActive(DeviceType.GROW_LIGHT) ? '#FFFDF4' : '#CCFFFFFF')
    .borderRadius(12)
    .border({
      width: 1,
      color: this.deviceActive(DeviceType.GROW_LIGHT) ? '#FFE082' : '#E2EFE6'
    })
  }

  @Builder
  pipeRow() {
    Row({ space: 6 }) {
      Row({ space: 4 }) {
        Text('🚰').fontSize(13)
        Column({ space: 1 }) {
          Text('灌溉泵')
            .fontSize(7)
            .fontColor(Theme.text)
            .fontWeight(FontWeight.Medium)
          Text(this.deviceStateText(this.deviceOf(DeviceType.IRRIGATION_PUMP)))
            .fontSize(7)
            .fontColor(this.deviceStateColor(this.deviceOf(DeviceType.IRRIGATION_PUMP)))
        }
        .alignItems(HorizontalAlign.Start)
      }
      .padding({ left: 5, right: 5, top: 3, bottom: 3 })
      .backgroundColor(this.deviceActive(DeviceType.IRRIGATION_PUMP) ? Theme.blueSoft : '#B8FFFFFF')
      .borderRadius(8)
      .border({
        width: this.deviceFault(DeviceType.IRRIGATION_PUMP) ? 1 : 0,
        color: Theme.danger
      })
      .onClick(() => {
        router.pushUrl({ url: 'pages/IrrigationPage' });
      })

      Column({ space: 1 }) {
        Row()
          .width('100%')
          .height(3)
          .backgroundColor(this.deviceActive(DeviceType.IRRIGATION_PUMP) ||
            this.store.irrigationRunning ? '#42A5F5' : '#D7E2DA')
          .borderRadius(2)
        Text(this.deviceActive(DeviceType.IRRIGATION_PUMP) || this.store.irrigationRunning ?
          '水流 → → →' : '灌溉管道待机')
          .fontSize(6)
          .fontColor(this.deviceActive(DeviceType.IRRIGATION_PUMP) ||
            this.store.irrigationRunning ? Theme.blue : Theme.textLight)
          .width('100%')
          .textAlign(TextAlign.Center)
      }
      .layoutWeight(1)

      Text('土壤 ' + Math.round(this.store.env.soilMoisture) + '%')
        .fontSize(7)
        .fontColor(this.store.env.soilMoisture < 20 ? Theme.danger : Theme.textSecondary)
    }
    .width('100%')
  }

  @Builder
  controlCabinet() {
    Column({ space: 4 }) {
      Row({ space: 3 }) {
        Text('🎛️').fontSize(11)
        Text('温室控制柜').fontSize(8).fontWeight(FontWeight.Bold).fontColor(Theme.text)
        Blank()
        Text('›').fontSize(10).fontColor(Theme.textLight)
      }
      .width('100%')

      Text(runModeLabel(this.store.mode))
        .fontSize(7)
        .fontColor(Theme.textSecondary)
        .width('100%')

      this.miniDeviceRow('❄️', '温控', DeviceType.HVAC)
      this.miniDeviceRow('💦', '加湿', DeviceType.HUMIDIFIER)
      this.miniDeviceRow('🫧', 'CO₂', DeviceType.CO2_GENERATOR)
      this.miniDeviceRow('♻️', '循环', DeviceType.CIRCULATION_PUMP)
      this.miniDeviceRow('🧪', '营养', DeviceType.NUTRIENT_DISPENSER)
    }
    .width('100%')
    .layoutWeight(1)
    .padding(7)
    .backgroundColor('#CCFFFFFF')
    .borderRadius(11)
    .border({ width: 1, color: '#DCE8F0' })
    .onClick(() => {
      router.pushUrl({ url: 'pages/AutomationPage' });
    })
  }

  @Builder
  miniDeviceRow(icon: string, label: string, type: DeviceType) {
    Row({ space: 4 }) {
      Text(icon).fontSize(8)
      Text(label).fontSize(7).fontColor(Theme.textSecondary).layoutWeight(1)
      Text('●')
        .fontSize(6)
        .fontColor(this.deviceFault(type) ? Theme.danger :
          (this.deviceActive(type) ? Theme.success : Theme.textLight))
    }
    .width('100%')
  }

  @Builder
  scene() {
    Column() {
      this.roof()
      this.sceneRibbon()

      Row({ space: 6 }) {
        Column()
          .width(5)
          .height('100%')
          .backgroundColor('#CDE9F5')
          .borderRadius(2)

        Column({ space: 6 }) {
          Row({ space: 6 }) {
            this.growLightNode()
            this.sensorNode()
          }
          .width('100%')
          .height(74)
          .alignItems(VerticalAlign.Top)

          this.rack()
          this.pipeRow()
        }
        .layoutWeight(1)
        .height('100%')

        Column({ space: 6 }) {
          TwinDeviceBadge({
            icon: '🌀',
            label: '通风风机',
            status: this.deviceStateText(this.deviceOf(DeviceType.FAN)),
            stateColor: this.deviceStateColor(this.deviceOf(DeviceType.FAN)),
            active: this.deviceActive(DeviceType.FAN),
            fault: this.deviceFault(DeviceType.FAN),
            accentColor: Theme.blue,
            activeBg: Theme.blueSoft,
            routeUrl: 'pages/DeviceDetailPage',
            routeId: this.deviceIdOf(DeviceType.FAN)
          })
          this.controlCabinet()
        }
        .width(86)
        .height('100%')

        Column()
          .width(5)
          .height('100%')
          .backgroundColor('#CDE9F5')
          .borderRadius(2)
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 8, right: 8, top: 8, bottom: 6 })
      .alignItems(VerticalAlign.Top)

      Row({ space: 7 }) {
        TankGauge({
          icon: '💧',
          label: '蓄水箱',
          valueText: Formatter.number(this.store.resources.waterLiters, 1) + ' / ' +
            this.store.resources.waterCapacity + ' L',
          percent: this.waterPercent(),
          fillColor: '#42A5F5',
          trackColor: '#E3F2FD',
          active: this.deviceActive(DeviceType.IRRIGATION_PUMP),
          fault: this.deviceFault(DeviceType.IRRIGATION_PUMP)
        })
        TankGauge({
          icon: '🧪',
          label: '营养液罐',
          valueText: Formatter.number(this.store.resources.nutrientLiters, 1) + ' / ' +
            this.store.resources.nutrientCapacity + ' L',
          percent: this.nutrientPercent(),
          fillColor: Theme.teal,
          trackColor: Theme.tealSoft,
          active: this.deviceActive(DeviceType.NUTRIENT_DISPENSER),
          fault: this.deviceFault(DeviceType.NUTRIENT_DISPENSER)
        })
      }
      .width('100%')
      .padding({ left: 8, right: 8, top: 2, bottom: 8 })
    }
    .width('100%')
    .height(470)
    .borderRadius(24)
    .clip(true)
    .linearGradient({ angle: 160, colors: [['#EAF7FD', 0.0], ['#F4FBF6', 0.6], ['#E8F3EC', 1.0]] })
    .border({ width: this.topAlert() === null ? 1 : 2, color: this.topAlert() === null ? '#CFE6EF' : Theme.warning })
    .shadow({ radius: 18, color: '#0F1B2A12', offsetX: 0, offsetY: 7 })
  }

  @Builder
  statusStrip() {
    Row() {
      StatCell({
        label: '运行设备',
        value: this.store.runningDeviceCount().toString(),
        unit: '台',
        color: Theme.success
      })
      Divider().vertical(true).height(28).color(Theme.border)
      StatCell({
        label: '设备故障',
        value: this.store.faultDeviceCount().toString(),
        unit: '台',
        color: this.store.faultDeviceCount() > 0 ? Theme.danger : Theme.success
      })
      Divider().vertical(true).height(28).color(Theme.border)
      StatCell({
        label: '植物在册',
        value: this.store.totalPlantQuantity().toString(),
        unit: '株',
        color: Theme.primary
      })
      Divider().vertical(true).height(28).color(Theme.border)
      StatCell({
        label: '平均健康',
        value: Math.round(this.plantAverageHealth()).toString(),
        unit: '分',
        color: Theme.green
      })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(Theme.card)
    .borderRadius(16)
    .border({ width: 1, color: Theme.borderSoft })
  }

  @Builder
  sensorPanel() {
    AppCard({
      cardTitle: '环境传感器参数',
      cardSubtitle: '数据来自现有环境监测服务，点击场景传感器可收起'
    }) {
      Row({ space: 8 }) {
        TwinMetricCell({
          icon: '🌡️',
          label: '空气温度',
          value: this.envValue(MetricType.TEMPERATURE),
          unit: this.envUnit(MetricType.TEMPERATURE),
          statusText: this.metricStatus(MetricType.TEMPERATURE),
          statusColor: this.metricStatusColor(MetricType.TEMPERATURE),
          statusBg: this.metricStatusBg(MetricType.TEMPERATURE)
        })
        TwinMetricCell({
          icon: '💧',
          label: '空气湿度',
          value: this.envValue(MetricType.HUMIDITY),
          unit: this.envUnit(MetricType.HUMIDITY),
          statusText: this.metricStatus(MetricType.HUMIDITY),
          statusColor: this.metricStatusColor(MetricType.HUMIDITY),
          statusBg: this.metricStatusBg(MetricType.HUMIDITY)
        })
      }
      .width('100%')

      Row({ space: 8 }) {
        TwinMetricCell({
          icon: '☀️',
          label: '光照强度',
          value: this.envValue(MetricType.LIGHT),
          unit: this.envUnit(MetricType.LIGHT),
          statusText: this.metricStatus(MetricType.LIGHT),
          statusColor: this.metricStatusColor(MetricType.LIGHT),
          statusBg: this.metricStatusBg(MetricType.LIGHT)
        })
        TwinMetricCell({
          icon: '🫧',
          label: 'CO₂ 浓度',
          value: this.envValue(MetricType.CO2),
          unit: this.envUnit(MetricType.CO2),
          statusText: this.metricStatus(MetricType.CO2),
          statusColor: this.metricStatusColor(MetricType.CO2),
          statusBg: this.metricStatusBg(MetricType.CO2)
        })
      }
      .width('100%')

      Row({ space: 8 }) {
        TwinMetricCell({
          icon: '🌱',
          label: '土壤湿度',
          value: this.envValue(MetricType.SOIL_MOISTURE),
          unit: this.envUnit(MetricType.SOIL_MOISTURE),
          statusText: this.metricStatus(MetricType.SOIL_MOISTURE),
          statusColor: this.metricStatusColor(MetricType.SOIL_MOISTURE),
          statusBg: this.metricStatusBg(MetricType.SOIL_MOISTURE)
        })
        TwinMetricCell({
          icon: '🪨',
          label: '土壤温度',
          value: this.envValue(MetricType.SOIL_TEMP),
          unit: this.envUnit(MetricType.SOIL_TEMP),
          statusText: '',
          statusColor: Theme.textSecondary,
          statusBg: Theme.mint
        })
      }
      .width('100%')

      Row() {
        Text('仿真时间 ' + Formatter.dateTime(this.store.simTimeMs))
          .fontSize(8)
          .fontColor(Theme.textLight)
        Blank()
        if (this.sensorFaultCount() > 0) {
          StatusTag({
            text: this.sensorFaultCount() + ' 项传感器故障',
            color: Theme.danger,
            bgColor: Theme.dangerSoft
          })
        } else {
          StatusTag({ text: '传感器正常', color: Theme.success, bgColor: Theme.successSoft })
        }
      }
      .width('100%')

      Button('收起参数')
        .width('100%')
        .height(36)
        .backgroundColor(Theme.blueSoft)
        .fontColor(Theme.blue)
        .fontSize(11)
        .borderRadius(10)
        .onClick(() => {
          this.showSensorPanel = false;
        })
    }
  }

  @Builder
  deviceRow(device: Device) {
    TwinDeviceListRow({
      icon: device.icon,
      name: device.name,
      typeLabel: deviceTypeLabel(device.type),
      status: this.deviceStateText(device),
      stateColor: this.deviceStateColor(device),
      stateBg: this.deviceStateBg(device),
      detail: this.deviceDetail(device),
      fault: device.fault,
      routeUrl: this.deviceRoute(device),
      routeId: this.deviceRouteId(device)
    })
  }

  @Builder
  plantSummary() {
    AppCard({
      cardTitle: '植物生长映射',
      cardSubtitle: '种植架植物与现有植物管理模块实时同步'
    }) {
      Row() {
        StatCell({
          label: '植物品种',
          value: this.store.plants.length.toString(),
          unit: '种',
          color: Theme.primary
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '总株数',
          value: this.store.totalPlantQuantity().toString(),
          unit: '株',
          color: Theme.green
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '平均健康',
          value: Math.round(this.plantAverageHealth()).toString(),
          unit: '分',
          color: Theme.green
        })
        Divider().vertical(true).height(28).color(Theme.border)
        StatCell({
          label: '异常品种',
          value: this.plantWarningCount().toString(),
          unit: '种',
          color: this.plantWarningCount() > 0 ? Theme.warning : Theme.success
        })
      }
      .width('100%')

      if (this.plantWarningCount() > 0) {
        Row({ space: 6 }) {
          Text('⚠️').fontSize(13)
          Text(this.plantWarningSummary())
            .fontSize(9)
            .fontColor(Theme.warning)
            .layoutWeight(1)
            .maxLines(3)
        }
        .width('100%')
        .padding(8)
        .backgroundColor(Theme.warningSoft)
        .borderRadius(9)
      } else {
        Row({ space: 6 }) {
          Text('✓').fontSize(11).fontColor(Theme.success)
          Text('当前植物土壤水分与健康度均处于正常范围')
            .fontSize(9)
            .fontColor(Theme.textSecondary)
        }
        .width('100%')
        .padding(8)
        .backgroundColor(Theme.successSoft)
        .borderRadius(9)
      }
    }
  }

  @Builder
  interactionTips() {
    AppCard({ cardTitle: '场景交互', cardSubtitle: '点击场景元素进入对应模块' }) {
      Row({ space: 6 }) {
        Text('🪴').fontSize(12)
        Text('植物卡片：打开植物详情').fontSize(9).fontColor(Theme.textSecondary)
      }
      .width('100%')
      Row({ space: 6 }) {
        Text('🌀').fontSize(12)
        Text('风机 / 补光灯：打开设备详情与控制').fontSize(9).fontColor(Theme.textSecondary)
      }
      .width('100%')
      Row({ space: 6 }) {
        Text('🚰').fontSize(12)
        Text('灌溉泵 / 水箱：打开灌溉与营养管理').fontSize(9).fontColor(Theme.textSecondary)
      }
      .width('100%')
      Row({ space: 6 }) {
        Text('🌡️').fontSize(12)
        Text('环境传感器：展开实时环境参数').fontSize(9).fontColor(Theme.textSecondary)
      }
      .width('100%')
      Row({ space: 6 }) {
        Text('🎛️').fontSize(12)
        Text('控制柜：打开自动化规则与设备控制').fontSize(9).fontColor(Theme.textSecondary)
      }
      .width('100%')
    }
  }

  build() {
    Column() {
      ScreenHeader({
        title: '数字孪生温室',
        subtitle: this.sceneSubtitle(),
        showBack: true
      }) {
        StatusTag({
          text: this.topAlert() === null ? '实时映射' : '存在异常',
          color: this.topAlert() === null ? Theme.success : Theme.warning,
          bgColor: this.topAlert() === null ? Theme.successSoft : Theme.warningSoft
        })
      }

      Scroll(this.pageScroller) {
        Column({ space: 14 }) {
          this.scene()
          this.statusStrip()

          if (this.showSensorPanel) {
            this.sensorPanel()
          }

          AppCard({
            cardTitle: '设备实时状态',
            cardSubtitle: '读取设备中心真实状态，点击进入对应控制页面'
          }) {
            ForEach(this.store.devices, (device: Device, index: number) => {
              Column() {
                this.deviceRow(device)
                if (index < this.store.devices.length - 1) {
                  Divider().color(Theme.border)
                }
              }
              .width('100%')
            }, (device: Device) => device.id + '-' + this.version)
          }

          this.plantSummary()
          this.interactionTips()

          Text('场景状态每 2 秒随统一仿真引擎刷新，不使用页面独立定时器')
            .fontSize(8)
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
