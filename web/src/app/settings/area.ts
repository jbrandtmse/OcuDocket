import { AreaInfo, VIEW_ENTRY_ORDER } from '../shell/area';

/**
 * The settings area: the "Settings" entry under "Other views", between the decision log and the dashboards, which opens the
 * settings view at `#/settings`, while the status lists the `settings` feature. The entry is the area's place on the home view, so it
 * declares no slot of its own.
 */
export const area: AreaInfo = {
  feature: 'settings',
  entry: {
    order: VIEW_ENTRY_ORDER.settings,
    label: 'settings.view.title',
    opens: { route: '/settings' },
  },
};
