export enum RunMode {
  MANUAL = 'manual',
  AUTO = 'auto',
  EXPERIMENT = 'experiment'
}

export enum DeviceType {
  FAN = 'fan',
  HUMIDIFIER = 'humidifier',
  HVAC = 'hvac',
  GROW_LIGHT = 'growLight',
  IRRIGATION_PUMP = 'irrigationPump',
  CIRCULATION_PUMP = 'circulationPump',
  CO2_GENERATOR = 'co2Generator',
  NUTRIENT_DISPENSER = 'nutrientDispenser'
}

export enum DeviceRunState {
  RUNNING = 'running',
  STANDBY = 'standby',
  FAULT = 'fault'
}

export enum MetricType {
  TEMPERATURE = 'temperature',
  HUMIDITY = 'humidity',
  LIGHT = 'light',
  CO2 = 'co2',
  SOIL_MOISTURE = 'soilMoisture',
  SOIL_TEMP = 'soilTemp'
}

export enum CompareOperator {
  GREATER = 'gt',
  GREATER_EQUAL = 'gte',
  LESS = 'lt',
  LESS_EQUAL = 'lte'
}

export enum RuleAction {
  TURN_ON = 'turnOn',
  TURN_OFF = 'turnOff'
}

export enum EventLevel {
  INFO = 'info',
  WARNING = 'warning',
  DANGER = 'danger'
}

export interface EnvRanges {
  tempMin: number;
  tempMax: number;
  humidityMin: number;
  humidityMax: number;
  lightMin: number;
  lightMax: number;
  co2Min: number;
  co2Max: number;
  soilMin: number;
  soilMax: number;
  soilTempMin: number;
  soilTempMax: number;
}

export interface EnvironmentData {
  temperature: number;
  humidity: number;
  light: number;
  co2: number;
  soilMoisture: number;
  soilTemp: number;
  nutrientTemp: number;
  ph: number;
  timestamp: number;
}

export interface Plant {
  id: string;
  name: string;
  speciesKey: string;
  category: string;
  icon: string;
  quantity: number;
  plantedAt: number;
  stage: string;
  stageIndex: number;
  progress: number;
  health: number;
  needs: EnvRanges;
  lastWateredAt: number;
  lastFertilizedAt: number;
  lastPrunedAt: number;
  notes: string;
}

export interface Device {
  id: string;
  name: string;
  type: DeviceType;
  icon: string;
  isOn: boolean;
  state: DeviceRunState;
  power: number;
  health: number;
  fault: boolean;
  runMinutes: number;
  energyKwh: number;
  faultReason: string;
}

export interface AutomationRule {
  id: string;
  name: string;
  enabled: boolean;
  metric: MetricType;
  operator: CompareOperator;
  threshold: number;
  deviceId: string;
  action: RuleAction;
  priority: number;
  cooldownMinutes: number;
  lastTriggeredAt: number;
  triggerCount: number;
}

export interface IrrigationRecord {
  id: string;
  plantId: string;
  plantName: string;
  startedAt: number;
  durationSec: number;
  waterUsed: number;
  mode: string;
  createdAt: number;
}

export interface GrowthRecord {
  id: string;
  plantId: string;
  plantName: string;
  stage: string;
  health: number;
  progress: number;
  temperature: number;
  humidity: number;
  light: number;
  soilMoisture: number;
  createdAt: number;
}

export interface EnvironmentRecord {
  id: string;
  temperature: number;
  humidity: number;
  light: number;
  co2: number;
  soilMoisture: number;
  soilTemp: number;
  createdAt: number;
}

export interface SystemEvent {
  id: string;
  eventKey: string;
  name: string;
  level: EventLevel;
  description: string;
  handled: boolean;
  createdAt: number;
  resolvedAt: number;
}

export interface OperationLog {
  id: string;
  category: string;
  description: string;
  createdAt: number;
}

export interface IrrigationConfig {
  durationSec: number;
  targetSoil: number;
  autoEnabled: boolean;
  autoThreshold: number;
}

