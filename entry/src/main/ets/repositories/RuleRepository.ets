import { relationalStore } from '@kit.ArkData';
import { AutomationRule, CompareOperator, MetricType, RuleAction } from '../models/Models';
import { DatabaseHelper } from '../database/DatabaseHelper';
import { RowUtil } from '../database/RowUtil';

const TABLE = 'automation_rules';

export class RuleRepository {
  private static toBucket(rule: AutomationRule): relationalStore.ValuesBucket {
    return {
      'id': rule.id,
      'name': rule.name,
      'enabled': rule.enabled ? 1 : 0,
      'metric': rule.metric,
      'operator': rule.operator,
      'threshold': rule.threshold,
      'device_id': rule.deviceId,
      'action': rule.action,
      'priority': rule.priority,
      'cooldown_minutes': rule.cooldownMinutes,
      'last_triggered_at': rule.lastTriggeredAt,
      'trigger_count': rule.triggerCount
    };
  }

  static async save(rule: AutomationRule): Promise<void> {
    const store = DatabaseHelper.getStore();
    await store.insert(TABLE, RuleRepository.toBucket(rule),
      relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  static async saveAll(rules: AutomationRule[]): Promise<void> {
    for (let i = 0; i < rules.length; i++) {
      await RuleRepository.save(rules[i]);
    }
  }

  static async remove(id: string): Promise<void> {
    const predicates = new relationalStore.RdbPredicates(TABLE);
    predicates.equalTo('id', id);
    await DatabaseHelper.getStore().delete(predicates);
  }

  private static parseMetric(value: string): MetricType {
    if (value === MetricType.TEMPERATURE) {
      return MetricType.TEMPERATURE;
    }
    if (value === MetricType.HUMIDITY) {
      return MetricType.HUMIDITY;
    }
    if (value === MetricType.LIGHT) {
      return MetricType.LIGHT;
    }
    if (value === MetricType.CO2) {
      return MetricType.CO2;
    }
    if (value === MetricType.SOIL_MOISTURE) {
      return MetricType.SOIL_MOISTURE;
    }
    return MetricType.SOIL_TEMP;
  }

  private static parseOperator(value: string): CompareOperator {
    if (value === CompareOperator.GREATER) {
      return CompareOperator.GREATER;
    }
    if (value === CompareOperator.GREATER_EQUAL) {
      return CompareOperator.GREATER_EQUAL;
    }
    if (value === CompareOperator.LESS) {
      return CompareOperator.LESS;
    }
    return CompareOperator.LESS_EQUAL;
  }

  static async loadAll(): Promise<AutomationRule[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql('SELECT * FROM automation_rules ORDER BY priority ASC');
    const rules: AutomationRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        rules.push({
          id: RowUtil.str(resultSet, 'id'),
          name: RowUtil.str(resultSet, 'name'),
          enabled: RowUtil.bool(resultSet, 'enabled'),
          metric: RuleRepository.parseMetric(RowUtil.str(resultSet, 'metric')),
          operator: RuleRepository.parseOperator(RowUtil.str(resultSet, 'operator')),
          threshold: RowUtil.num(resultSet, 'threshold'),
          deviceId: RowUtil.str(resultSet, 'device_id'),
          action: RowUtil.str(resultSet, 'action') === RuleAction.TURN_ON ? RuleAction.TURN_ON : RuleAction.TURN_OFF,
          priority: RowUtil.num(resultSet, 'priority'),
          cooldownMinutes: RowUtil.num(resultSet, 'cooldown_minutes'),
          lastTriggeredAt: RowUtil.num(resultSet, 'last_triggered_at'),
          triggerCount: RowUtil.num(resultSet, 'trigger_count')
        });
      }
    } finally {
      resultSet.close();
    }
    return rules;
  }
}
