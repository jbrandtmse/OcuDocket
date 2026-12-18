import { AreaInfo, HOME_SLOT_ORDER } from '../shell/area';

/**
 * The four ways into the tasks, in the home view's slot below the KPIs while the guide is on. The ways come from the well formed guide
 * files that declare a `task` and an `opens`; the slot's own feature is the status's, which is always listed, and each way carries its
 * own area's feature.
 */
export const area: AreaInfo = {
  feature: 'status',
  slot: { order: HOME_SLOT_ORDER.taskWays, guideOnly: true, component: () => import('./task-ways.component').then((m) => m.TaskWaysComponent) },
};