export interface ResourceState {
  waterLiters: number;
  waterCapacity: number;
  nutrientLiters: number;
  nutrientCapacity: number;
}

export interface ClimateTargets {
  temperature: number;
  humidity: number;
  co2: number;
  soilMoisture: number;
}

export interface SensorFaultState {
  temperature: boolean;
  humidity: boolean;
  light: boolean;
  co2: boolean;
  soil: boolean;
}

export interface HealthEvaluation {
  score: number;
  issues: string[];
  suitable: boolean;
}

export interface StageInfo {
  index: number;
  name: string;
  start: number;
  end: number;
}

export interface GrowthStageDef {
  name: string;
  start: number;
  end: number;
}

export interface PlantProfile {
  key: string;
  name: string;
  category: string;
  icon: string;
  totalDays: number;
  needs: EnvRanges;
  stages: GrowthStageDef[];
  description: string;
}

export interface SelfTestResult {
  name: string;
  passed: boolean;
  detail: string;
}

export function clamp(value: number, min: number, max: number): number {
  if (value < min) {
    return min;
  }
  if (value > max) {
    return max;
  }
  return value;
}

export function round2(value: number): number {
  return Math.round(value * 100) / 100;
}

export function generateId(prefix: string): string {
  const time = Date.now().toString(36);
  const rand = Math.floor(Math.random() * 1679616).toString(36);
  return prefix + '-' + time + '-' + rand;
}

export function parseRunMode(value: string): RunMode {
  if (value === RunMode.MANUAL) {
    return RunMode.MANUAL;
  }
  if (value === RunMode.EXPERIMENT) {
    return RunMode.EXPERIMENT;
  }
  return RunMode.AUTO;
}

export function runModeLabel(mode: RunMode): string {
  if (mode === RunMode.MANUAL) {
    return '手动模式';
  }
  if (mode === RunMode.EXPERIMENT) {
    return '实验模式';
  }
  return '自动模式';
}

export function runModeShortLabel(mode: RunMode): string {
  if (mode === RunMode.MANUAL) {
    return '手动';
  }
  if (mode === RunMode.EXPERIMENT) {
    return '实验';
  }
  return '自动';
}

export function runModeDescription(mode: RunMode): string {
  if (mode === RunMode.MANUAL) {
    return '设备仅响应人工操作，自动化规则暂停执行，适合手动演示与检修。';
  }
  if (mode === RunMode.EXPERIMENT) {
    return '自动化规则暂停，可手动调整环境目标，观察植物在设定条件下的生长表现。';
  }
  return '自动化规则持续运行，根据环境阈值自动控制设备，维持温室稳定。';
}

export function metricLabel(metric: MetricType): string {
  if (metric === MetricType.TEMPERATURE) {
    return '空气温度';
  }
  if (metric === MetricType.HUMIDITY) {
    return '空气湿度';
  }
  if (metric === MetricType.LIGHT) {
    return '光照强度';
  }
  if (metric === MetricType.CO2) {
    return '二氧化碳';
  }
  if (metric === MetricType.SOIL_MOISTURE) {
    return '土壤湿度';
  }
  return '土壤温度';
}

