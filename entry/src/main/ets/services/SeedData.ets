import {
  createDefaultDevices,
  createDefaultPlants,
  createDefaultRules
} from '../models/Defaults';
import { DeviceRepository } from '../repositories/DeviceRepository';
import { PlantRepository } from '../repositories/PlantRepository';
import { RuleRepository } from '../repositories/RuleRepository';
import { GreenhouseStore } from './GreenhouseStore';

export class SeedData {
  static async seed(): Promise<void> {
    const plants = createDefaultPlants();
    const devices = createDefaultDevices();
    const rules = createDefaultRules();
    await PlantRepository.saveAll(plants);
    await DeviceRepository.saveAll(devices);
    await RuleRepository.saveAll(rules);
    const store = GreenhouseStore.getInstance();
    store.plants = plants;
    store.devices = devices;
    store.rules = rules;
  }
}
