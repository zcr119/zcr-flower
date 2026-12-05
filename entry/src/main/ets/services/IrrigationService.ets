import {
  clamp,
  DeviceType,
  EventLevel,
  generateId,
  IrrigationRecord,
  RunMode
} from '../models/Models';
import { RecordRepository } from '../repositories/RecordRepository';
import { AuditService } from './AuditService';
import { DeviceService } from './DeviceService';
import { EventService } from './EventService';
import { GreenhouseStore } from './GreenhouseStore';
import { SettingsService } from './SettingsService';
import { Formatter } from '../utils/Formatter';

export class IrrigationService {
  static canStartManual(waterLiters: number, pumpFault: boolean): string {
    if (pumpFault) {
      return '灌溉水泵故障';
    }
    if (waterLiters < 5) {
      return '蓄水量不足';
    }
    return '';
  }

  static startManual(durationSec: number, targetSoil: number): boolean {
    const store = GreenhouseStore.getInstance();
    const pump = store.findDevice('dev-irrigation-pump');
    if (pump === null) {
      return false;
    }
    const reason = IrrigationService.canStartManual(store.resources.waterLiters, pump.fault);
    if (reason.length > 0) {
      if (pump.fault) {
        EventService.raise('device-fault-' + pump.id, '灌溉失败', EventLevel.WARNING,
          '灌溉水泵故障，无法启动灌溉');
      } else {
        EventService.raise('water-empty', '水量不足', EventLevel.DANGER,
          '蓄水箱剩余水量不足 5L，无法启动灌溉');
      }
      return false;
    }
    store.irrigationConfig.durationSec = durationSec;
    store.irrigationConfig.targetSoil = targetSoil;
    store.irrigationMode = 'manual';
    store.irrigationSecondsRemaining = durationSec;
    const success = DeviceService.setOn(pump.id, true, 'manual');
    if (success) {
      AuditService.log('灌溉', '手动启动灌溉，时长 ' + durationSec + ' 秒');
    }
    return success;
  }

  static stopManual(): void {
    const store = GreenhouseStore.getInstance();
    const pump = store.findDevice('dev-irrigation-pump');
    if (pump === null) {
      return;
    }
    if (pump.isOn) {
      DeviceService.setOn(pump.id, false, 'manual');
    }
    store.irrigationSecondsRemaining = 0;
    AuditService.log('灌溉', '手动停止灌溉');
  }

