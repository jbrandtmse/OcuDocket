import { AreaInfo, VIEW_ENTRY_ORDER } from '../shell/area';

/**
 * The feeds area: the "Data feed health" entry, last under "Other views", which opens the health view at `#/feeds`, while the status
 * lists the `feeds` feature. The entry is the area's place on the home view, so it declares no slot of its own.
 */
export const area: AreaInfo = {
  feature: 'feeds',
  entry: {
    order: VIEW_ENTRY_ORDER.feedHealth,
    label: 'feeds.view.title',
    opens: { route: '/feeds' },
  },
};
