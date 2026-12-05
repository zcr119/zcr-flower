import {
  actionLabel,
  AutomationRule,
  compareSymbol,
  compareValue,
  DeviceType,
  EventLevel,
  metricLabel,
  metricUnit,
  metricValue,
  RuleAction,
  RunMode
} from '../models/Models';
import { RuleRepository } from '../repositories/RuleRepository';
import { AuditService } from './AuditService';
import { DeviceService } from './DeviceService';
import { EventService } from './EventService';
import { GreenhouseStore } from './GreenhouseStore';
import { SettingsService } from './SettingsService';

export class AutomationService {
  static canRun(mode: RunMode, automationEnabled: boolean): boolean {
    return mode === RunMode.AUTO && automationEnabled;
  }

  static cooldownElapsed(lastTriggeredAt: number, nowMs: number, cooldownMinutes: number): boolean {
    if (lastTriggeredAt > nowMs) {
      return true;
    }
    return nowMs - lastTriggeredAt >= cooldownMinutes * 60 * 1000;
  }

  static deviceOperable(fault: boolean): boolean {
    return !fault;
  }

  static evaluate(): void {
    const store = GreenhouseStore.getInstance();
    if (!AutomationService.canRun(store.mode, store.automationEnabled)) {
      return;
    }
    const candidates: AutomationRule[] = store.rules.filter((rule: AutomationRule) => rule.enabled);
    candidates.sort((a: AutomationRule, b: AutomationRule) => a.priority - b.priority);
    const handledDevices: Map<string, boolean> = new Map<string, boolean>();

    for (let i = 0; i < candidates.length; i++) {
      const rule = candidates[i];
      if (handledDevices.has(rule.deviceId)) {
        continue;
      }
      if (store.isSensorFault(rule.metric)) {
        continue;
      }
      const device = store.findDevice(rule.deviceId);
      if (device === null) {
        continue;
      }
      if (device.type === DeviceType.IRRIGATION_PUMP &&
        (store.irrigationRunning || store.irrigationSecondsRemaining > 0)) {
        continue;
      }
      const value = metricValue(store.env, rule.metric);
      if (!compareValue(value, rule.operator, rule.threshold)) {
        continue;
      }
      if (!AutomationService.cooldownElapsed(rule.lastTriggeredAt, store.simTimeMs, rule.cooldownMinutes)) {
        continue;
      }
      if (store.manualOverrideActive(device.id)) {
        continue;
      }
      if (!AutomationService.deviceOperable(device.fault)) {
        EventService.raise('rule-device-' + device.id, '自动化受阻', EventLevel.WARNING,
          rule.name + ' 无法执行：' + device.name + '处于故障状态');
        continue;
      }
      const wantOn = rule.action === RuleAction.TURN_ON;
      if (device.isOn === wantOn) {
        continue;
      }
      if (!DeviceService.setOn(device.id, wantOn, 'automation')) {
        continue;
      }
      rule.lastTriggeredAt = store.simTimeMs;
      rule.triggerCount++;
      handledDevices.set(device.id, true);
      const detail = metricLabel(rule.metric) + ' ' + value.toFixed(1) + metricUnit(rule.metric) +
        ' ' + compareSymbol(rule.operator) + ' ' + rule.threshold +
        '，' + actionLabel(rule.action) + device.name;
      EventService.note('规则触发：' + rule.name, EventLevel.INFO, detail);
      AuditService.log('自动化', '规则「' + rule.name + '」执行：' + detail);
      RuleRepository.save(rule).catch((error: Error) => {
        console.error('保存规则失败: ' + error.message);
      });
    }
  }

  static saveRule(rule: AutomationRule): void {
    const store = GreenhouseStore.getInstance();
    const index = store.rules.findIndex((item: AutomationRule) => item.id === rule.id);
    if (index >= 0) {
      store.rules[index] = rule;
    } else {
      store.rules.push(rule);
    }
    RuleRepository.save(rule).catch((error: Error) => {
      console.error('保存规则失败: ' + error.message);
    });
    AuditService.log('自动化', (index >= 0 ? '更新规则：' : '新增规则：') + rule.name);
    store.bump();
  }

  static removeRule(id: string): boolean {
    const store = GreenhouseStore.getInstance();
    const index = store.rules.findIndex((item: AutomationRule) => item.id === id);
    if (index < 0) {
      return false;
    }
    const rule = store.rules[index];
    store.rules.splice(index, 1);
    RuleRepository.remove(id).catch((error: Error) => {
      console.error('删除规则失败: ' + error.message);
    });
    AuditService.log('自动化', '删除规则：' + rule.name);
    store.bump();
    return true;
  }

  static setRuleEnabled(id: string, enabled: boolean): void {
    const store = GreenhouseStore.getInstance();
    const rule = store.findRule(id);
    if (rule === null) {
      return;
    }
    rule.enabled = enabled;
    RuleRepository.save(rule).catch((error: Error) => {
      console.error('保存规则失败: ' + error.message);
    });
    AuditService.log('自动化', (enabled ? '启用' : '停用') + '规则：' + rule.name);
    store.bump();
  }

  static setAutomationEnabled(enabled: boolean): void {
    const store = GreenhouseStore.getInstance();
    store.automationEnabled = enabled;
    AuditService.log('自动化', enabled ? '开启自动化总开关' : '关闭自动化总开关');
    SettingsService.save().catch((error: Error) => {
      console.error('保存设置失败: ' + error.message);
    });
    store.bump();
  }
}
