import { router, promptAction } from '@kit.ArkUI';
import { AppCard, ScreenHeader } from '../components/Common';
import {
  AutomationRule,
  CompareOperator,
  CompareOperator as Operator,
  compareText,
  Device,
  generateId,
  metricLabel,
  MetricType,
  metricUnit,
  RuleAction,
  runModeDescription
} from '../models/Models';
import { AutomationService } from '../services/AutomationService';
import { GreenhouseStore } from '../services/GreenhouseStore';
import { Theme } from '../utils/Theme';

const METRIC_OPTIONS: MetricType[] = [
  MetricType.TEMPERATURE,
  MetricType.HUMIDITY,
  MetricType.LIGHT,
  MetricType.CO2,
  MetricType.SOIL_MOISTURE,
  MetricType.SOIL_TEMP
];

const OPERATOR_OPTIONS: CompareOperator[] = [
  CompareOperator.GREATER,
  CompareOperator.GREATER_EQUAL,
  CompareOperator.LESS,
  CompareOperator.LESS_EQUAL
];

const ACTION_OPTIONS: RuleAction[] = [RuleAction.TURN_ON, RuleAction.TURN_OFF];

@Entry
@Component
struct RuleEditPage {
  @StorageLink('ghVersion') version: number = 0;
  @State ruleId: string = '';
  @State isEdit: boolean = false;
  @State name: string = '';
  @State metric: MetricType = MetricType.TEMPERATURE;
  @State operator: CompareOperator = CompareOperator.GREATER;
  @State thresholdText: string = '30';
  @State deviceId: string = '';
  @State action: RuleAction = RuleAction.TURN_ON;
  @State priorityText: string = '3';
  @State cooldownText: string = '30';
  @State ruleEnabled: boolean = true;
  @State errorText: string = '';
  @State lastTriggeredAt: number = 0;
  @State triggerCount: number = 0;
  @StorageLink('ghSnapshot') store: GreenhouseStore = GreenhouseStore.getInstance();

  aboutToAppear(): void {
    this.deviceId = this.store.devices.length > 0 ? this.store.devices[0].id : '';
    const params = router.getParams();
    if (params !== null && params !== undefined) {
      const id = (params as Record<string, string>)['id'];
      const rule = this.store.findRule(id);
      if (rule !== null) {
        this.ruleId = rule.id;
        this.isEdit = true;
        this.name = rule.name;
        this.metric = rule.metric;
        this.operator = rule.operator;
        this.thresholdText = rule.threshold.toString();
        this.deviceId = rule.deviceId;
        this.action = rule.action;
        this.priorityText = rule.priority.toString();
        this.cooldownText = rule.cooldownMinutes.toString();
        this.ruleEnabled = rule.enabled;
        this.lastTriggeredAt = rule.lastTriggeredAt;
        this.triggerCount = rule.triggerCount;
      }
    }
  }

  private metricIndex(): number {
    const index = METRIC_OPTIONS.indexOf(this.metric);
    return index < 0 ? 0 : index;
  }

  private operatorIndex(): number {
    const index = OPERATOR_OPTIONS.indexOf(this.operator);
    return index < 0 ? 0 : index;
  }

  private actionIndex(): number {
    const index = ACTION_OPTIONS.indexOf(this.action);
    return index < 0 ? 0 : index;
  }

  private deviceIndex(): number {
    const index = this.store.devices.findIndex((device: Device) => device.id === this.deviceId);
    return index < 0 ? 0 : index;
  }

