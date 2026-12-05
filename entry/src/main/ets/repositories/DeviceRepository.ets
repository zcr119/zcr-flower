import { relationalStore } from '@kit.ArkData';
import { Device, DeviceRunState, DeviceType } from '../models/Models';
import { DatabaseHelper } from '../database/DatabaseHelper';
import { RowUtil } from '../database/RowUtil';

const TABLE = 'devices';

export class DeviceRepository {
  private static toBucket(device: Device): relationalStore.ValuesBucket {
    return {
      'id': device.id,
      'name': device.name,
      'type': device.type,
      'icon': device.icon,
      'is_on': device.isOn ? 1 : 0,
      'state': device.state,
      'power': device.power,
      'health': device.health,
      'fault': device.fault ? 1 : 0,
      'run_minutes': device.runMinutes,
      'energy_kwh': device.energyKwh,
      'fault_reason': device.faultReason
    };
  }

  static async save(device: Device): Promise<void> {
    const store = DatabaseHelper.getStore();
    await store.insert(TABLE, DeviceRepository.toBucket(device),
      relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  static async saveAll(devices: Device[]): Promise<void> {
    for (let i = 0; i < devices.length; i++) {
      await DeviceRepository.save(devices[i]);
    }
  }

  private static parseType(value: string): DeviceType {
    if (value === DeviceType.FAN) {
      return DeviceType.FAN;
    }
    if (value === DeviceType.HUMIDIFIER) {
      return DeviceType.HUMIDIFIER;
    }
    if (value === DeviceType.HVAC) {
      return DeviceType.HVAC;
    }
    if (value === DeviceType.GROW_LIGHT) {
      return DeviceType.GROW_LIGHT;
    }
    if (value === DeviceType.IRRIGATION_PUMP) {
      return DeviceType.IRRIGATION_PUMP;
    }
    if (value === DeviceType.CIRCULATION_PUMP) {
      return DeviceType.CIRCULATION_PUMP;
    }
    if (value === DeviceType.CO2_GENERATOR) {
      return DeviceType.CO2_GENERATOR;
    }
    return DeviceType.NUTRIENT_DISPENSER;
  }

  private static parseState(value: string): DeviceRunState {
    if (value === DeviceRunState.RUNNING) {
      return DeviceRunState.RUNNING;
    }
    if (value === DeviceRunState.FAULT) {
      return DeviceRunState.FAULT;
    }
    return DeviceRunState.STANDBY;
  }

  static async loadAll(): Promise<Device[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql('SELECT * FROM devices ORDER BY id ASC');
    const devices: Device[] = [];
    try {
      while (resultSet.goToNextRow()) {
        devices.push({
          id: RowUtil.str(resultSet, 'id'),
          name: RowUtil.str(resultSet, 'name'),
          type: DeviceRepository.parseType(RowUtil.str(resultSet, 'type')),
          icon: RowUtil.str(resultSet, 'icon'),
          isOn: RowUtil.bool(resultSet, 'is_on'),
          state: DeviceRepository.parseState(RowUtil.str(resultSet, 'state')),
          power: RowUtil.num(resultSet, 'power'),
          health: RowUtil.num(resultSet, 'health'),
          fault: RowUtil.bool(resultSet, 'fault'),
          runMinutes: RowUtil.num(resultSet, 'run_minutes'),
          energyKwh: RowUtil.num(resultSet, 'energy_kwh'),
          faultReason: RowUtil.str(resultSet, 'fault_reason')
        });
      }
    } finally {
      resultSet.close();
    }
    return devices;
  }
}
