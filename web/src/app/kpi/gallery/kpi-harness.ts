import { provideBrowserGlobalErrorListeners, provideZonelessChangeDetection, signal } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import { withHome } from '../../shell/app.routes';
import { slotsOf } from '../../shell/area';
import { HOME_SLOTS } from '../../shell/home.component';
import { RootComponent } from '../../shell/root.component';
import { ScrollKeeper } from '../../shell/scroll-keeper';
import { provideHumidityTile } from '../../humidity/provide-humidity-tile';
import { area } from '../area';
import { KPI_CHANGED, KPI_TILE_PARTS } from '../kpi-hooks';
import { ClockPartComponent } from './clock-part.component';

/** The KPI id whose tile holds the test part: a clock time as a field of its own. */
const CLOCK_KPI_ID = 'OcuZzClock';

/**
 * Starts the real root component, in the test-only build, with the KPI area's slot and the humidity tile's body, for the Chromium
 * check of the tiles (web/components/kpi-tiles.spec.ts and humidity-tile.spec.ts); the page's API is the spec's stub. `window.ocuKpiChanged(ids)` sets the ids of the KPIs whose
 * figure counts as changed, and `window.ocuPlaced()` settles when the page has been put where the latest navigation belongs.
 */
export function bootstrapKpiHarness(): void {
  const changed = signal<ReadonlySet<string>>(new Set());
  bootstrapApplication(RootComponent, {
    providers: [
      provideZonelessChangeDetection(),
      provideBrowserGlobalErrorListeners(),
      provideRouter(withHome([]), withHashLocation(), withDisabledInitialNavigation()),
      { provide: HOME_SLOTS, useValue: slotsOf('kpi', area) },
      { provide: KPI_CHANGED, useValue: changed.asReadonly() },
      { provide: KPI_TILE_PARTS, useValue: new Map([[CLOCK_KPI_ID, ClockPartComponent]]) },
      provideHumidityTile(),
    ],
  })
    .then((app) => {
      Object.assign(window, {
        ocuPlaced: () => app.injector.get(ScrollKeeper).whenPlaced(),
        ocuKpiChanged: (ids: string[]) => changed.set(new Set(ids)),
      });
    })
    .catch((error: unknown) => {
      console.error(error);
    });
}
