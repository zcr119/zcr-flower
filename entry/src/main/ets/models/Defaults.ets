import {
  AutomationRule,
  ClimateTargets,
  CompareOperator,
  Device,
  DeviceRunState,
  DeviceType,
  EnvironmentData,
  IrrigationConfig,
  MetricType,
  Plant,
  ResourceState,
  RuleAction
} from './Models';
import { getPlantProfile, profileNeedsCopy, stageInfoFor } from './PlantLibrary';

function daysAgo(days: number): number {
  return Date.now() - days * 24 * 60 * 60 * 1000;
}

export function createInitialEnvironment(): EnvironmentData {
  return {
    temperature: 24.2,
    humidity: 62,
    light: 28000,
    co2: 620,
    soilMoisture: 58,
    soilTemp: 22.5,
    nutrientTemp: 22.0,
    ph: 6.3,
    timestamp: Date.now()
  };
}

export function createDefaultClimateTargets(): ClimateTargets {
  return {
    temperature: 24,
    humidity: 65,
    co2: 700,
    soilMoisture: 60
  };
}

export function createDefaultResources(): ResourceState {
  return {
    waterLiters: 200,
    waterCapacity: 200,
    nutrientLiters: 20,
    nutrientCapacity: 20
  };
}

export function createDefaultIrrigationConfig(): IrrigationConfig {
  return {
    durationSec: 15,
    targetSoil: 65,
    autoEnabled: true,
    autoThreshold: 35
  };
}

function createPlant(id: string, speciesKey: string, quantity: number, plantedDaysAgo: number,
  progress: number, health: number): Plant {
  const profile = getPlantProfile(speciesKey);
  const stage = stageInfoFor(profile, progress);
  return {
    id: id,
    name: profile.name,
    speciesKey: profile.key,
    category: profile.category,
    icon: profile.icon,
    quantity: quantity,
    plantedAt: daysAgo(plantedDaysAgo),
    stage: stage.name,
    stageIndex: stage.index,
    progress: progress,
    health: health,
    needs: profileNeedsCopy(profile),
    lastWateredAt: daysAgo(1),
    lastFertilizedAt: daysAgo(5),
    lastPrunedAt: 0,
    notes: profile.description
  };
}

export function createDefaultPlants(): Plant[] {
  return [
    createPlant('plant-tomato', 'tomato', 24, 40, 46, 92),
    createPlant('plant-lettuce', 'lettuce', 30, 20, 62, 95),
    createPlant('plant-strawberry', 'strawberry', 12, 55, 32, 88),
    createPlant('plant-cucumber', 'cucumber', 18, 30, 70, 90),
    createPlant('plant-wheat', 'wheat', 40, 10, 16, 93),
    createPlant('plant-mint', 'mint', 16, 25, 55, 96)
  ];
}

export function createDefaultDevices(): Device[] {
  return [
    {
      id: 'dev-fan', name: '通风风机', type: DeviceType.FAN, icon: '🌀',
      isOn: false, state: DeviceRunState.STANDBY, power: 120, health: 98,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    },
    {
      id: 'dev-humidifier', name: '加湿设备', type: DeviceType.HUMIDIFIER, icon: '💦',
      isOn: false, state: DeviceRunState.STANDBY, power: 300, health: 96,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    },
    {
      id: 'dev-hvac', name: '温控设备', type: DeviceType.HVAC, icon: '❄️',
      isOn: false, state: DeviceRunState.STANDBY, power: 1500, health: 94,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    },
    {
      id: 'dev-grow-light', name: '补光灯', type: DeviceType.GROW_LIGHT, icon: '💡',
      isOn: false, state: DeviceRunState.STANDBY, power: 400, health: 99,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    },
    {
      id: 'dev-irrigation-pump', name: '灌溉水泵', type: DeviceType.IRRIGATION_PUMP, icon: '🚰',
      isOn: false, state: DeviceRunState.STANDBY, power: 750, health: 97,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    },
    {
      id: 'dev-circulation-pump', name: '水培循环泵', type: DeviceType.CIRCULATION_PUMP, icon: '♻️',
      isOn: false, state: DeviceRunState.STANDBY, power: 200, health: 98,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    },
    {
      id: 'dev-co2-generator', name: 'CO₂ 补充设备', type: DeviceType.CO2_GENERATOR, icon: '🫧',
      isOn: false, state: DeviceRunState.STANDBY, power: 250, health: 95,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    },
    {
      id: 'dev-nutrient-dispenser', name: '营养液供给设备', type: DeviceType.NUTRIENT_DISPENSER, icon: '🧪',
      isOn: false, state: DeviceRunState.STANDBY, power: 150, health: 97,
      fault: false, runMinutes: 0, energyKwh: 0, faultReason: ''
    }
  ];
}

