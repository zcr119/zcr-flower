import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { AppBootstrap } from '../services/AppBootstrap';
import { PersistenceService } from '../services/PersistenceService';
import { SimulationEngine } from '../services/SimulationEngine';

const DOMAIN: number = 0x0001;
const TAG: string = 'SmartGreenhouse';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }

  onDestroy(): void {
    SimulationEngine.getInstance().pause();
    PersistenceService.persistNow();
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load content: %{public}s', JSON.stringify(err));
        return;
      }
      AppBootstrap.init(this.context).catch((error: Error) => {
        hilog.error(DOMAIN, TAG, 'Bootstrap failed: %{public}s', error.message);
      });
    });
  }

  onWindowStageDestroy(): void {
    SimulationEngine.getInstance().pause();
  }

  onForeground(): void {
    SimulationEngine.getInstance().resume();
  }

  onBackground(): void {
    SimulationEngine.getInstance().pause();
    PersistenceService.persistNow();
  }
}
