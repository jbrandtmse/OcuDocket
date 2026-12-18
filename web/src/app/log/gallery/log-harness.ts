import { provideBrowserGlobalErrorListeners, provideZonelessChangeDetection } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import { area as otherViews } from '../../other-views/area';
import { VIEW_ENTRIES } from '../../other-views/entries';
import { withHome } from '../../shell/app.routes';
import { entriesOf, routesOf, slotsOf } from '../../shell/area';
import { Frame } from '../../shell/frame';
import { HOME_SLOTS } from '../../shell/home.component';
import { RootComponent } from '../../shell/root.component';
import { ScrollKeeper } from '../../shell/scroll-keeper';
import { area } from '../area';
import { routes } from '../routes';

/**
 * Starts the real root component, in the test-only build, with the log area's real routes (`#/log` and `#/log/decisions/<uid>`) and
 * one more, `#/log/pack-list-wide`, which holds an open pack list in a container of 64 rem, for the Chromium check of the pack list
 * (web/components/pack-list.spec.ts); the page's API is the spec's stub. `window.ocuGuide(on)` sets the guide's state and
 * `window.ocuPlaced()` settles when the page has been put where the latest navigation belongs.
 */
export function bootstrapLogHarness(): void {
  const wide = {
    path: 'log/pack-list-wide',
    loadComponent: () => import('./pack-list-wide-host.component').then((m) => m.PackListWideHostComponent),
  };
  bootstrapApplication(RootComponent, {
    providers: [
      provideZonelessChangeDetection(),
      provideBrowserGlobalErrorListeners(),
      provideRouter(withHome(routesOf(area, [...routes, wide])), withHashLocation(), withDisabledInitialNavigation()),
      { provide: HOME_SLOTS, useValue: slotsOf('other-views', otherViews) },
      { provide: VIEW_ENTRIES, useValue: entriesOf('log', area) },
    ],
  })
    .then((app) => {
      Object.assign(window, {
        ocuPlaced: () => app.injector.get(ScrollKeeper).whenPlaced(),
        ocuGuide: (on: boolean) => app.injector.get(Frame).guideOn.set(on),
      });
    })
    .catch((error: unknown) => {
      console.error(error);
    });
}
