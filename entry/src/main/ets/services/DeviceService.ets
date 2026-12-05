import { clamp, Device, DeviceRunState, EventLevel } from '../models/Models';
import { DeviceRepository } from '../repositories/DeviceRepository';
import { AuditService } from './AuditService';
import { EventService } from './EventService';
import { GreenhouseStore } from './GreenhouseStore';

export class DeviceService {
  static setOn(deviceId: string, on: boolean, source: string): boolean {
    const store = GreenhouseStore.getInstance();
    const device = store.findDevice(deviceId);
    if (device === null) {
      return false;
    }
    if (device.fault) {
      if (source === 'manual') {
        EventService.raise('device-fault-' + device.id, '设备故障', EventLevel.WARNING,
          device.name + '处于故障状态，操作已被阻止');
      }
      return false;
    }
    if (device.isOn === on) {
      return true;
    }
    device.isOn = on;
    device.state = on ? DeviceRunState.RUNNING : DeviceRunState.STANDBY;
    if (source === 'manual') {
      store.manualOverrideAt.set(device.id, store.simTimeMs);
      AuditService.log('设备控制', (on ? '开启 ' : '关闭 ') + device.name);
    }
    DeviceRepository.save(device).catch((error: Error) => {
      console.error('保存设备失败: ' + error.message);
    });
    store.bump();
    return true;
  }

  static toggleManual(deviceId: string): boolean {
    const store = GreenhouseStore.getInstance();
    const device = store.findDevice(deviceId);
    if (device === null) {
      return false;
    }
    return DeviceService.setOn(deviceId, !device.isOn, 'manual');
  }

  static update(minutes: number): void {
    const store = GreenhouseStore.getInstance();
    for (let i = 0; i < store.devices.length; i++) {
      const device = store.devices[i];
      if (device.fault) {
        device.isOn = false;
        device.state = DeviceRunState.FAULT;
        continue;
      }
      if (device.isOn) {
        device.state = DeviceRunState.RUNNING;
        device.runMinutes += minutes;
        device.energyKwh += device.power * minutes / 60 / 1000;
        device.health = clamp(device.health - 0.00008 * minutes, 15, 100);
        if (device.health <= 15) {
          DeviceService.simulateFault(device.id, '长期高负荷运行，设备健康度过低');
        }
      } else {
        device.state = DeviceRunState.STANDBY;
      }
    }
  }

  static simulateFault(deviceId: string, reason: string): boolean {
    const store = GreenhouseStore.getInstance();
    const device = store.findDevice(deviceId);
    if (device === null || device.fault) {
      return false;
    }
    device.fault = true;
    device.isOn = false;
    device.state = DeviceRunState.FAULT;
    device.health = Math.min(device.health, 35);
    device.faultReason = reason;
    EventService.raise('device-fault-' + device.id, '设备故障', EventLevel.DANGER,
      device.name + '故障：' + reason);
    AuditService.log('设备维护', '模拟 ' + device.name + ' 故障');
    DeviceRepository.save(device).catch((error: Error) => {
      console.error('保存设备失败: ' + error.message);
    });
    store.bump();
    return true;
  }

  static repair(deviceId: string): boolean {
    const store = GreenhouseStore.getInstance();
    const device = store.findDevice(deviceId);
    if (device === null || !device.fault) {
      return false;
    }
    device.fault = false;
    device.state = DeviceRunState.STANDBY;
    device.health = 100;
    device.faultReason = '';
    EventService.resolve('device-fault-' + device.id);
    EventService.resolve('rule-device-' + device.id);
    AuditService.log('设备维护', '完成 ' + device.name + ' 检修');
    DeviceRepository.save(device).catch((error: Error) => {
      console.error('保存设备失败: ' + error.message);
    });
    store.bump();
    return true;
  }

  static setPower(deviceId: string, watts: number): boolean {
    const store = GreenhouseStore.getInstance();
    const device = store.findDevice(deviceId);
    if (device === null) {
      return false;
    }
    const next = Math.round(clamp(watts, 50, 3000));
    if (next === device.power) {
      return false;
    }
    device.power = next;
    AuditService.log('设备控制', device.name + ' 功率调整为 ' + next + ' W');
    DeviceRepository.save(device).catch((error: Error) => {
      console.error('保存设备失败: ' + error.message);
    });
    store.bump();
    return true;
  }

  static runningPower(): number {
    const store = GreenhouseStore.getInstance();
    let total = 0;
    for (let i = 0; i < store.devices.length; i++) {
      const device: Device = store.devices[i];
      if (device.isOn && !device.fault) {
        total += device.power;
      }
    }
    return total;
  }
}
