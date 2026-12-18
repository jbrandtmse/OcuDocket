import { provideBrowserGlobalErrorListeners, provideZonelessChangeDetection } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import { area as otherViews } from '../../other-views/area';
import { VIEW_ENTRIES } from '../../other-views/entries';
import { withHome } from '../../shell/app.routes';
import { Frame } from '../../shell/frame';
import { HOME_SLOTS } from '../../shell/home.component';
import { RootComponent } from '../../shell/root.component';
import { ScrollKeeper } from '../../shell/scroll-keeper';
import { entriesOf, routesOf, slotsOf } from '../../shell/area';
import { area } from '../area';
import { routes } from '../routes';

/**
 * Starts the real root component, in the test-only build, with the settings area's real route and the home view's "Other views" slot
 * holding the settings area's real entry, for the Chromium check of the settings view
 * (web/components/settings.spec.ts); the page's API is the spec's stub. `window.ocuGuide(on)` sets the guide's state and
 * `window.ocuPlaced()` settles when the page has been put where the latest navigation belongs.
 */
export function bootstrapSettingsHarness(): void {
  bootstrapApplication(RootComponent, {
    providers: [
      provideZonelessChangeDetection(),
      provideBrowserGlobalErrorListeners(),
      provideRouter(withHome(routesOf(area, routes)), withHashLocation(), withDisabledInitialNavigation()),
      { provide: HOME_SLOTS, useValue: slotsOf('other-views', otherViews) },
      { provide: VIEW_ENTRIES, useValue: entriesOf('settings', area) },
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
