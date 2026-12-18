import { AreaInfo, HOME_SLOT_ORDER } from '../shell/area';

/** The decision count area: the number of open decisions and the line that says who decides, in the home view's count slot, while the status lists the `decisions` feature. */
export const area: AreaInfo = {
  feature: 'decisions',
  slot: { order: HOME_SLOT_ORDER.decisionCount, component: () => import('./decision-count.component').then((m) => m.DecisionCountComponent) },
};