function rule(id: string, name: string, metric: MetricType, operator: CompareOperator, threshold: number,
  deviceId: string, action: RuleAction, priority: number, cooldownMinutes: number): AutomationRule {
  return {
    id: id, name: name, enabled: true, metric: metric, operator: operator, threshold: threshold,
    deviceId: deviceId, action: action, priority: priority, cooldownMinutes: cooldownMinutes,
    lastTriggeredAt: 0, triggerCount: 0
  };
}

export function createDefaultRules(): AutomationRule[] {
  return [
    rule('rule-temp-high', '高温自动通风', MetricType.TEMPERATURE, CompareOperator.GREATER, 30,
      'dev-fan', RuleAction.TURN_ON, 1, 30),
    rule('rule-temp-cool', '温度回落停风机', MetricType.TEMPERATURE, CompareOperator.LESS, 27,
      'dev-fan', RuleAction.TURN_OFF, 5, 30),
    rule('rule-humidity-low', '低湿自动加湿', MetricType.HUMIDITY, CompareOperator.LESS, 40,
      'dev-humidifier', RuleAction.TURN_ON, 2, 30),
    rule('rule-humidity-ok', '湿度恢复停加湿', MetricType.HUMIDITY, CompareOperator.GREATER, 60,
      'dev-humidifier', RuleAction.TURN_OFF, 5, 30),
    rule('rule-light-low', '光照不足自动补光', MetricType.LIGHT, CompareOperator.LESS, 15000,
      'dev-grow-light', RuleAction.TURN_ON, 3, 60),
    rule('rule-light-ok', '光照充足停补光', MetricType.LIGHT, CompareOperator.GREATER, 25000,
      'dev-grow-light', RuleAction.TURN_OFF, 6, 60),
    rule('rule-soil-low', '土壤缺水自动灌溉', MetricType.SOIL_MOISTURE, CompareOperator.LESS, 35,
      'dev-irrigation-pump', RuleAction.TURN_ON, 1, 120),
    rule('rule-soil-ok', '土壤湿润停灌溉', MetricType.SOIL_MOISTURE, CompareOperator.GREATER, 55,
      'dev-irrigation-pump', RuleAction.TURN_OFF, 6, 60),
    rule('rule-co2-low', 'CO₂ 不足自动补充', MetricType.CO2, CompareOperator.LESS, 500,
      'dev-co2-generator', RuleAction.TURN_ON, 3, 60),
    rule('rule-co2-ok', 'CO₂ 充足停补充', MetricType.CO2, CompareOperator.GREATER, 900,
      'dev-co2-generator', RuleAction.TURN_OFF, 6, 60),
    rule('rule-temp-hvac', '高温启动温控', MetricType.TEMPERATURE, CompareOperator.GREATER, 32,
      'dev-hvac', RuleAction.TURN_ON, 1, 60),
    rule('rule-temp-hvac-off', '温度适宜停温控', MetricType.TEMPERATURE, CompareOperator.LESS, 24,
      'dev-hvac', RuleAction.TURN_OFF, 5, 60)
  ];
}
