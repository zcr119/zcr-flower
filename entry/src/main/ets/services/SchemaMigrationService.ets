import { relationalStore } from '@kit.ArkData';

export class SchemaMigrationService {
  static readonly CURRENT_VERSION: number = 1;

  static async migrate(store: relationalStore.RdbStore): Promise<void> {
    const current = store.version;
    if (current >= SchemaMigrationService.CURRENT_VERSION) {
      return;
    }
    try {
      await store.backup('smart_greenhouse_v1_backup.db');
    } catch (error) {
      console.error('数据库升级前备份失败: ' + JSON.stringify(error));
    }
    // 第二版后续阶段在此按版本追加迁移；当前版本不改变第一版表结构。
    store.version = SchemaMigrationService.CURRENT_VERSION;
  }
}
