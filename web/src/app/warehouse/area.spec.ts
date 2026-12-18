import { describe, expect, it } from 'vitest';

import { strings } from '../../generated/strings';
import { VIEW_ENTRY_ORDER, entriesOf } from '../shell/area';
import { area, dashboardAddress } from './area';

// Tier 1 of the warehouse area: its "Dashboards" entry (place, label key, the new-tab address built from the catalog, no line
// under it) under jsdom. That the link renders and the dashboard opens is the stack's browser check (web/browser/dashboards.spec.ts).

describe('the warehouse area', () => {
  it('is listed with the kpis feature and holds no slot', () => {
    expect(area.feature).toBe('kpis');
    expect(area.slot).toBeUndefined();
  });

  it('declares the Dashboards entry in its fixed place of Other views, labelled by the catalog key', () => {
    expect(area.entry?.order).toBe(VIEW_ENTRY_ORDER.dashboards);
    expect(area.entry?.label).toBe('warehouse.dashboards.entry');
    expect(strings['warehouse.dashboards.entry']).not.toBe('');
  });

  it('opens the named dashboard in a new tab at the address that the catalog strings build', () => {
    const name = strings['calls.dashboard.name'];
    const path = strings['warehouse.dashboards.viewer'];
    const expected = path.replace('{name}', encodeURIComponent(name));
    expect(path).toContain('{name}');
    expect(expected).not.toContain('{');
    expect(expected).not.toContain(' ');
    expect(area.entry?.opens).toEqual({ newTab: expected });
    expect(dashboardAddress()).toBe(expected);
  });

  it('has no line under the entry, because the sign-in group test passed', () => {
    expect(area.entry?.under).toBeUndefined();
    expect(entriesOf('warehouse', area)).toEqual([{ ...area.entry, folder: 'warehouse', feature: 'kpis' }]);
  });
});
