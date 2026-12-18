import { ApplicationConfig, Provider, inject, provideBrowserGlobalErrorListeners, provideZonelessChangeDetection } from '@angular/core';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import { provideGuide } from '../guide/provide-guide';
import { provideHumidityTile } from '../humidity/provide-humidity-tile';
import { KPI_CHANGED } from '../kpi/kpi-hooks';
import { routes } from './app.routes';
import { ChangedFigures } from './changed-figures';

/** Gives Epic 4's KPI tiles the record's set, so that the tiles of the moved figures show the changed look. */
export function provideChangedFigures(): Provider {
  return { provide: KPI_CHANGED, useFactory: () => inject(ChangedFigures).kpis };
}

export const appConfig: ApplicationConfig = {
  providers: [provideZonelessChangeDetection(), provideBrowserGlobalErrorListeners(), provideRouter(routes, withHashLocation(), withDisabledInitialNavigation()), provideGuide(), provideHumidityTile(), provideChangedFigures()],
};
