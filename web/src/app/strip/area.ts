import { AreaInfo, HOME_SLOT_ORDER } from '../shell/area';

/** The strip area: "To do and watch" in the home view's `todo` slot, below the decision list, while the status lists the `strip` feature. */
export const area: AreaInfo = {
  feature: 'strip',
  slot: { order: HOME_SLOT_ORDER.todo, component: () => import('./todo-strip.component').then((m) => m.TodoStripComponent) },
};
