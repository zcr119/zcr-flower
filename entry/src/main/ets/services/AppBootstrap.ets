import { common } from '@kit.AbilityKit';
import { DatabaseHelper } from '../database/DatabaseHelper';
import {
  createDefaultClimateTargets,
  createDefaultIrrigationConfig,
  createDefaultResources,
  createInitialEnvironment
} from '../models/Defaults';
import { RunMode } from '../models/Models';
import { DeviceRepository } from '../repositories/DeviceRepository';
import { PlantRepository } from '../repositories/PlantRepository';
import { RecordRepository } from '../repositories/RecordRepository';
import { RuleRepository } from '../repositories/RuleRepository';
import { EventService } from './EventService';
import { GreenhouseStore } from './GreenhouseStore';
import { SchemaMigrationService } from './SchemaMigrationService';
import { SeedData } from './SeedData';
import { SettingsService } from './SettingsService';
import { SimulationEngine } from './SimulationEngine';

export class AppBootstrap {
  private static initializing: boolean = false;

  static async init(context: common.Context): Promise<void> {
    if (AppBootstrap.initializing) {
      return;
    }
    AppBootstrap.initializing = true;
    try {
      await DatabaseHelper.init(context);
      await SchemaMigrationService.migrate(DatabaseHelper.getStore());
      const firstRun = await SettingsService.load(context);
      if (firstRun === false) {
        await SeedData.seed();
        await SettingsService.markInitialized();
        await SettingsService.save();
      }
      await AppBootstrap.reloadFromDatabase();
      const store = GreenhouseStore.getInstance();
      store.ready = true;
      AppStorage.setOrCreate<boolean>('ghReady', true);
      store.bump();
      SimulationEngine.getInstance().start();
    } catch (error) {
      AppStorage.setOrCreate<string>('ghError', '数据初始化失败：' + JSON.stringify(error));
      GreenhouseStore.getInstance().bump();
    } finally {
      AppBootstrap.initializing = false;
    }
  }

  static async reloadFromDatabase(): Promise<void> {
    const store = GreenhouseStore.getInstance();
    store.plants = await PlantRepository.loadAll();
    store.devices = await DeviceRepository.loadAll();
    store.rules = await RuleRepository.loadAll();
    store.envHistory = await RecordRepository.loadEnvironment(400);
    store.growthHistory = await RecordRepository.loadGrowth(400);
    store.irrigationHistory = await RecordRepository.loadIrrigation(200);
    store.events = await RecordRepository.loadEvents(200);
    store.operations = await RecordRepository.loadLogs(200);
    EventService.restoreActive(store.events);
    const sensorKeys: string[] = [
      'sensor-fault-temperature',
      'sensor-fault-humidity',
      'sensor-fault-light',
      'sensor-fault-co2',
      'sensor-fault-soil'
    ];
    for (let i = 0; i < sensorKeys.length; i++) {
      EventService.resolve(sensorKeys[i]);
    }
    store.sensorFault.temperature = false;
    store.sensorFault.humidity = false;
    store.sensorFault.light = false;
    store.sensorFault.co2 = false;
    store.sensorFault.soil = false;
    store.simTimeMs = Date.now();
  }

  static async resetData(): Promise<void> {
    const store = GreenhouseStore.getInstance();
    const engine = SimulationEngine.getInstance();
    const wasRunning = engine.isRunning();
    engine.pause();
    await DatabaseHelper.clearAll();
    await SettingsService.reset();
    store.plants = [];
    store.devices = [];
    store.rules = [];
    store.events = [];
    store.operations = [];
    store.envHistory = [];
    store.growthHistory = [];
    store.irrigationHistory = [];
    store.activeAnomalies.clear();
    store.manualOverrideAt.clear();
    store.env = createInitialEnvironment();
    store.resources = createDefaultResources();
    store.climateTargets = createDefaultClimateTargets();
    store.irrigationConfig = createDefaultIrrigationConfig();
    store.sensorFault.temperature = false;
    store.sensorFault.humidity = false;
    store.sensorFault.light = false;
    store.sensorFault.co2 = false;
    store.sensorFault.soil = false;
    store.greenhouseName = '智能温室 A 区';
    store.mode = RunMode.AUTO;
    store.automationEnabled = true;
    store.speed = 1;
    store.notificationsEnabled = true;
    store.irrigationRunning = false;
    store.irrigationSecondsRemaining = 0;
    store.irrigationMode = 'manual';
    store.irrigationWaterUsed = 0;
    store.lastAutoIrrigationMs = 0;
    store.simTimeMs = Date.now();
    store.tickCount = 0;
    await SeedData.seed();
    await SettingsService.markInitialized();
    await SettingsService.save();
    await AppBootstrap.reloadFromDatabase();
    store.ready = true;
    AppStorage.setOrCreate<boolean>('ghReady', true);
    store.bump();
    if (wasRunning) {
      engine.start();
    }
  }
}
