import { EnvironmentRecord, generateId, RunMode } from '../models/Models';
import { RecordRepository } from '../repositories/RecordRepository';
import { AutomationService } from './AutomationService';
import { DeviceService } from './DeviceService';
import { EnvironmentService } from './EnvironmentService';
import { GreenhouseStore } from './GreenhouseStore';
import { IrrigationService } from './IrrigationService';
import { PersistenceService } from './PersistenceService';
import { PlantService } from './PlantService';

export class SimulationEngine {
  private static instance: SimulationEngine | null = null;
  private timerId: number = -1;
  private running: boolean = false;
  private readonly tickMs: number = 2000;

  static getInstance(): SimulationEngine {
    if (SimulationEngine.instance === null) {
      SimulationEngine.instance = new SimulationEngine();
    }
    return SimulationEngine.instance;
  }

  start(): void {
    if (this.running) {
      return;
    }
    const store = GreenhouseStore.getInstance();
    if (!store.ready) {
      return;
    }
    this.running = true;
    this.timerId = setInterval(() => {
      this.tick();
    }, this.tickMs);
  }

  pause(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    this.running = false;
  }

  resume(): void {
    this.start();
  }

  isRunning(): boolean {
    return this.running;
  }

  private tick(): void {
    const store = GreenhouseStore.getInstance();
    if (!store.ready) {
      return;
    }
    try {
      const minutes = store.speed * 60;
      store.simTimeMs += minutes * 60 * 1000;
      store.tickCount++;

      EnvironmentService.update();
      DeviceService.update(minutes);
      if (AutomationService.canRun(store.mode, store.automationEnabled)) {
        AutomationService.evaluate();
      }
      IrrigationService.update(minutes);
      PlantService.updateGrowth(minutes);
      EnvironmentService.checkAnomalies();
      this.sampleHistory();

      if (store.tickCount % 15 === 0) {
        PersistenceService.persistNow();
      }
      store.bump();
    } catch (error) {
      console.error('仿真周期异常: ' + JSON.stringify(error));
    }
  }

  private sampleHistory(): void {
    const store = GreenhouseStore.getInstance();
    if (store.tickCount - store.lastEnvSampleTick >= 5) {
      store.lastEnvSampleTick = store.tickCount;
      const env = store.env;
      const record: EnvironmentRecord = {
        id: generateId('env'),
        temperature: env.temperature,
        humidity: env.humidity,
        light: env.light,
        co2: env.co2,
        soilMoisture: env.soilMoisture,
        soilTemp: env.soilTemp,
        createdAt: Date.now()
      };
      store.envHistory.push(record);
      if (store.envHistory.length > 600) {
        store.envHistory.shift();
      }
      RecordRepository.insertEnvironment(record).catch((error: Error) => {
        console.error('写入环境记录失败: ' + error.message);
      });
    }
    if (store.tickCount - store.lastGrowthSampleTick >= 30) {
      store.lastGrowthSampleTick = store.tickCount;
      for (let i = 0; i < store.plants.length; i++) {
        PlantService.recordSnapshot(store.plants[i], true);
      }
    }
  }
}
