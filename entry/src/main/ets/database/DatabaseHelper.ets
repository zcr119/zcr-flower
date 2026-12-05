import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

export class DatabaseHelper {
  private static store: relationalStore.RdbStore | null = null;

  static async init(context: common.Context): Promise<void> {
    if (DatabaseHelper.store !== null) {
      return;
    }
    const config: relationalStore.StoreConfig = {
      name: 'smart_greenhouse.db',
      securityLevel: relationalStore.SecurityLevel.S1
    };
    DatabaseHelper.store = await relationalStore.getRdbStore(context, config);
    await DatabaseHelper.createTables(DatabaseHelper.store);
  }

  static getStore(): relationalStore.RdbStore {
    if (DatabaseHelper.store === null) {
      throw new Error('数据库尚未初始化');
    }
    return DatabaseHelper.store;
  }

  private static async createTables(store: relationalStore.RdbStore): Promise<void> {
    const sqlList: string[] = [
      'CREATE TABLE IF NOT EXISTS plants (' +
        'id TEXT PRIMARY KEY, name TEXT, species_key TEXT, category TEXT, icon TEXT, ' +
        'quantity INTEGER, planted_at INTEGER, stage TEXT, stage_index INTEGER, ' +
        'progress REAL, health REAL, ' +
        'temp_min REAL, temp_max REAL, humidity_min REAL, humidity_max REAL, ' +
        'light_min REAL, light_max REAL, co2_min REAL, co2_max REAL, ' +
        'soil_min REAL, soil_max REAL, soil_temp_min REAL, soil_temp_max REAL, ' +
        'last_watered_at INTEGER, last_fertilized_at INTEGER, last_pruned_at INTEGER, notes TEXT)',
      'CREATE TABLE IF NOT EXISTS devices (' +
        'id TEXT PRIMARY KEY, name TEXT, type TEXT, icon TEXT, is_on INTEGER, state TEXT, ' +
        'power REAL, health REAL, fault INTEGER, run_minutes REAL, energy_kwh REAL, fault_reason TEXT)',
      'CREATE TABLE IF NOT EXISTS automation_rules (' +
        'id TEXT PRIMARY KEY, name TEXT, enabled INTEGER, metric TEXT, operator TEXT, ' +
        'threshold REAL, device_id TEXT, action TEXT, priority INTEGER, cooldown_minutes INTEGER, ' +
        'last_triggered_at INTEGER, trigger_count INTEGER)',
      'CREATE TABLE IF NOT EXISTS irrigation_records (' +
        'id TEXT PRIMARY KEY, plant_id TEXT, plant_name TEXT, started_at INTEGER, ' +
        'duration_sec INTEGER, water_used REAL, mode TEXT, created_at INTEGER)',
      'CREATE TABLE IF NOT EXISTS growth_records (' +
        'id TEXT PRIMARY KEY, plant_id TEXT, plant_name TEXT, stage TEXT, health REAL, ' +
        'progress REAL, temperature REAL, humidity REAL, light REAL, soil_moisture REAL, created_at INTEGER)',
      'CREATE TABLE IF NOT EXISTS environment_history (' +
        'id TEXT PRIMARY KEY, temperature REAL, humidity REAL, light REAL, co2 REAL, ' +
        'soil_moisture REAL, soil_temp REAL, created_at INTEGER)',
      'CREATE TABLE IF NOT EXISTS system_events (' +
        'id TEXT PRIMARY KEY, event_key TEXT, name TEXT, level TEXT, description TEXT, ' +
        'handled INTEGER, created_at INTEGER, resolved_at INTEGER)',
      'CREATE TABLE IF NOT EXISTS operation_logs (' +
        'id TEXT PRIMARY KEY, category TEXT, description TEXT, created_at INTEGER)'
    ];
    for (let i = 0; i < sqlList.length; i++) {
      await store.executeSql(sqlList[i]);
    }
  }

  static async clearAll(): Promise<void> {
    const store = DatabaseHelper.getStore();
    const tables: string[] = [
      'plants', 'devices', 'automation_rules', 'irrigation_records',
      'growth_records', 'environment_history', 'system_events', 'operation_logs'
    ];
    for (let i = 0; i < tables.length; i++) {
      await store.executeSql('DELETE FROM ' + tables[i]);
    }
  }
}
