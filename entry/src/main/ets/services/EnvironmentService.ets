import { clamp, EventLevel } from '../models/Models';
import { DeviceType } from '../models/Models';
import { EventService } from './EventService';
import { GreenhouseStore } from './GreenhouseStore';
import { PlantService } from './PlantService';

export class EnvironmentService {
  private static noise(range: number): number {
    return (Math.random() - 0.5) * 2 * range;
  }

  static update(): void {
    const store = GreenhouseStore.getInstance();
    const env = store.env;
    const simDate = new Date(store.simTimeMs);
    const hour = simDate.getHours() + simDate.getMinutes() / 60;
    const isDay = hour >= 6 && hour < 18;
    const solar = isDay ? Math.sin(Math.PI * (hour - 6) / 12) : 0;
    const growLightOn = store.deviceOn(DeviceType.GROW_LIGHT);

    const targetTemp = store.climateTargets.temperature + (isDay ? 1.8 : -2.2);
    env.temperature += (targetTemp - env.temperature) * 0.05 + EnvironmentService.noise(0.25);
    if (store.deviceOn(DeviceType.FAN)) {
      env.temperature -= 0.6;
      env.humidity -= 0.7;
      env.co2 -= 6;
    }
    if (store.deviceOn(DeviceType.HVAC)) {
      env.temperature += (24 - env.temperature) * 0.18;
    }
    if (store.deviceOn(DeviceType.HUMIDIFIER)) {
      env.humidity += 1.1;
    }
    env.humidity += (store.climateTargets.humidity - env.humidity) * 0.008;

    const sunlight = solar * 68000;
    const grow = growLightOn ? 22000 : 0;
    env.light = clamp(sunlight + grow + EnvironmentService.noise(900), 0, 90000);

    if (store.deviceOn(DeviceType.CO2_GENERATOR)) {
      env.co2 += 38;
    }
    if (env.light > 12000) {
      env.co2 -= 1.2;
      env.humidity += 0.03;
    } else {
      env.co2 += 0.8;
    }
    env.co2 += (store.climateTargets.co2 - env.co2) * 0.004;

    const plantCount = Math.max(1, store.plants.length);
    env.soilMoisture -= 0.10 + 0.01 * plantCount;

    const nutrientTarget = store.deviceOn(DeviceType.CIRCULATION_PUMP) ? 21.5 : env.temperature - 2.5;
    env.nutrientTemp += (nutrientTarget - env.nutrientTemp) * 0.05;
    if (store.deviceOn(DeviceType.NUTRIENT_DISPENSER)) {
      env.ph += (6.2 - env.ph) * 0.08;
    } else {
      env.ph += (6.5 - env.ph) * 0.01 + EnvironmentService.noise(0.005);
    }
    env.soilTemp += ((env.temperature - 1.6) - env.soilTemp) * 0.06 + EnvironmentService.noise(0.08);

    env.temperature = clamp(env.temperature, 5, 45);
    env.humidity = clamp(env.humidity, 20, 98);
    env.co2 = clamp(env.co2, 300, 2000);
    env.soilMoisture = clamp(env.soilMoisture, 5, 95);
    env.soilTemp = clamp(env.soilTemp, 5, 40);
    env.nutrientTemp = clamp(env.nutrientTemp, 5, 40);
    env.ph = clamp(env.ph, 4.5, 8.5);
    env.timestamp = store.simTimeMs;
  }

  static checkAnomalies(): void {
    const store = GreenhouseStore.getInstance();
    const env = store.env;

    if (env.temperature > 35) {
      EventService.raise('env-temp-high', '高温预警', EventLevel.DANGER,
        '温室温度 ' + env.temperature.toFixed(1) + '℃，高于安全上限 35℃');
    } else if (env.temperature < 12) {
      EventService.raise('env-temp-low', '低温预警', EventLevel.WARNING,
        '温室温度 ' + env.temperature.toFixed(1) + '℃，低于安全下限 12℃');
    } else {
      EventService.resolve('env-temp-high');
      EventService.resolve('env-temp-low');
    }

    if (env.humidity > 92) {
      EventService.raise('env-humidity-high', '湿度过高', EventLevel.WARNING,
        '空气湿度 ' + env.humidity.toFixed(0) + '%，易诱发病害');
    } else if (env.humidity < 25) {
      EventService.raise('env-humidity-low', '湿度过低', EventLevel.WARNING,
        '空气湿度 ' + env.humidity.toFixed(0) + '%，植物蒸腾压力增大');
    } else {
      EventService.resolve('env-humidity-high');
      EventService.resolve('env-humidity-low');
    }

    if (env.co2 > 1600) {
      EventService.raise('env-co2-high', 'CO₂ 浓度过高', EventLevel.WARNING,
        '二氧化碳浓度 ' + env.co2.toFixed(0) + ' ppm，注意通风');
    } else if (env.co2 < 350) {
      EventService.raise('env-co2-low', 'CO₂ 浓度过低', EventLevel.WARNING,
        '二氧化碳浓度 ' + env.co2.toFixed(0) + ' ppm，光合作用受限');
    } else {
      EventService.resolve('env-co2-high');
      EventService.resolve('env-co2-low');
    }

    if (env.soilMoisture < 20) {
      EventService.raise('env-soil-low', '土壤严重缺水', EventLevel.WARNING,
        '土壤湿度 ' + env.soilMoisture.toFixed(0) + '%，需要立即灌溉');
    } else {
      EventService.resolve('env-soil-low');
    }

    let stressed = 0;
    for (let i = 0; i < store.plants.length; i++) {
      const evaluation = PlantService.evaluateHealth(store.plants[i], env, store.simTimeMs);
      if (!evaluation.suitable) {
        stressed++;
      }
    }
    if (stressed > 0) {
      EventService.raise('plants-stress', '植物环境胁迫', EventLevel.WARNING,
        stressed + ' 种植物当前环境评分低于 70，生长速度下降');
    } else {
      EventService.resolve('plants-stress');
    }
  }
}