export function metricShortLabel(metric: MetricType): string {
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

export function metricUnit(metric: MetricType): string {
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

export function metricIcon(metric: MetricType): string {
  if (metric === MetricType.TEMPERATURE) {
    return '🌡️';
  }
  if (metric === MetricType.HUMIDITY) {
    return '💧';
  }
  if (metric === MetricType.LIGHT) {
    return '☀️';
  }
  if (metric === MetricType.CO2) {
    return '🫧';
  }
  if (metric === MetricType.SOIL_MOISTURE) {
    return '🌱';
  }
  return '🪨';
}

export function metricValue(env: EnvironmentData, metric: MetricType): number {
  if (metric === MetricType.TEMPERATURE) {
    return env.temperature;
  }
  if (metric === MetricType.HUMIDITY) {
    return env.humidity;
  }
  if (metric === MetricType.LIGHT) {
    return env.light;
  }
  if (metric === MetricType.CO2) {
    return env.co2;
  }
  if (metric === MetricType.SOIL_MOISTURE) {
    return env.soilMoisture;
  }
  return env.soilTemp;
}

export function recordValue(record: EnvironmentRecord, metric: MetricType): number {
  if (metric === MetricType.TEMPERATURE) {
    return record.temperature;
  }
  if (metric === MetricType.HUMIDITY) {
    return record.humidity;
  }
  if (metric === MetricType.LIGHT) {
    return record.light;
  }
  if (metric === MetricType.CO2) {
    return record.co2;
  }
  if (metric === MetricType.SOIL_MOISTURE) {
    return record.soilMoisture;
  }
  return record.soilTemp;
}

export function compareValue(value: number, op: CompareOperator, threshold: number): boolean {
  if (op === CompareOperator.GREATER) {
    return value > threshold;
  }
  if (op === CompareOperator.GREATER_EQUAL) {
    return value >= threshold;
  }
  if (op === CompareOperator.LESS) {
    return value < threshold;
  }
  return value <= threshold;
}

export function compareSymbol(op: CompareOperator): string {
  if (op === CompareOperator.GREATER) {
    return '>';
  }
  if (op === CompareOperator.GREATER_EQUAL) {
    return '≥';
  }
  if (op === CompareOperator.LESS) {
    return '<';
  }
  return '≤';
}

export function compareText(op: CompareOperator): string {
  if (op === CompareOperator.GREATER) {
    return '高于';
  }
  if (op === CompareOperator.GREATER_EQUAL) {
    return '不低于';
  }
  if (op === CompareOperator.LESS) {
    return '低于';
  }
  return '不高于';
}

export function deviceTypeLabel(type: DeviceType): string {
  if (type === DeviceType.FAN) {
    return '通风风机';
  }
  if (type === DeviceType.HUMIDIFIER) {
    return '加湿设备';
  }
  if (type === DeviceType.HVAC) {
    return '温控设备';
  }
  if (type === DeviceType.GROW_LIGHT) {
    return '补光灯';
  }
  if (type === DeviceType.IRRIGATION_PUMP) {
    return '灌溉水泵';
  }
  if (type === DeviceType.CIRCULATION_PUMP) {
    return '水培循环泵';
  }
  if (type === DeviceType.CO2_GENERATOR) {
    return 'CO₂ 补充设备';
  }
  return '营养液供给设备';
}

export function deviceTypeIcon(type: DeviceType): string {
  if (type === DeviceType.FAN) {
    return '🌀';
  }
  if (type === DeviceType.HUMIDIFIER) {
    return '💦';
  }
  if (type === DeviceType.HVAC) {
    return '❄️';
  }
  if (type === DeviceType.GROW_LIGHT) {
    return '💡';
  }
  if (type === DeviceType.IRRIGATION_PUMP) {
    return '🚰';
  }
  if (type === DeviceType.CIRCULATION_PUMP) {
    return '♻️';
  }
  if (type === DeviceType.CO2_GENERATOR) {
    return '🫧';
  }
  return '🧪';
}

export function eventLevelLabel(level: EventLevel): string {
  if (level === EventLevel.DANGER) {
    return '严重';
  }
  if (level === EventLevel.WARNING) {
    return '警告';
  }
  return '提示';
}

export function actionLabel(action: RuleAction): string {
  if (action === RuleAction.TURN_ON) {
    return '开启';
  }
  return '关闭';
}

export function cloneNeeds(needs: EnvRanges): EnvRanges {
  return {
    tempMin: needs.tempMin,
    tempMax: needs.tempMax,
    humidityMin: needs.humidityMin,
    humidityMax: needs.humidityMax,
    lightMin: needs.lightMin,
    lightMax: needs.lightMax,
    co2Min: needs.co2Min,
    co2Max: needs.co2Max,
    soilMin: needs.soilMin,
    soilMax: needs.soilMax,
    soilTempMin: needs.soilTempMin,
    soilTempMax: needs.soilTempMax
  };
}
