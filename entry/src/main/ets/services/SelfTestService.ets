import {
  AutomationRule,
  CompareOperator,
  compareValue,
  EnvironmentData,
  EventLevel,
  EnvRanges,
  Plant,
  RunMode,
  SelfTestResult,
  StageInfo
} from '../models/Models';
import { getPlantProfile, stageInfoFor } from '../models/PlantLibrary';
import { AutomationService } from './AutomationService';
import { IrrigationService } from './IrrigationService';
import { PlantService } from './PlantService';

export class SelfTestService {
  private static add(results: SelfTestResult[], name: string, passed: boolean, detail: string): void {
    results.push({ name: name, passed: passed, detail: detail });
  }

  static run(): SelfTestResult[] {
    const results: SelfTestResult[] = [];

    SelfTestService.add(results, '规则判断：高于阈值触发',
      compareValue(30.5, CompareOperator.GREATER, 30),
      '30.5 > 30 应返回 true');
    SelfTestService.add(results, '规则边界：等于阈值不满足“高于”',
      compareValue(30, CompareOperator.GREATER, 30) === false,
      '30 > 30 应返回 false');
    SelfTestService.add(results, '规则边界：等于阈值满足“不低于”',
      compareValue(30, CompareOperator.GREATER_EQUAL, 30),
      '30 ≥ 30 应返回 true');
    SelfTestService.add(results, '规则判断：低于阈值触发',
      compareValue(34, CompareOperator.LESS, 35),
      '34 < 35 应返回 true');

    const tomato = getPlantProfile('tomato');
    const healthyEnv: EnvironmentData = {
      temperature: 24, humidity: 68, light: 30000, co2: 700,
      soilMoisture: 70, soilTemp: 20, nutrientTemp: 21, ph: 6.3,
      timestamp: new Date(2026, 0, 1, 12, 0, 0).getTime()
    };
    const goodPlant: Plant = {
      id: 'test-good', name: '测试番茄', speciesKey: 'tomato', category: tomato.category,
      icon: tomato.icon, quantity: 1, plantedAt: Date.now(), stage: '生长期', stageIndex: 3,
      progress: 30, health: 90, needs: tomato.needs,
      lastWateredAt: 0, lastFertilizedAt: 0, lastPrunedAt: 0, notes: ''
    };
    const goodEvaluation = PlantService.evaluateHealth(goodPlant, healthyEnv, healthyEnv.timestamp);
    SelfTestService.add(results, '健康度：适宜环境得分为 100',
      goodEvaluation.score === 100,
      '当前评分 ' + goodEvaluation.score);

    const badEnv: EnvironmentData = {
      temperature: 40, humidity: 20, light: 90000, co2: 300,
      soilMoisture: 15, soilTemp: 35, nutrientTemp: 32, ph: 7.8,
      timestamp: new Date(2026, 0, 1, 12, 0, 0).getTime()
    };
    const badEvaluation = PlantService.evaluateHealth(goodPlant, badEnv, badEnv.timestamp);
    SelfTestService.add(results, '健康度：极端环境显著下降',
      badEvaluation.score < 60 && !badEvaluation.suitable,
      '极端环境评分 ' + badEvaluation.score);

    const stageEarly: StageInfo = stageInfoFor(tomato, 7.5);
    SelfTestService.add(results, '生长阶段：进度 7.5% 为发芽期',
      stageEarly.name === '发芽期', '当前阶段 ' + stageEarly.name);
    const stageEnd: StageInfo = stageInfoFor(tomato, 100);
    SelfTestService.add(results, '生长阶段：进度 100% 为成熟期',
      stageEnd.name === '成熟期', '当前阶段 ' + stageEnd.name);

    const fast = PlantService.growthIncrement(90, 1440, 95, 30000);
    const slow = PlantService.growthIncrement(90, 1440, 20, 30000);
    SelfTestService.add(results, '生长计算：健康度高生长更快',
      fast > slow && slow > 0, '健康 95 增量 ' + fast.toFixed(3) + '%，健康 20 增量 ' + slow.toFixed(3) + '%');

    SelfTestService.add(results, '灌溉：水量不足拒绝启动',
      IrrigationService.canStartManual(2, false) === '蓄水量不足',
      '2L 水量应被拒绝');
    SelfTestService.add(results, '灌溉：设备故障拒绝启动',
      IrrigationService.canStartManual(50, true) === '灌溉水泵故障',
      '故障水泵应被拒绝');
    SelfTestService.add(results, '灌溉：水量充足允许启动',
      IrrigationService.canStartManual(50, false) === '',
      '50L 且无故障应允许启动');

    SelfTestService.add(results, '自动化：手动模式不越权',
      AutomationService.canRun(RunMode.MANUAL, true) === false,
      '手动模式下规则不应执行');
    SelfTestService.add(results, '自动化：总开关关闭不执行',
      AutomationService.canRun(RunMode.AUTO, false) === false,
      '总开关关闭时规则不应执行');
    SelfTestService.add(results, '自动化：实验模式规则暂停',
      AutomationService.canRun(RunMode.EXPERIMENT, true) === false,
      '实验模式下规则不应执行');

    const now = 1000000;
    SelfTestService.add(results, '冷却时间：未到冷却时间不重复触发',
      AutomationService.cooldownElapsed(now - 10 * 60000, now, 30) === false,
      '10 分钟前触发、冷却 30 分钟，应不可触发');
    SelfTestService.add(results, '冷却时间：达到冷却时间可再次触发',
      AutomationService.cooldownElapsed(now - 30 * 60000, now, 30) === true,
      '30 分钟前触发、冷却 30 分钟，应可触发');

    return results;
  }
}
