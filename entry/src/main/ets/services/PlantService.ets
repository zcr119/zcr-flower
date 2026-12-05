import {
  clamp,
  EnvironmentData,
  EventLevel,
  generateId,
  GrowthRecord,
  HealthEvaluation,
  Plant,
  round2
} from '../models/Models';
import { getPlantProfile, profileNeedsCopy, stageInfoFor } from '../models/PlantLibrary';
import { PlantRepository } from '../repositories/PlantRepository';
import { RecordRepository } from '../repositories/RecordRepository';
import { AuditService } from './AuditService';
import { EventService } from './EventService';
import { GreenhouseStore } from './GreenhouseStore';

export class PlantService {
  private static rangePenalty(value: number, min: number, max: number, maxPenalty: number): number {
    if (value >= min && value <= max) {
      return 0;
    }
    const span = Math.max(1, max - min);
    let ratio = 0;
    if (value < min) {
      ratio = (min - value) / span;
    } else {
      ratio = (value - max) / span;
    }
    return clamp(ratio * maxPenalty * 2, 0, maxPenalty);
  }

  static evaluateHealth(plant: Plant, env: EnvironmentData, simTimeMs: number): HealthEvaluation {
    const needs = plant.needs;
    const issues: string[] = [];
    let penalty = 0;

    const tempPenalty = PlantService.rangePenalty(env.temperature, needs.tempMin, needs.tempMax, 24);
    if (tempPenalty > 0) {
      penalty += tempPenalty;
      issues.push('空气温度 ' + env.temperature.toFixed(1) + '℃ 不在适宜范围 ' +
        needs.tempMin.toFixed(0) + '~' + needs.tempMax.toFixed(0) + '℃');
    }

    const humidityPenalty = PlantService.rangePenalty(env.humidity, needs.humidityMin, needs.humidityMax, 14);
    if (humidityPenalty > 0) {
      penalty += humidityPenalty;
      issues.push('空气湿度 ' + env.humidity.toFixed(0) + '% 不在适宜范围 ' +
        needs.humidityMin.toFixed(0) + '~' + needs.humidityMax.toFixed(0) + '%');
    }

    const hour = new Date(simTimeMs).getHours();
    if (hour >= 6 && hour < 20) {
      const lightPenalty = PlantService.rangePenalty(env.light, needs.lightMin, needs.lightMax, 18);
      if (lightPenalty > 0) {
        penalty += lightPenalty;
        issues.push('光照 ' + Math.round(env.light) + ' lx 不在适宜范围 ' +
          Math.round(needs.lightMin) + '~' + Math.round(needs.lightMax) + ' lx');
      }
    }

    const co2Penalty = PlantService.rangePenalty(env.co2, needs.co2Min, needs.co2Max, 10);
    if (co2Penalty > 0) {
      penalty += co2Penalty;
      issues.push('二氧化碳 ' + env.co2.toFixed(0) + ' ppm 不在适宜范围 ' +
        needs.co2Min.toFixed(0) + '~' + needs.co2Max.toFixed(0) + ' ppm');
    }

    const soilPenalty = PlantService.rangePenalty(env.soilMoisture, needs.soilMin, needs.soilMax, 20);
    if (soilPenalty > 0) {
      penalty += soilPenalty;
      issues.push('土壤湿度 ' + env.soilMoisture.toFixed(0) + '% 不在适宜范围 ' +
        needs.soilMin.toFixed(0) + '~' + needs.soilMax.toFixed(0) + '%');
    }

    const soilTempPenalty = PlantService.rangePenalty(env.soilTemp, needs.soilTempMin, needs.soilTempMax, 8);
    if (soilTempPenalty > 0) {
      penalty += soilTempPenalty;
      issues.push('土壤温度 ' + env.soilTemp.toFixed(1) + '℃ 不在适宜范围 ' +
        needs.soilTempMin.toFixed(0) + '~' + needs.soilTempMax.toFixed(0) + '℃');
    }

    const score = Math.round(clamp(100 - penalty, 0, 100));
    return {
      score: score,
      issues: issues,
      suitable: score >= 70
    };
  }

  static growthIncrement(totalDays: number, minutes: number, health: number, light: number): number {
    const dayFraction = minutes / 1440;
    const healthFactor = 0.15 + 0.85 * (health / 100);
    const lightFactor = light < 3000 ? 0.3 : 1.0;
    return dayFraction / Math.max(1, totalDays) * 100 * healthFactor * lightFactor;
  }

  static environmentScore(): number {
    const store = GreenhouseStore.getInstance();
    if (store.plants.length === 0) {
      return 80;
    }
    let sum = 0;
    for (let i = 0; i < store.plants.length; i++) {
      sum += PlantService.evaluateHealth(store.plants[i], store.env, store.simTimeMs).score;
    }
    return Math.round(sum / store.plants.length);
  }

  static updateGrowth(minutes: number): void {
    const store = GreenhouseStore.getInstance();
    for (let i = 0; i < store.plants.length; i++) {
      const plant = store.plants[i];
      const evaluation = PlantService.evaluateHealth(plant, store.env, store.simTimeMs);
      plant.health = clamp(plant.health + (evaluation.score - plant.health) * 0.06, 5, 100);
      const profile = getPlantProfile(plant.speciesKey);
      plant.progress = clamp(plant.progress +
        PlantService.growthIncrement(profile.totalDays, minutes, plant.health, store.env.light), 0, 100);
      const stage = stageInfoFor(profile, plant.progress);
      if (stage.index !== plant.stageIndex || stage.name !== plant.stage) {
        const previous = plant.stage;
        plant.stageIndex = stage.index;
        plant.stage = stage.name;
        EventService.note('生长阶段变化', EventLevel.INFO,
          plant.name + ' 从' + previous + '进入' + stage.name + '，生长进度 ' + plant.progress.toFixed(1) + '%');
        PlantService.recordSnapshot(plant, true);
      }
    }
  }

