import { AreaInfo, VIEW_ENTRY_ORDER } from '../shell/area';

/**
 * The log area: the "Decision log" entry, first under "Other views", which opens the decision log at `#/log`, while the status lists
 * the `log` feature. The entry is the area's place on the home view, so it declares no slot of its own.
 */
export const area: AreaInfo = {
  feature: 'log',
  entry: {
    order: VIEW_ENTRY_ORDER.decisionLog,
    label: 'log.view.title',
    opens: { route: '/log' },
  },
};
