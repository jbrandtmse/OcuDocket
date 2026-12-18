import type { AreaInfo } from '../shell/area';

/**
 * The humidity area: task check 3 and its step of the guide, while the status lists the `humidity` feature. It has no home slot and
 * no entry: the tile of the humidity KPI is the KPI grid's (provide-humidity-tile.ts), and the check opens from the guide.
 */
export const area: AreaInfo = {
  feature: 'humidity',
};
