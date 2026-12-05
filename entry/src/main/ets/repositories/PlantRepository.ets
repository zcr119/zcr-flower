import { relationalStore } from '@kit.ArkData';
import { Plant } from '../models/Models';
import { DatabaseHelper } from '../database/DatabaseHelper';
import { RowUtil } from '../database/RowUtil';

const TABLE = 'plants';

export class PlantRepository {
  private static toBucket(plant: Plant): relationalStore.ValuesBucket {
    return {
      'id': plant.id,
      'name': plant.name,
      'species_key': plant.speciesKey,
      'category': plant.category,
      'icon': plant.icon,
      'quantity': plant.quantity,
      'planted_at': plant.plantedAt,
      'stage': plant.stage,
      'stage_index': plant.stageIndex,
      'progress': plant.progress,
      'health': plant.health,
      'temp_min': plant.needs.tempMin,
      'temp_max': plant.needs.tempMax,
      'humidity_min': plant.needs.humidityMin,
      'humidity_max': plant.needs.humidityMax,
      'light_min': plant.needs.lightMin,
      'light_max': plant.needs.lightMax,
      'co2_min': plant.needs.co2Min,
      'co2_max': plant.needs.co2Max,
      'soil_min': plant.needs.soilMin,
      'soil_max': plant.needs.soilMax,
      'soil_temp_min': plant.needs.soilTempMin,
      'soil_temp_max': plant.needs.soilTempMax,
      'last_watered_at': plant.lastWateredAt,
      'last_fertilized_at': plant.lastFertilizedAt,
      'last_pruned_at': plant.lastPrunedAt,
      'notes': plant.notes
    };
  }

  static async save(plant: Plant): Promise<void> {
    const store = DatabaseHelper.getStore();
    await store.insert(TABLE, PlantRepository.toBucket(plant),
      relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  static async saveAll(plants: Plant[]): Promise<void> {
    for (let i = 0; i < plants.length; i++) {
      await PlantRepository.save(plants[i]);
    }
  }

  static async remove(id: string): Promise<void> {
    const predicates = new relationalStore.RdbPredicates(TABLE);
    predicates.equalTo('id', id);
    await DatabaseHelper.getStore().delete(predicates);
  }

  static async loadAll(): Promise<Plant[]> {
    const store = DatabaseHelper.getStore();
    const resultSet = await store.querySql('SELECT * FROM plants ORDER BY planted_at ASC');
    const plants: Plant[] = [];
    try {
      while (resultSet.goToNextRow()) {
        plants.push({
          id: RowUtil.str(resultSet, 'id'),
          name: RowUtil.str(resultSet, 'name'),
          speciesKey: RowUtil.str(resultSet, 'species_key'),
          category: RowUtil.str(resultSet, 'category'),
          icon: RowUtil.str(resultSet, 'icon'),
          quantity: RowUtil.num(resultSet, 'quantity'),
          plantedAt: RowUtil.num(resultSet, 'planted_at'),
          stage: RowUtil.str(resultSet, 'stage'),
          stageIndex: RowUtil.num(resultSet, 'stage_index'),
          progress: RowUtil.num(resultSet, 'progress'),
          health: RowUtil.num(resultSet, 'health'),
          needs: {
            tempMin: RowUtil.num(resultSet, 'temp_min'),
            tempMax: RowUtil.num(resultSet, 'temp_max'),
            humidityMin: RowUtil.num(resultSet, 'humidity_min'),
            humidityMax: RowUtil.num(resultSet, 'humidity_max'),
            lightMin: RowUtil.num(resultSet, 'light_min'),
            lightMax: RowUtil.num(resultSet, 'light_max'),
            co2Min: RowUtil.num(resultSet, 'co2_min'),
            co2Max: RowUtil.num(resultSet, 'co2_max'),
            soilMin: RowUtil.num(resultSet, 'soil_min'),
            soilMax: RowUtil.num(resultSet, 'soil_max'),
            soilTempMin: RowUtil.num(resultSet, 'soil_temp_min'),
            soilTempMax: RowUtil.num(resultSet, 'soil_temp_max')
          },
          lastWateredAt: RowUtil.num(resultSet, 'last_watered_at'),
          lastFertilizedAt: RowUtil.num(resultSet, 'last_fertilized_at'),
          lastPrunedAt: RowUtil.num(resultSet, 'last_pruned_at'),
          notes: RowUtil.str(resultSet, 'notes')
        });
      }
    } finally {
      resultSet.close();
    }
    return plants;
  }
}
