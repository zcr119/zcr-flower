import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { RunMode, parseRunMode } from '../models/Models';
import { GreenhouseStore } from './GreenhouseStore';

const PREF_NAME = 'greenhouse_settings';

export class SettingsService {
  private static prefs: preferences.Preferences | null = null;

  static async load(context: common.Context): Promise<boolean> {
    const options: preferences.Options = { name: PREF_NAME };
    SettingsService.prefs = await preferences.getPreferences(context, options);
    const p = SettingsService.prefs;
    const store = GreenhouseStore.getInstance();
    const initialized = p.getSync('initialized', false) as boolean;
    store.greenhouseName = p.getSync('greenhouseName', '智能温室 A 区') as string;
    store.mode = parseRunMode(p.getSync('mode', RunMode.AUTO) as string);
    store.automationEnabled = p.getSync('automationEnabled', true) as boolean;
    store.speed = p.getSync('speed', 1) as number;
    store.notificationsEnabled = p.getSync('notificationsEnabled', true) as boolean;
    store.resources.waterLiters = p.getSync('waterLiters', store.resources.waterLiters) as number;
    store.resources.nutrientLiters = p.getSync('nutrientLiters', store.resources.nutrientLiters) as number;
    store.irrigationConfig.durationSec = p.getSync('irrigationDuration', store.irrigationConfig.durationSec) as number;
    store.irrigationConfig.targetSoil = p.getSync('irrigationTarget', store.irrigationConfig.targetSoil) as number;
    store.irrigationConfig.autoEnabled = p.getSync('autoIrrigation', store.irrigationConfig.autoEnabled) as boolean;
    store.irrigationConfig.autoThreshold = p.getSync('autoIrrigationThreshold', store.irrigationConfig.autoThreshold) as number;
    store.climateTargets.temperature = p.getSync('targetTemperature', store.climateTargets.temperature) as number;
    store.climateTargets.humidity = p.getSync('targetHumidity', store.climateTargets.humidity) as number;
    store.climateTargets.co2 = p.getSync('targetCo2', store.climateTargets.co2) as number;
    store.climateTargets.soilMoisture = p.getSync('targetSoil', store.climateTargets.soilMoisture) as number;
    return initialized;
  }

  static async markInitialized(): Promise<void> {
    const p = SettingsService.prefs;
    if (p === null) {
      return;
    }
    await p.put('initialized', true);
    await p.flush();
  }

  static async save(): Promise<void> {
    const p = SettingsService.prefs;
    if (p === null) {
      return;
    }
    const store = GreenhouseStore.getInstance();
    await p.put('greenhouseName', store.greenhouseName);
    await p.put('mode', store.mode);
    await p.put('automationEnabled', store.automationEnabled);
    await p.put('speed', store.speed);
    await p.put('notificationsEnabled', store.notificationsEnabled);
    await p.put('waterLiters', store.resources.waterLiters);
    await p.put('nutrientLiters', store.resources.nutrientLiters);
    await p.put('irrigationDuration', store.irrigationConfig.durationSec);
    await p.put('irrigationTarget', store.irrigationConfig.targetSoil);
    await p.put('autoIrrigation', store.irrigationConfig.autoEnabled);
    await p.put('autoIrrigationThreshold', store.irrigationConfig.autoThreshold);
    await p.put('targetTemperature', store.climateTargets.temperature);
    await p.put('targetHumidity', store.climateTargets.humidity);
    await p.put('targetCo2', store.climateTargets.co2);
    await p.put('targetSoil', store.climateTargets.soilMoisture);
    await p.flush();
  }

  static async reset(): Promise<void> {
    const p = SettingsService.prefs;
    if (p === null) {
      return;
    }
    await p.clear();
    await p.flush();
  }
}
