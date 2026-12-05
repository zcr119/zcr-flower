import { promptAction } from '@kit.ArkUI';
import { EventLevel, SystemEvent, generateId } from '../models/Models';
import { RecordRepository } from '../repositories/RecordRepository';
import { GreenhouseStore } from './GreenhouseStore';

export class EventService {
  static raise(key: string, name: string, level: EventLevel, description: string): void {
    const store = GreenhouseStore.getInstance();
    if (store.activeAnomalies.has(key)) {
      return;
    }
    EventService.insert(name, level, description, key);
    if (store.notificationsEnabled && level !== EventLevel.INFO) {
      promptAction.showToast({ message: name + '：' + description, duration: 2500 });
    }
  }

  static note(name: string, level: EventLevel, description: string): void {
    EventService.insert(name, level, description, '');
  }

  private static insert(name: string, level: EventLevel, description: string, key: string): void {
    const store = GreenhouseStore.getInstance();
    const event: SystemEvent = {
      id: generateId('evt'),
      eventKey: key,
      name: name,
      level: level,
      description: description,
      handled: false,
      createdAt: Date.now(),
      resolvedAt: 0
    };
    store.events.unshift(event);
    if (store.events.length > 300) {
      store.events.pop();
    }
    if (key.length > 0) {
      store.activeAnomalies.set(key, event.id);
    }
    RecordRepository.insertEvent(event).catch((error: Error) => {
      console.error('写入事件失败: ' + error.message);
    });
    store.bump();
  }

  static resolve(key: string): void {
    const store = GreenhouseStore.getInstance();
    const id = store.activeAnomalies.get(key);
    if (id === undefined) {
      return;
    }
    store.activeAnomalies.delete(key);
    for (let i = 0; i < store.events.length; i++) {
      if (store.events[i].id === id) {
        store.events[i].handled = true;
        store.events[i].resolvedAt = Date.now();
        break;
      }
    }
    RecordRepository.resolveEvent(id, Date.now()).catch((error: Error) => {
      console.error('更新事件失败: ' + error.message);
    });
    store.bump();
  }

  static restoreActive(events: SystemEvent[]): void {
    const store = GreenhouseStore.getInstance();
    store.activeAnomalies.clear();
    for (let i = 0; i < events.length; i++) {
      const event = events[i];
      if (!event.handled && event.eventKey.length > 0) {
        store.activeAnomalies.set(event.eventKey, event.id);
      }
    }
  }

  static unresolvedEvents(): SystemEvent[] {
    const store = GreenhouseStore.getInstance();
    const result: SystemEvent[] = [];
    for (let i = 0; i < store.events.length; i++) {
      if (!store.events[i].handled && store.events[i].level !== EventLevel.INFO) {
        result.push(store.events[i]);
      }
    }
    return result;
  }
}
