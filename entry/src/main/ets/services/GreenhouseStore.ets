import {
  AutomationRule,
  ClimateTargets,
  Device,
  DeviceType,
  EnvironmentData,
  EnvironmentRecord,
  GrowthRecord,
  IrrigationConfig,
  IrrigationRecord,
  MetricType,
  OperationLog,
  Plant,
  ResourceState,
  RunMode,
  SensorFaultState,
  SystemEvent
} from '../models/Models';
import {
  createDefaultClimateTargets,
  createDefaultIrrigationConfig,
  createDefaultResources,
  createInitialEnvironment
} from '../models/Defaults';

export class GreenhouseStore {
  private static instance: GreenhouseStore | null = null;

  static getInstance(): GreenhouseStore {
    if (GreenhouseStore.instance === null) {
      GreenhouseStore.instance = new GreenhouseStore();
    }
    return GreenhouseStore.instance;
  }

  ready: boolean = false;
  greenhouseName: string = '智能温室 A 区';
  mode: RunMode = RunMode.AUTO;
  automationEnabled: boolean = true;
  speed: number = 1;
  notificationsEnabled: boolean = true;

  plants: Plant[] = [];
  devices: Device[] = [];
  rules: AutomationRule[] = [];
  env: EnvironmentData = createInitialEnvironment();
  sensorFault: SensorFaultState = {
    temperature: false,
    humidity: false,
    light: false,
    co2: false,
    soil: false
  };
  resources: ResourceState = createDefaultResources();
  climateTargets: ClimateTargets = createDefaultClimateTargets();
  irrigationConfig: IrrigationConfig = createDefaultIrrigationConfig();

  irrigationRunning: boolean = false;
  irrigationSecondsRemaining: number = 0;
  irrigationMode: string = 'manual';
  irrigationStartRealMs: number = 0;
  irrigationWaterUsed: number = 0;
  lastAutoIrrigationMs: number = 0;

  envHistory: EnvironmentRecord[] = [];
  growthHistory: GrowthRecord[] = [];
  irrigationHistory: IrrigationRecord[] = [];
  events: SystemEvent[] = [];
  operations: OperationLog[] = [];

  simTimeMs: number = Date.now();
  tickCount: number = 0;
  lastEnvSampleTick: number = 0;
  lastGrowthSampleTick: number = 0;

  activeAnomalies: Map<string, string> = new Map<string, string>();
  manualOverrideAt: Map<string, number> = new Map<string, number>();

  private constructor() {
  }

  bump(): void {
    const current = AppStorage.get<number>('ghVersion');
    AppStorage.setOrCreate<number>('ghVersion', (current === undefined ? 0 : current) + 1);
    AppStorage.setOrCreate<GreenhouseStore>('ghSnapshot', this.view());
  }

  view(): GreenhouseStore {
    const copy = new GreenhouseStore();
    copy.ready = this.ready;
    copy.greenhouseName = this.greenhouseName;
    copy.mode = this.mode;
    copy.automationEnabled = this.automationEnabled;
    copy.speed = this.speed;
    copy.notificationsEnabled = this.notificationsEnabled;
    copy.plants = this.plants;
    copy.devices = this.devices;
    copy.rules = this.rules;
    copy.env = this.env;
    copy.sensorFault = this.sensorFault;
    copy.resources = this.resources;
    copy.climateTargets = this.climateTargets;
    copy.irrigationConfig = this.irrigationConfig;
    copy.irrigationRunning = this.irrigationRunning;
    copy.irrigationSecondsRemaining = this.irrigationSecondsRemaining;
    copy.irrigationMode = this.irrigationMode;
    copy.irrigationStartRealMs = this.irrigationStartRealMs;
    copy.irrigationWaterUsed = this.irrigationWaterUsed;
    copy.lastAutoIrrigationMs = this.lastAutoIrrigationMs;
    copy.envHistory = this.envHistory;
    copy.growthHistory = this.growthHistory;
    copy.irrigationHistory = this.irrigationHistory;
    copy.events = this.events;
    copy.operations = this.operations;
    copy.simTimeMs = this.simTimeMs;
    copy.tickCount = this.tickCount;
    copy.lastEnvSampleTick = this.lastEnvSampleTick;
    copy.lastGrowthSampleTick = this.lastGrowthSampleTick;
    copy.activeAnomalies = this.activeAnomalies;
    copy.manualOverrideAt = this.manualOverrideAt;
    return copy;
  }

  findPlant(id: string): Plant | null {
    for (let i = 0; i < this.plants.length; i++) {
      if (this.plants[i].id === id) {
        return this.plants[i];
      }
    }
    return null;
  }

  findDevice(id: string): Device | null {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === id) {
        return this.devices[i];
      }
    }
    return null;
  }

  findDeviceByType(type: DeviceType): Device | null {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].type === type) {
        return this.devices[i];
      }
    }
    return null;
  }

  findRule(id: string): AutomationRule | null {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === id) {
        return this.rules[i];
      }
    }
    return null;
  }

  deviceOn(type: DeviceType): boolean {
    const device = this.findDeviceByType(type);
    return device !== null && device.isOn && !device.fault;
  }

  totalPlantQuantity(): number {
    let total = 0;
    for (let i = 0; i < this.plants.length; i++) {
      total += this.plants[i].quantity;
    }
    return total;
  }

  growingPlantQuantity(): number {
    let total = 0;
    for (let i = 0; i < this.plants.length; i++) {
      if (this.plants[i].progress < 100) {
        total += this.plants[i].quantity;
      }
    }
    return total;
  }

  growingSpeciesCount(): number {
    let total = 0;
    for (let i = 0; i < this.plants.length; i++) {
      if (this.plants[i].progress < 100) {
        total++;
      }
    }
    return total;
  }

  isSensorFault(metric: MetricType): boolean {
    if (metric === MetricType.TEMPERATURE) {
      return this.sensorFault.temperature;
    }
    if (metric === MetricType.HUMIDITY) {
      return this.sensorFault.humidity;
    }
    if (metric === MetricType.LIGHT) {
      return this.sensorFault.light;
    }
    if (metric === MetricType.CO2) {
      return this.sensorFault.co2;
    }
    return this.sensorFault.soil;
  }

  manualOverrideActive(deviceId: string): boolean {
    const at = this.manualOverrideAt.get(deviceId);
    if (at === undefined) {
      return false;
    }
    return this.simTimeMs - at < 120 * 60 * 1000;
  }

  runningDeviceCount(): number {
    let count = 0;
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].isOn && !this.devices[i].fault) {
        count++;
      }
    }
    return count;
  }

  faultDeviceCount(): number {
    let count = 0;
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].fault) {
        count++;
      }
    }
    return count;
  }

  totalEnergyKwh(): number {
    let total = 0;
    for (let i = 0; i < this.devices.length; i++) {
      total += this.devices[i].energyKwh;
    }
    return total;
  }

  runningPower(): number {
    let total = 0;
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].isOn && !this.devices[i].fault) {
        total += this.devices[i].power;
      }
    }
    return total;
  }
}
