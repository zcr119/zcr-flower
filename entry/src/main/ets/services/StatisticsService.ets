import { EnvironmentRecord, GrowthRecord, IrrigationRecord, OperationLog, recordValue } from '../models/Models';
import { RecordRepository } from '../repositories/RecordRepository';

export interface EnvironmentSummary {
  count: number;
  temperatureAvg: number;
  temperatureMin: number;
  temperatureMax: number;
  humidityAvg: number;
  lightAvg: number;
  co2Avg: number;
  soilAvg: number;
}

export class StatisticsService {
  static async loadSeries(rangeMs: number): Promise<EnvironmentRecord[]> {
    const since = rangeMs > 0 ? Date.now() - rangeMs : 0;
    return RecordRepository.loadEnvironmentSince(since, 1000);
  }

  static async countEvents(rangeMs: number): Promise<number> {
    const since = rangeMs > 0 ? Date.now() - rangeMs : 0;
    return RecordRepository.countEventsSince(since);
  }

  static async loadIrrigation(limit: number): Promise<IrrigationRecord[]> {
    return RecordRepository.loadIrrigation(limit);
  }

  static async loadGrowth(limit: number): Promise<GrowthRecord[]> {
    return RecordRepository.loadGrowth(limit);
  }

  static async loadLogs(limit: number): Promise<OperationLog[]> {
    return RecordRepository.loadLogs(limit);
  }

  static seriesValues(records: EnvironmentRecord[], metric: string): number[] {
    const values: number[] = [];
    for (let i = 0; i < records.length; i++) {
      if (metric === 'temperature') {
        values.push(records[i].temperature);
      } else if (metric === 'humidity') {
        values.push(records[i].humidity);
      } else if (metric === 'light') {
        values.push(records[i].light);
      } else if (metric === 'co2') {
        values.push(records[i].co2);
      } else if (metric === 'soilMoisture') {
        values.push(records[i].soilMoisture);
      } else {
        values.push(records[i].soilTemp);
      }
    }
    return values;
  }

  static summarize(records: EnvironmentRecord[]): EnvironmentSummary {
    if (records.length === 0) {
      return {
        count: 0,
        temperatureAvg: 0, temperatureMin: 0, temperatureMax: 0,
        humidityAvg: 0, lightAvg: 0, co2Avg: 0, soilAvg: 0
      };
    }
    let tempSum = 0;
    let tempMin = records[0].temperature;
    let tempMax = records[0].temperature;
    let humiditySum = 0;
    let lightSum = 0;
    let co2Sum = 0;
    let soilSum = 0;
    for (let i = 0; i < records.length; i++) {
      const record = records[i];
      tempSum += record.temperature;
      humiditySum += record.humidity;
      lightSum += record.light;
      co2Sum += record.co2;
      soilSum += record.soilMoisture;
      if (record.temperature < tempMin) {
        tempMin = record.temperature;
      }
      if (record.temperature > tempMax) {
        tempMax = record.temperature;
      }
    }
    const count = records.length;
    return {
      count: count,
      temperatureAvg: tempSum / count,
      temperatureMin: tempMin,
      temperatureMax: tempMax,
      humidityAvg: humiditySum / count,
      lightAvg: lightSum / count,
      co2Avg: co2Sum / count,
      soilAvg: soilSum / count
    };
  }
}
