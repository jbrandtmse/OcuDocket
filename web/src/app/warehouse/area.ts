import { strings } from '../../generated/strings';
import { AreaInfo, VIEW_ENTRY_ORDER } from '../shell/area';
import { fill } from '../shell/text.pipe';

/**
 * The address of the IRIS BI viewer for the dashboard that the catalog names, built only from catalog strings: the viewer path
 * of the warehouse catalog with the dashboard's name from the calls catalog, URL-encoded.
 */
export const dashboardAddress = (): string =>
  fill(strings['warehouse.dashboards.viewer'], { name: encodeURIComponent(strings['calls.dashboard.name']) });

/**
 * The warehouse area: the "Dashboards" entry under "Other views", which opens the named dashboard in a new tab, while the status
 * lists the `kpis` feature; and, with the guide on, step 8 and task check 4 (guide.ts, routes.ts). It has no `under` line: the
 * sign-in group test passed, so no account line stands under the entry.
 */
export const area: AreaInfo = {
  feature: 'kpis',
  entry: {
    order: VIEW_ENTRY_ORDER.dashboards,
    label: 'warehouse.dashboards.entry',
    opens: { newTab: dashboardAddress() },
  },
};
