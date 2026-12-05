import { relationalStore } from '@kit.ArkData';
import {
  EnvironmentRecord,
  EventLevel,
  GrowthRecord,
  IrrigationRecord,
  OperationLog,
  SystemEvent
} from '../models/Models';
import { DatabaseHelper } from '../database/DatabaseHelper';
import { RowUtil } from '../database/RowUtil';

export class RecordRepository {
  static async insertEnvironment(record: EnvironmentRecord): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': record.id,
      'temperature': record.temperature,
      'humidity': record.humidity,
      'light': record.light,
      'co2': record.co2,
      'soil_moisture': record.soilMoisture,
      'soil_temp': record.soilTemp,
      'created_at': record.createdAt
    };
    await DatabaseHelper.getStore().insert('environment_history', bucket);
  }

  static async loadEnvironment(limit: number): Promise<EnvironmentRecord[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql(
      'SELECT * FROM environment_history ORDER BY created_at DESC LIMIT ' + Math.max(1, limit));
    const records: EnvironmentRecord[] = [];
    try {
      while (resultSet.goToNextRow()) {
        records.push({
          id: RowUtil.str(resultSet, 'id'),
          temperature: RowUtil.num(resultSet, 'temperature'),
          humidity: RowUtil.num(resultSet, 'humidity'),
          light: RowUtil.num(resultSet, 'light'),
          co2: RowUtil.num(resultSet, 'co2'),
          soilMoisture: RowUtil.num(resultSet, 'soil_moisture'),
          soilTemp: RowUtil.num(resultSet, 'soil_temp'),
          createdAt: RowUtil.num(resultSet, 'created_at')
        });
      }
    } finally {
      resultSet.close();
    }
    records.reverse();
    return records;
  }

  static async loadEnvironmentSince(sinceMs: number, limit: number): Promise<EnvironmentRecord[]> {
    const store = DatabaseHelper.getStore();
    const sql = sinceMs > 0
      ? 'SELECT * FROM environment_history WHERE created_at >= ' + Math.floor(sinceMs) +
        ' ORDER BY created_at DESC LIMIT ' + Math.max(1, limit)
      : 'SELECT * FROM environment_history ORDER BY created_at DESC LIMIT ' + Math.max(1, limit);
    const resultSet = await store.querySql(sql);
    const records: EnvironmentRecord[] = [];
    try {
      while (resultSet.goToNextRow()) {
        records.push({
          id: RowUtil.str(resultSet, 'id'),
          temperature: RowUtil.num(resultSet, 'temperature'),
          humidity: RowUtil.num(resultSet, 'humidity'),
          light: RowUtil.num(resultSet, 'light'),
          co2: RowUtil.num(resultSet, 'co2'),
          soilMoisture: RowUtil.num(resultSet, 'soil_moisture'),
          soilTemp: RowUtil.num(resultSet, 'soil_temp'),
          createdAt: RowUtil.num(resultSet, 'created_at')
        });
      }
    } finally {
      resultSet.close();
    }
    records.reverse();
    return records;
  }

  static async insertGrowth(record: GrowthRecord): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': record.id,
      'plant_id': record.plantId,
      'plant_name': record.plantName,
      'stage': record.stage,
      'health': record.health,
      'progress': record.progress,
      'temperature': record.temperature,
      'humidity': record.humidity,
      'light': record.light,
      'soil_moisture': record.soilMoisture,
      'created_at': record.createdAt
    };
    await DatabaseHelper.getStore().insert('growth_records', bucket);
  }

  static async loadGrowth(limit: number): Promise<GrowthRecord[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql(
      'SELECT * FROM growth_records ORDER BY created_at DESC LIMIT ' + Math.max(1, limit));
    const records: GrowthRecord[] = [];
    try {
      while (resultSet.goToNextRow()) {
        records.push({
          id: RowUtil.str(resultSet, 'id'),
          plantId: RowUtil.str(resultSet, 'plant_id'),
          plantName: RowUtil.str(resultSet, 'plant_name'),
          stage: RowUtil.str(resultSet, 'stage'),
          health: RowUtil.num(resultSet, 'health'),
          progress: RowUtil.num(resultSet, 'progress'),
          temperature: RowUtil.num(resultSet, 'temperature'),
          humidity: RowUtil.num(resultSet, 'humidity'),
          light: RowUtil.num(resultSet, 'light'),
          soilMoisture: RowUtil.num(resultSet, 'soil_moisture'),
          createdAt: RowUtil.num(resultSet, 'created_at')
        });
      }
    } finally {
      resultSet.close();
    }
    records.reverse();
    return records;
  }

  static async removeGrowthByPlant(plantId: string): Promise<void> {
    const predicates = new relationalStore.RdbPredicates('growth_records');
    predicates.equalTo('plant_id', plantId);
    await DatabaseHelper.getStore().delete(predicates);
  }

  static async insertIrrigation(record: IrrigationRecord): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': record.id,
      'plant_id': record.plantId,
      'plant_name': record.plantName,
      'started_at': record.startedAt,
      'duration_sec': record.durationSec,
      'water_used': record.waterUsed,
      'mode': record.mode,
      'created_at': record.createdAt
    };
    await DatabaseHelper.getStore().insert('irrigation_records', bucket);
  }

  static async loadIrrigation(limit: number): Promise<IrrigationRecord[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql(
      'SELECT * FROM irrigation_records ORDER BY created_at DESC LIMIT ' + Math.max(1, limit));
    const records: IrrigationRecord[] = [];
    try {
      while (resultSet.goToNextRow()) {
        records.push({
          id: RowUtil.str(resultSet, 'id'),
          plantId: RowUtil.str(resultSet, 'plant_id'),
          plantName: RowUtil.str(resultSet, 'plant_name'),
          startedAt: RowUtil.num(resultSet, 'started_at'),
          durationSec: RowUtil.num(resultSet, 'duration_sec'),
          waterUsed: RowUtil.num(resultSet, 'water_used'),
          mode: RowUtil.str(resultSet, 'mode'),
          createdAt: RowUtil.num(resultSet, 'created_at')
        });
      }
    } finally {
      resultSet.close();
    }
    records.reverse();
    return records;
  }

  static async insertEvent(event: SystemEvent): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': event.id,
      'event_key': event.eventKey,
      'name': event.name,
      'level': event.level,
      'description': event.description,
      'handled': event.handled ? 1 : 0,
      'created_at': event.createdAt,
      'resolved_at': event.resolvedAt
    };
    await DatabaseHelper.getStore().insert('system_events', bucket);
  }

  static async resolveEvent(id: string, resolvedAt: number): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'handled': 1,
      'resolved_at': resolvedAt
    };
    const predicates = new relationalStore.RdbPredicates('system_events');
    predicates.equalTo('id', id);
    await DatabaseHelper.getStore().update(bucket, predicates);
  }

  static async loadEvents(limit: number): Promise<SystemEvent[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql(
      'SELECT * FROM system_events ORDER BY created_at DESC LIMIT ' + Math.max(1, limit));
    const events: SystemEvent[] = [];
    try {
      while (resultSet.goToNextRow()) {
        events.push({
          id: RowUtil.str(resultSet, 'id'),
          eventKey: RowUtil.str(resultSet, 'event_key'),
          name: RowUtil.str(resultSet, 'name'),
          level: RowUtil.str(resultSet, 'level') === EventLevel.DANGER ? EventLevel.DANGER :
            (RowUtil.str(resultSet, 'level') === EventLevel.WARNING ? EventLevel.WARNING : EventLevel.INFO),
          description: RowUtil.str(resultSet, 'description'),
          handled: RowUtil.bool(resultSet, 'handled'),
          createdAt: RowUtil.num(resultSet, 'created_at'),
          resolvedAt: RowUtil.num(resultSet, 'resolved_at')
        });
      }
    } finally {
      resultSet.close();
    }
    return events;
  }

  static async countEventsSince(sinceMs: number): Promise<number> {
    const store = DatabaseHelper.getStore();
    const sql = sinceMs > 0
      ? 'SELECT COUNT(*) AS total FROM system_events WHERE created_at >= ' +
        Math.floor(sinceMs) + ' AND level <> \'info\''
      : 'SELECT COUNT(*) AS total FROM system_events WHERE level <> \'info\'';
    const resultSet = await store.querySql(sql);
    let total = 0;
    try {
      if (resultSet.goToFirstRow()) {
        total = RowUtil.num(resultSet, 'total');
      }
    } finally {
      resultSet.close();
    }
    return total;
  }

  static async insertLog(log: OperationLog): Promise<void> {
    const bucket: relationalStore.ValuesBucket = {
      'id': log.id,
      'category': log.category,
      'description': log.description,
      'created_at': log.createdAt
    };
    await DatabaseHelper.getStore().insert('operation_logs', bucket);
  }

  static async loadLogs(limit: number): Promise<OperationLog[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql(
      'SELECT * FROM operation_logs ORDER BY created_at DESC LIMIT ' + Math.max(1, limit));
    const logs: OperationLog[] = [];
    try {
      while (resultSet.goToNextRow()) {
        logs.push({
          id: RowUtil.str(resultSet, 'id'),
          category: RowUtil.str(resultSet, 'category'),
          description: RowUtil.str(resultSet, 'description'),
          createdAt: RowUtil.num(resultSet, 'created_at')
        });
      }
    } finally {
      resultSet.close();
    }
    return logs;
  }
}
