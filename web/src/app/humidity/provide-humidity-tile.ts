import { EnvironmentProviders, makeEnvironmentProviders } from '@angular/core';

import { KPI_TILE_BODIES } from '../kpi/kpi-hooks';
import { HumidityTileComponent } from './humidity-tile.component';

/** The id of the humidity KPI (OcuDocket.Ops.HumidityKpi). */
export const HUMIDITY_KPI_ID = 'OcuHumidity';

/**
 * The humidity tile's provider: the body of the KPI OcuHumidity is the humidity tile component, and its tile takes a whole row of
 * the grid.
 */
export function provideHumidityTile(): EnvironmentProviders {
  return makeEnvironmentProviders([{ provide: KPI_TILE_BODIES, useValue: new Map([[HUMIDITY_KPI_ID, { component: HumidityTileComponent, fullRow: true }]]) }]);
}