  private metricOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let i = 0; i < METRIC_OPTIONS.length; i++) {
      options.push({ value: metricLabel(METRIC_OPTIONS[i]) });
    }
    return options;
  }

  private operatorOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let i = 0; i < OPERATOR_OPTIONS.length; i++) {
      options.push({ value: compareText(OPERATOR_OPTIONS[i]) });
    }
    return options;
  }

  private deviceOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let i = 0; i < this.store.devices.length; i++) {
      options.push({ value: this.store.devices[i].name });
    }
    return options;
  }

  private actionOptions(): SelectOption[] {
    const options: SelectOption[] = [{ value: '开启设备' }, { value: '关闭设备' }];
    return options;
  }

  private deviceName(): string {
    const device = this.store.findDevice(this.deviceId);
    return device === null ? '未选择设备' : device.name;
  }

  private conditionPreview(): string {
    const threshold = Number(this.thresholdText);
    const value = Number.isNaN(threshold) ? 0 : threshold;
    return '当 ' + metricLabel(this.metric) + ' ' + compareText(this.operator) + ' ' +
      value.toString() + ' ' + metricUnit(this.metric);
  }

  private save(): void {
    const trimmed = this.name.trim();
    if (trimmed.length === 0) {
      this.errorText = '请输入规则名称';
      return;
    }
    if (trimmed.length > 30) {
      this.errorText = '规则名称不能超过 30 个字符';
      return;
    }
    const threshold = Number(this.thresholdText);
    if (this.thresholdText.trim().length === 0 || Number.isNaN(threshold) || threshold < 0 || threshold > 100000) {
      this.errorText = '阈值需为 0~100000 的数字';
      return;
    }
    const priority = Number(this.priorityText);
    if (!Number.isInteger(priority) || priority < 1 || priority > 10) {
      this.errorText = '优先级需为 1~10 的整数（数字越小越优先）';
      return;
    }
    const cooldown = Number(this.cooldownText);
    if (!Number.isInteger(cooldown) || cooldown < 1 || cooldown > 1440) {
      this.errorText = '冷却时间需为 1~1440 分钟';
      return;
    }
    if (this.deviceId.length === 0) {
      this.errorText = '请选择目标设备';
      return;
    }
    this.errorText = '';
    const rule: AutomationRule = {
      id: this.isEdit ? this.ruleId : generateId('rule'),
      name: trimmed,
      enabled: this.ruleEnabled,
      metric: this.metric,
      operator: this.operator,
      threshold: threshold,
      deviceId: this.deviceId,
      action: this.action,
      priority: priority,
      cooldownMinutes: cooldown,
      lastTriggeredAt: this.lastTriggeredAt,
      triggerCount: this.triggerCount
    };
    AutomationService.saveRule(rule);
    promptAction.showToast({ message: this.isEdit ? '规则已更新' : '规则已创建' });
    router.back();
  }

  @Builder
  fieldLabel(label: string) {
    Text(label).fontSize(11).fontColor(Theme.textSecondary).width('100%')
  }

  build() {
    Column() {
      ScreenHeader({
        title: this.isEdit ? '编辑规则' : '新建规则',
        subtitle: '阈值判断 · 优先级 · 冷却时间 · 设备动作',
        showBack: true
      })

      Scroll() {
        Column({ space: 14 }) {
          AppCard({ cardTitle: '规则信息' }) {
            this.fieldLabel('规则名称')
            TextInput({ text: this.name, placeholder: '例如：高温自动通风' })
              .width('100%').height(44)
              .backgroundColor(Theme.mint)
              .borderRadius(12)
              .fontSize(13)
              .maxLength(30)
              .onChange((value: string) => {
                this.name = value;
                this.errorText = '';
              })
          }

          AppCard({ cardTitle: '触发条件', cardSubtitle: '监测指标满足比较条件时触发动作' }) {
            this.fieldLabel('监测指标')
            Select(this.metricOptions())
              .selected(this.metricIndex())
              .value(metricLabel(this.metric))
              .width('100%')
              .backgroundColor(Theme.mint)
              .borderRadius(12)
              .onSelect((index: number) => {
                this.metric = METRIC_OPTIONS[index];
              })

            Row({ space: 10 }) {
              Column({ space: 6 }) {
                this.fieldLabel('比较方式')
                Select(this.operatorOptions())
                  .selected(this.operatorIndex())
                  .value(compareText(this.operator))
                  .width('100%')
                  .backgroundColor(Theme.mint)
                  .borderRadius(12)
                  .onSelect((index: number) => {
                    this.operator = OPERATOR_OPTIONS[index];
                  })
              }
              .layoutWeight(1)

              Column({ space: 6 }) {
                this.fieldLabel('阈值（' + metricUnit(this.metric) + '）')
                TextInput({ text: this.thresholdText, placeholder: '输入阈值' })
                  .type(InputType.Number)
                  .width('100%').height(44)
                  .backgroundColor(Theme.mint)
                  .borderRadius(12)
                  .fontSize(13)
                  .onChange((value: string) => {
                    this.thresholdText = value;
                    this.errorText = '';
                  })
              }
              .layoutWeight(1)
            }
            .width('100%')

            Text(this.conditionPreview())
              .fontSize(11)
              .fontColor(Theme.primary)
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .padding(10)
              .backgroundColor(Theme.greenSoft)
              .borderRadius(10)
          }

          AppCard({ cardTitle: '执行动作', cardSubtitle: '规则命中后实际控制目标设备' }) {
            this.fieldLabel('目标设备')
            Select(this.deviceOptions())
              .selected(this.deviceIndex())
              .value(this.deviceName())
              .width('100%')
              .backgroundColor(Theme.mint)
              .borderRadius(12)
              .onSelect((index: number) => {
                if (index >= 0 && index < this.store.devices.length) {
                  this.deviceId = this.store.devices[index].id;
                }
              })

            this.fieldLabel('执行动作')
            Select(this.actionOptions())
              .selected(this.actionIndex())
              .value(this.action === RuleAction.TURN_ON ? '开启设备' : '关闭设备')
              .width('100%')
              .backgroundColor(Theme.mint)
              .borderRadius(12)
              .onSelect((index: number) => {
                this.action = ACTION_OPTIONS[index];
              })
          }

          AppCard({ cardTitle: '执行控制', cardSubtitle: '优先级数字越小越先执行，冷却期内不重复触发' }) {
            Row({ space: 10 }) {
              Column({ space: 6 }) {
                this.fieldLabel('优先级（1~10）')
                TextInput({ text: this.priorityText, placeholder: '1~10' })
                  .type(InputType.Number)
                  .width('100%').height(44)
                  .backgroundColor(Theme.mint)
                  .borderRadius(12)
                  .fontSize(13)
                  .onChange((value: string) => {
                    this.priorityText = value;
                    this.errorText = '';
                  })
              }
              .layoutWeight(1)

              Column({ space: 6 }) {
                this.fieldLabel('冷却时间（分钟）')
                TextInput({ text: this.cooldownText, placeholder: '1~1440' })
                  .type(InputType.Number)
                  .width('100%').height(44)
                  .backgroundColor(Theme.mint)
                  .borderRadius(12)
                  .fontSize(13)
                  .onChange((value: string) => {
                    this.cooldownText = value;
                    this.errorText = '';
                  })
              }
              .layoutWeight(1)
            }
            .width('100%')

            Row() {
              Column({ space: 2 }) {
                Text('启用规则').fontSize(13).fontColor(Theme.text)
                Text('停用后保存的规则不会参与自动化判断').fontSize(9).fontColor(Theme.textSecondary)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
              Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
                .selectedColor(Theme.green)
                .onChange((value: boolean) => {
                  this.ruleEnabled = value;
                })
            }
            .width('100%')
          }

          if (this.errorText.length > 0) {
            Text(this.errorText)
              .fontSize(11)
              .fontColor(Theme.danger)
              .width('100%')
              .padding(10)
              .backgroundColor(Theme.dangerSoft)
              .borderRadius(10)
          }

          Text('说明：规则仅在「自动模式 + 自动化总开关开启」时执行；传感器故障或设备故障时规则会被跳过。')
            .fontSize(9)
            .fontColor(Theme.textLight)

          Button(this.isEdit ? '保存规则' : '创建规则')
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
