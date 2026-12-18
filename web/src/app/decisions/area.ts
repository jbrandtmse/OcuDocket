import { AreaInfo, HOME_SLOT_ORDER } from '../shell/area';

/** The decision list area: the deadline groups and their rows in the home view's list slot, while the status lists the `decisions` feature. */
export const area: AreaInfo = {
  feature: 'decisions',
  slot: { order: HOME_SLOT_ORDER.decisionList, component: () => import('./decision-list.component').then((m) => m.DecisionListComponent) },
};