  static recordSnapshot(plant: Plant, persistDb: boolean): GrowthRecord {
    const store = GreenhouseStore.getInstance();
    const env = store.env;
    const record: GrowthRecord = {
      id: generateId('growth'),
      plantId: plant.id,
      plantName: plant.name,
      stage: plant.stage,
      health: round2(plant.health),
      progress: round2(plant.progress),
      temperature: round2(env.temperature),
      humidity: round2(env.humidity),
      light: Math.round(env.light),
      soilMoisture: round2(env.soilMoisture),
      createdAt: Date.now()
    };
    store.growthHistory.unshift(record);
    if (store.growthHistory.length > 600) {
      store.growthHistory.pop();
    }
    if (persistDb) {
      RecordRepository.insertGrowth(record).catch((error: Error) => {
        console.error('写入生长记录失败: ' + error.message);
      });
    }
    return record;
  }

  static addPlant(name: string, speciesKey: string, quantity: number, plantedDaysAgo: number, notes: string): Plant {
    const store = GreenhouseStore.getInstance();
    const profile = getPlantProfile(speciesKey);
    const stage = stageInfoFor(profile, 0);
    const plant: Plant = {
      id: generateId('plant'),
      name: name.length > 0 ? name : profile.name,
      speciesKey: profile.key,
      category: profile.category,
      icon: profile.icon,
      quantity: Math.max(1, Math.round(quantity)),
      plantedAt: Date.now() - Math.max(0, plantedDaysAgo) * 24 * 60 * 60 * 1000,
      stage: stage.name,
      stageIndex: stage.index,
      progress: 0,
      health: 100,
      needs: profileNeedsCopy(profile),
      lastWateredAt: 0,
      lastFertilizedAt: 0,
      lastPrunedAt: 0,
      notes: notes
    };
    store.plants.push(plant);
    PlantRepository.save(plant).catch((error: Error) => {
      console.error('保存植物失败: ' + error.message);
    });
    PlantService.recordSnapshot(plant, true);
    AuditService.log('植物管理', '添加植物 ' + plant.name + ' × ' + plant.quantity);
    store.bump();
    return plant;
  }

  static updatePlant(id: string, name: string, quantity: number, plantedDaysAgo: number, notes: string): boolean {
    const store = GreenhouseStore.getInstance();
    const plant = store.findPlant(id);
    if (plant === null) {
      return false;
    }
    plant.name = name.length > 0 ? name : plant.name;
    plant.quantity = Math.max(1, Math.round(quantity));
    plant.plantedAt = Date.now() - Math.max(0, plantedDaysAgo) * 24 * 60 * 60 * 1000;
    plant.notes = notes;
    PlantRepository.save(plant).catch((error: Error) => {
      console.error('保存植物失败: ' + error.message);
    });
    AuditService.log('植物管理', '更新植物资料 ' + plant.name);
    store.bump();
    return true;
  }

  static deletePlant(id: string): boolean {
    const store = GreenhouseStore.getInstance();
    const index = store.plants.findIndex((item: Plant) => item.id === id);
    if (index < 0) {
      return false;
    }
    const plant = store.plants[index];
    store.plants.splice(index, 1);
    PlantRepository.remove(id).catch((error: Error) => {
      console.error('删除植物失败: ' + error.message);
    });
    RecordRepository.removeGrowthByPlant(id).catch((error: Error) => {
      console.error('清理生长记录失败: ' + error.message);
    });
    store.growthHistory = store.growthHistory.filter((record: GrowthRecord) => record.plantId !== id);
    AuditService.log('植物管理', '删除植物 ' + plant.name + ' 及其生长记录');
    store.bump();
    return true;
  }

  static care(plantId: string, action: string): boolean {
    const store = GreenhouseStore.getInstance();
    const plant = store.findPlant(plantId);
    if (plant === null) {
      return false;
    }
    const now = Date.now();
    if (action === 'water') {
      plant.lastWateredAt = now;
      plant.health = clamp(plant.health + 2, 5, 100);
      store.env.soilMoisture = clamp(store.env.soilMoisture + 3, 5, 95);
      AuditService.log('植物养护', '为 ' + plant.name + ' 浇水');
    } else if (action === 'fertilize') {
      plant.lastFertilizedAt = now;
      plant.health = clamp(plant.health + 3, 5, 100);
      AuditService.log('植物养护', '为 ' + plant.name + ' 施肥');
    } else {
      plant.lastPrunedAt = now;
      plant.health = clamp(plant.health + 1, 5, 100);
      AuditService.log('植物养护', '为 ' + plant.name + ' 修剪');
    }
    PlantRepository.save(plant).catch((error: Error) => {
      console.error('保存植物失败: ' + error.message);
    });
    PlantService.recordSnapshot(plant, true);
    store.bump();
    return true;
  }

  static estimateDaysToMature(plant: Plant): number {
    if (plant.progress >= 100) {
      return 0;
    }
    const profile = getPlantProfile(plant.speciesKey);
    const healthFactor = Math.max(0.15, 0.15 + 0.85 * plant.health / 100);
    return Math.max(1, Math.round(((100 - plant.progress) / 100 * profile.totalDays) / healthFactor));
  }
}
