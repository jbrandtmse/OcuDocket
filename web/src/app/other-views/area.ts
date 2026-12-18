import { AreaInfo, HOME_SLOT_ORDER } from '../shell/area';

/**
 * "Other views": the last place on the home view, under a heading, holding the entries that areas declare with `entry` in their
 * own area.ts. The slot's feature is the status's, which is always listed; each entry carries its own area's feature, and the slot
 * renders nothing while no entry is present.
 */
export const area: AreaInfo = {
  feature: 'status',
  slot: { order: HOME_SLOT_ORDER.otherViews, component: () => import('./view-entries.component').then((m) => m.ViewEntriesComponent) },
};
