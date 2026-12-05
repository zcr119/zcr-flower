import { PlantProfile, EnvRanges, GrowthStageDef, StageInfo } from './Models';

export const PLANT_PROFILES: PlantProfile[] = [
  {
    key: 'tomato',
    name: '番茄',
    category: '茄果类',
    icon: '🍅',
    totalDays: 90,
    needs: {
      tempMin: 18, tempMax: 28,
      humidityMin: 55, humidityMax: 80,
      lightMin: 25000, lightMax: 60000,
      co2Min: 400, co2Max: 1200,
      soilMin: 60, soilMax: 80,
      soilTempMin: 16, soilTempMax: 26
    },
    stages: [
      { name: '种子期', start: 0, end: 3 },
      { name: '发芽期', start: 3, end: 8 },
      { name: '幼苗期', start: 8, end: 20 },
      { name: '生长期', start: 20, end: 45 },
      { name: '开花期', start: 45, end: 60 },
      { name: '结果期', start: 60, end: 85 },
      { name: '成熟期', start: 85, end: 100 }
    ],
    description: '喜温喜光，结果期对温湿度与水分较敏感，需要充足光照和均衡水肥。'
  },
  {
    key: 'lettuce',
    name: '生菜',
    category: '叶菜类',
    icon: '🥬',
    totalDays: 55,
    needs: {
      tempMin: 15, tempMax: 22,
      humidityMin: 60, humidityMax: 80,
      lightMin: 12000, lightMax: 30000,
      co2Min: 400, co2Max: 1000,
      soilMin: 65, soilMax: 85,
      soilTempMin: 14, soilTempMax: 22
    },
    stages: [
      { name: '种子期', start: 0, end: 4 },
      { name: '发芽期', start: 4, end: 10 },
      { name: '幼苗期', start: 10, end: 25 },
      { name: '生长期', start: 25, end: 70 },
      { name: '成熟期', start: 70, end: 100 }
    ],
    description: '喜凉爽湿润，耐弱光，忌高温强光，适合水培与叶菜密植。'
  },
  {
    key: 'strawberry',
    name: '草莓',
    category: '浆果类',
    icon: '🍓',
    totalDays: 120,
    needs: {
      tempMin: 15, tempMax: 25,
      humidityMin: 50, humidityMax: 75,
      lightMin: 20000, lightMax: 45000,
      co2Min: 400, co2Max: 1000,
      soilMin: 55, soilMax: 75,
      soilTempMin: 14, soilTempMax: 24
    },
    stages: [
      { name: '种子期', start: 0, end: 3 },
      { name: '发芽期', start: 3, end: 7 },
      { name: '幼苗期', start: 7, end: 18 },
      { name: '生长期', start: 18, end: 45 },
      { name: '开花期', start: 45, end: 58 },
      { name: '结果期', start: 58, end: 82 },
      { name: '成熟期', start: 82, end: 100 }
    ],
    description: '喜光且通风良好，花期湿度过高易发生病害，结果期需稳定水肥。'
  },
  {
    key: 'cucumber',
    name: '黄瓜',
    category: '瓜类',
    icon: '🥒',
    totalDays: 65,
    needs: {
      tempMin: 20, tempMax: 30,
      humidityMin: 60, humidityMax: 85,
      lightMin: 25000, lightMax: 50000,
      co2Min: 450, co2Max: 1200,
      soilMin: 65, soilMax: 85,
      soilTempMin: 18, soilTempMax: 28
    },
    stages: [
      { name: '种子期', start: 0, end: 3 },
      { name: '发芽期', start: 3, end: 8 },
      { name: '幼苗期', start: 8, end: 18 },
      { name: '生长期', start: 18, end: 40 },
      { name: '开花期', start: 40, end: 55 },
      { name: '结果期', start: 55, end: 82 },
      { name: '成熟期', start: 82, end: 100 }
    ],
    description: '喜温喜湿，生长迅速，结果期需水量大，需保持较高土壤湿度。'
  },
  {
    key: 'wheat',
    name: '小麦',
    category: '禾谷类',
    icon: '🌾',
    totalDays: 100,
    needs: {
      tempMin: 12, tempMax: 24,
      humidityMin: 45, humidityMax: 70,
      lightMin: 25000, lightMax: 55000,
      co2Min: 400, co2Max: 1000,
      soilMin: 50, soilMax: 70,
      soilTempMin: 10, soilTempMax: 22
    },
    stages: [
      { name: '种子期', start: 0, end: 3 },
      { name: '发芽期', start: 3, end: 8 },
      { name: '分蘖期', start: 8, end: 30 },
      { name: '拔节期', start: 30, end: 50 },
      { name: '抽穗期', start: 50, end: 70 },
      { name: '灌浆期', start: 70, end: 88 },
      { name: '成熟期', start: 88, end: 100 }
    ],
    description: '喜光耐凉，分蘖期与灌浆期对水分敏感，适合作为对照作物。'
  },
  {
    key: 'mint',
    name: '薄荷',
    category: '香草类',
    icon: '🌿',
    totalDays: 60,
    needs: {
      tempMin: 15, tempMax: 26,
      humidityMin: 55, humidityMax: 80,
      lightMin: 15000, lightMax: 40000,
      co2Min: 400, co2Max: 1000,
      soilMin: 60, soilMax: 80,
      soilTempMin: 14, soilTempMax: 24
    },
    stages: [
      { name: '种子期', start: 0, end: 4 },
      { name: '发芽期', start: 4, end: 10 },
      { name: '幼苗期', start: 10, end: 25 },
      { name: '生长期', start: 25, end: 75 },
      { name: '成熟期', start: 75, end: 100 }
    ],
    description: '适应性强，喜湿润环境，适合观察修剪与多次采收对生长的影响。'
  }
];

export function getPlantProfile(key: string): PlantProfile {
  for (let i = 0; i < PLANT_PROFILES.length; i++) {
    if (PLANT_PROFILES[i].key === key) {
      return PLANT_PROFILES[i];
    }
  }
  return PLANT_PROFILES[0];
}

export function stageInfoFor(profile: PlantProfile, progress: number): StageInfo {
  let index = profile.stages.length - 1;
  for (let i = 0; i < profile.stages.length; i++) {
    if (progress < profile.stages[i].end) {
      index = i;
      break;
    }
  }
  const stage = profile.stages[index];
  return {
    index: index,
    name: stage.name,
    start: stage.start,
    end: stage.end
  };
}

export function categoryList(): string[] {
  const result: string[] = [];
  for (let i = 0; i < PLANT_PROFILES.length; i++) {
    const category = PLANT_PROFILES[i].category;
    if (result.indexOf(category) < 0) {
      result.push(category);
    }
  }
  return result;
}

export function profileNeedsCopy(profile: PlantProfile): EnvRanges {
  const n = profile.needs;
  return {
    tempMin: n.tempMin, tempMax: n.tempMax,
    humidityMin: n.humidityMin, humidityMax: n.humidityMax,
    lightMin: n.lightMin, lightMax: n.lightMax,
    co2Min: n.co2Min, co2Max: n.co2Max,
    soilMin: n.soilMin, soilMax: n.soilMax,
    soilTempMin: n.soilTempMin, soilTempMax: n.soilTempMax
  };
}
