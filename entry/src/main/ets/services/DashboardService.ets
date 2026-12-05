import { Device, EventLevel, Plant, RunMode, SystemEvent } from '../models/Models';
import { GreenhouseStore } from './GreenhouseStore';
import { PlantService } from './PlantService';

export interface DashboardAlert {
  id: string;
  name: string;
  level: EventLevel;
  description: string;
  createdAt: number;
}

export interface DashboardPlantSummary {
  species: number;
  quantity: number;
  growingSpecies: number;
  matureSpecies: number;
  averageHealth: number;
  healthy: number;
  subHealthy: number;
  stressed: number;
}

export interface DashboardResourceSummary {
  waterLiters: number;
  waterCapacity: number;
  waterPercent: number;
  nutrientLiters: number;
  nutrientCapacity: number;
  nutrientPercent: number;
  currentPower: number;
  totalEnergyKwh: number;
}

export interface DashboardDeviceSummary {
  total: number;
  running: number;
  standby: number;
  fault: number;
  averageHealth: number;
}

export interface DashboardAutomationSummary {
  status: string;
  mode: RunMode;
  enabled: boolean;
  enabledRules: number;
  totalRules: number;
  totalTriggers: number;
  lastTriggerAt: number;
}

export interface DashboardSummary {
  overallScore: number;
  overallLevel: string;
  overallAdvice: string;
  environmentScore: number;
  plantScore: number;
  deviceScore: number;
  resourceScore: number;
  plant: DashboardPlantSummary;
  resources: DashboardResourceSummary;
  devices: DashboardDeviceSummary;
  automation: DashboardAutomationSummary;
  alerts: DashboardAlert[];
  alertCount: number;
  dangerCount: number;
}

export class DashboardService {
  private static percent(value: number, total: number): number {
    if (total <= 0) {
      return 0;
    }
    return Math.round(Math.max(0, Math.min(100, value / total * 100)));
  }

  private static levelFor(score: number): string {
    if (score >= 85) {
      return '优秀';
    }
    if (score >= 70) {
      return '良好';
    }
    if (score >= 55) {
      return '一般';
    }
    return '较差';
  }

  private static adviceFor(score: number): string {
    if (score >= 85) {
      return '环境、设备与资源状态良好，保持当前管理策略。';
    }
    if (score >= 70) {
      return '整体运行稳定，建议关注评分偏低的植物或设备。';
    }
    if (score >= 55) {
      return '部分指标偏离目标，请检查环境、设备与自动化规则。';
    }
    return '整体状态较差，请立即处理异常、故障与资源不足。';
  }

  static summary(store: GreenhouseStore): DashboardSummary {
    let plantHealthSum = 0;
    let environmentSum = 0;
    let healthy = 0;
    let subHealthy = 0;
    let stressed = 0;
    let growingSpecies = 0;
    let matureSpecies = 0;
    let totalQuantity = 0;

    for (let i = 0; i < store.plants.length; i++) {
      const plant: Plant = store.plants[i];
      plantHealthSum += plant.health;
      totalQuantity += plant.quantity;
      environmentSum += PlantService.evaluateHealth(plant, store.env, store.simTimeMs).score;
      if (plant.health >= 85) {
        healthy++;
      } else if (plant.health >= 70) {
        subHealthy++;
      } else {
        stressed++;
      }
      if (plant.progress >= 100) {
        matureSpecies++;
      } else {
        growingSpecies++;
      }
    }

    const plantCount = store.plants.length;
    const plantScore = plantCount > 0 ? Math.round(plantHealthSum / plantCount) : 0;
    const environmentScore = plantCount > 0 ? Math.round(environmentSum / plantCount) : 0;

    let deviceHealthSum = 0;
    let running = 0;
    let fault = 0;
    for (let i = 0; i < store.devices.length; i++) {
      const device: Device = store.devices[i];
      deviceHealthSum += device.health;
      if (device.fault) {
        fault++;
      } else if (device.isOn) {
        running++;
      }
    }
    const deviceScore = store.devices.length > 0 ? Math.round(deviceHealthSum / store.devices.length) : 0;
    const standby = store.devices.length - running - fault;

    const waterPercent = DashboardService.percent(store.resources.waterLiters, store.resources.waterCapacity);
    const nutrientPercent = DashboardService.percent(store.resources.nutrientLiters, store.resources.nutrientCapacity);
    const resourceScore = Math.round((waterPercent + nutrientPercent) / 2);

    const overallScore = Math.round(
      plantScore * 0.45 + environmentScore * 0.30 + deviceScore * 0.15 + resourceScore * 0.10);

    let enabledRules = 0;
    let totalTriggers = 0;
    let lastTriggerAt = 0;
    for (let i = 0; i < store.rules.length; i++) {
      const rule = store.rules[i];
      if (rule.enabled) {
        enabledRules++;
      }
      totalTriggers += rule.triggerCount;
      if (rule.lastTriggeredAt > lastTriggerAt) {
        lastTriggerAt = rule.lastTriggeredAt;
      }
    }
    let automationStatus = '运行中';
    if (store.mode !== RunMode.AUTO) {
      automationStatus = '模式暂停';
    } else if (!store.automationEnabled) {
      automationStatus = '总开关关闭';
    } else if (enabledRules === 0) {
      automationStatus = '无启用规则';
    }

    const alerts: DashboardAlert[] = [];
    let dangerCount = 0;
    for (let i = 0; i < store.events.length; i++) {
      const event: SystemEvent = store.events[i];
      if (!event.handled && event.level !== EventLevel.INFO) {
        alerts.push({
          id: event.id,
          name: event.name,
          level: event.level,
          description: event.description,
          createdAt: event.createdAt
        });
        if (event.level === EventLevel.DANGER) {
          dangerCount++;
        }
      }
    }
    alerts.sort((a: DashboardAlert, b: DashboardAlert) => b.createdAt - a.createdAt);

    return {
      overallScore: overallScore,
      overallLevel: DashboardService.levelFor(overallScore),
      overallAdvice: DashboardService.adviceFor(overallScore),
      environmentScore: environmentScore,
      plantScore: plantScore,
      deviceScore: deviceScore,
      resourceScore: resourceScore,
      plant: {
        species: plantCount,
        quantity: totalQuantity,
        growingSpecies: growingSpecies,
        matureSpecies: matureSpecies,
        averageHealth: plantScore,
        healthy: healthy,
        subHealthy: subHealthy,
        stressed: stressed
      },
      resources: {
        waterLiters: store.resources.waterLiters,
        waterCapacity: store.resources.waterCapacity,
        waterPercent: waterPercent,
        nutrientLiters: store.resources.nutrientLiters,
        nutrientCapacity: store.resources.nutrientCapacity,
        nutrientPercent: nutrientPercent,
        currentPower: store.runningPower(),
        totalEnergyKwh: store.totalEnergyKwh()
      },
      devices: {
        total: store.devices.length,
        running: running,
        standby: standby,
        fault: fault,
        averageHealth: deviceScore
      },
      automation: {
        status: automationStatus,
        mode: store.mode,
        enabled: store.automationEnabled,
        enabledRules: enabledRules,
        totalRules: store.rules.length,
        totalTriggers: totalTriggers,
        lastTriggerAt: lastTriggerAt
      },
      alerts: alerts.slice(0, 3),
      alertCount: alerts.length,
      dangerCount: dangerCount
    };
  }
}