  static update(minutes: number): void {
    const store = GreenhouseStore.getInstance();
    const pump = store.findDevice('dev-irrigation-pump');
    if (pump === null) {
      return;
    }
    const pumpRunning = pump.isOn && !pump.fault;

    if (pumpRunning) {
      if (!store.irrigationRunning) {
        store.irrigationRunning = true;
        store.irrigationStartRealMs = Date.now();
        store.irrigationWaterUsed = 0;
      }
      const plantCount = Math.max(1, store.plants.length);
      const waterUse = 0.15 * plantCount;
      if (store.resources.waterLiters < waterUse) {
        store.resources.waterLiters = 0;
        DeviceService.setOn(pump.id, false, 'system');
        EventService.raise('water-empty', '蓄水耗尽', EventLevel.DANGER,
          '蓄水箱已耗尽，灌溉自动停止');
      } else {
        store.resources.waterLiters -= waterUse;
        store.irrigationWaterUsed += waterUse;
      }
      store.env.soilMoisture = clamp(store.env.soilMoisture + 1.0, 5, 95);
      const now = Date.now();
      for (let i = 0; i < store.plants.length; i++) {
        store.plants[i].lastWateredAt = now;
      }
      if (store.irrigationSecondsRemaining > 0) {
        store.irrigationSecondsRemaining = Math.max(0, store.irrigationSecondsRemaining - 2);
        if (store.irrigationSecondsRemaining === 0) {
          DeviceService.setOn(pump.id, false, 'system');
          AuditService.log('灌溉', '定时灌溉结束，水泵自动关闭');
        }
      } else if (store.irrigationMode === 'manual' && store.env.soilMoisture >= store.irrigationConfig.targetSoil) {
        DeviceService.setOn(pump.id, false, 'system');
        AuditService.log('灌溉', '土壤湿度达到目标值，灌溉自动停止');
      }
    } else if (store.irrigationRunning) {
      store.irrigationRunning = false;
      const durationSec = Math.max(1, Math.round((Date.now() - store.irrigationStartRealMs) / 1000));
      if (store.irrigationWaterUsed > 0) {
        const record: IrrigationRecord = {
          id: generateId('irr'),
          plantId: 'all',
          plantName: '全部植物',
          startedAt: store.irrigationStartRealMs,
          durationSec: durationSec,
          waterUsed: Math.round(store.irrigationWaterUsed * 100) / 100,
          mode: store.irrigationMode,
          createdAt: Date.now()
        };
        store.irrigationHistory.unshift(record);
        if (store.irrigationHistory.length > 300) {
          store.irrigationHistory.pop();
        }
        RecordRepository.insertIrrigation(record).catch((error: Error) => {
          console.error('写入灌溉记录失败: ' + error.message);
        });
      }
      store.irrigationWaterUsed = 0;
    }

    if (store.mode === RunMode.AUTO && store.automationEnabled &&
      store.irrigationConfig.autoEnabled && !pumpRunning && !pump.fault &&
      store.resources.waterLiters > 5) {
      const cooldownOk = store.simTimeMs - store.lastAutoIrrigationMs >= 120 * 60 * 1000;
      if (store.env.soilMoisture < store.irrigationConfig.autoThreshold && cooldownOk) {
        store.lastAutoIrrigationMs = store.simTimeMs;
        store.irrigationMode = 'auto';
        store.irrigationSecondsRemaining = 20;
        DeviceService.setOn(pump.id, true, 'automation');
        AuditService.log('灌溉', '土壤湿度低于自动灌溉阈值，启动自动灌溉');
      }
    }

    const dispenser = store.findDeviceByType(DeviceType.NUTRIENT_DISPENSER);
    if (dispenser !== null && dispenser.isOn && !dispenser.fault) {
      if (store.resources.nutrientLiters > 0) {
        store.resources.nutrientLiters = Math.max(0, store.resources.nutrientLiters - 0.02);
      } else {
        DeviceService.setOn(dispenser.id, false, 'system');
        EventService.raise('nutrient-empty', '营养液耗尽', EventLevel.WARNING,
          '营养液储罐已耗尽，供给设备已停止');
      }
    }

    if (store.resources.waterLiters < 20) {
      EventService.raise('water-low', '水量偏低', EventLevel.WARNING,
        '蓄水箱剩余 ' + Formatter.number(store.resources.waterLiters, 1) + ' L，请及时补水');
    } else {
      EventService.resolve('water-low');
      EventService.resolve('water-empty');
    }
    if (store.resources.nutrientLiters < 3) {
      EventService.raise('nutrient-low', '营养液偏低', EventLevel.WARNING,
        '营养液剩余 ' + Formatter.number(store.resources.nutrientLiters, 1) + ' L，请及时补充');
    } else {
      EventService.resolve('nutrient-low');
      EventService.resolve('nutrient-empty');
    }
  }

  static refillWater(): void {
    const store = GreenhouseStore.getInstance();
    store.resources.waterLiters = store.resources.waterCapacity;
    EventService.resolve('water-low');
    EventService.resolve('water-empty');
    AuditService.log('资源管理', '蓄水箱已注满 ' + store.resources.waterCapacity + ' L');
    SettingsService.save().catch((error: Error) => {
      console.error('保存设置失败: ' + error.message);
    });
    store.bump();
  }

  static refillNutrient(): void {
    const store = GreenhouseStore.getInstance();
    store.resources.nutrientLiters = store.resources.nutrientCapacity;
    EventService.resolve('nutrient-low');
    EventService.resolve('nutrient-empty');
    AuditService.log('资源管理', '营养液已补充至 ' + store.resources.nutrientCapacity + ' L');
    SettingsService.save().catch((error: Error) => {
      console.error('保存设置失败: ' + error.message);
    });
    store.bump();
  }

  static setAutoIrrigation(enabled: boolean): void {
    const store = GreenhouseStore.getInstance();
    store.irrigationConfig.autoEnabled = enabled;
    AuditService.log('灌溉', enabled ? '开启自动灌溉' : '关闭自动灌溉');
    SettingsService.save().catch((error: Error) => {
      console.error('保存设置失败: ' + error.message);
    });
    store.bump();
  }
}
