import { DeviceRepository } from '../repositories/DeviceRepository';
import { PlantRepository } from '../repositories/PlantRepository';
import { RuleRepository } from '../repositories/RuleRepository';
import { GreenhouseStore } from './GreenhouseStore';
import { SettingsService } from './SettingsService';

export class PersistenceService {
  static persistNow(): void {
    const store = GreenhouseStore.getInstance();
    if (!store.ready) {
      return;
    }
    PlantRepository.saveAll(store.plants).catch((error: Error) => {
      console.error('保存植物失败: ' + error.message);
    });
    DeviceRepository.saveAll(store.devices).catch((error: Error) => {
      console.error('保存设备失败: ' + error.message);
    });
    RuleRepository.saveAll(store.rules).catch((error: Error) => {
      console.error('保存规则失败: ' + error.message);
    });
    SettingsService.save().catch((error: Error) => {
      console.error('保存设置失败: ' + error.message);
    });
  }
}
