import { OperationLog, generateId } from '../models/Models';
import { RecordRepository } from '../repositories/RecordRepository';
import { GreenhouseStore } from './GreenhouseStore';

export class AuditService {
  static log(category: string, description: string): void {
    const store = GreenhouseStore.getInstance();
    const entry: OperationLog = {
      id: generateId('log'),
      category: category,
      description: description,
      createdAt: Date.now()
    };
    store.operations.unshift(entry);
    if (store.operations.length > 300) {
      store.operations.pop();
    }
    RecordRepository.insertLog(entry).catch((error: Error) => {
      console.error('写入操作日志失败: ' + error.message);
    });
    store.bump();
  }
}
