import { provideBrowserGlobalErrorListeners, provideZonelessChangeDetection } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import { AreaRoute, HOME_SLOT_ORDER, HomeSlot } from '../../area';
import { withHome } from '../../app.routes';
import { FRAME_PARTS } from '../../frame';
import { HOME_SLOTS } from '../../home.component';
import { RootComponent } from '../../root.component';
import { ScrollKeeper } from '../../scroll-keeper';
import { GuideStripComponent, GuideSwitchComponent } from './guide-parts.component';
import { TallSlotComponent } from './tall-slot.component';
import { TestViewComponent } from './test-view.component';

const FEATURE = 'harness';

const testAreas: AreaRoute[] = [{ path: 'harness-view', feature: FEATURE, component: TestViewComponent }];

const testSlots: HomeSlot[] = [{ folder: 'harness-tall', feature: FEATURE, order: HOME_SLOT_ORDER.decisionList, component: () => Promise.resolve(TallSlotComponent) }];

/**
 * Starts the real root component in the gallery build, for the Chromium check of the frame (web/components/frame.spec.ts): the
 * routes and the home slot of a test area, and a test strip and switch in the frame's parts. The page's API is the spec's stub.
 * `window.ocuPlaced()` settles when the page has been put where the latest navigation belongs.
 */
export function bootstrapFrameHarness(): void {
  bootstrapApplication(RootComponent, {
    providers: [
      provideZonelessChangeDetection(),
      provideBrowserGlobalErrorListeners(),
      provideRouter(withHome(testAreas), withHashLocation(), withDisabledInitialNavigation()),
      { provide: HOME_SLOTS, useValue: testSlots },
      { provide: FRAME_PARTS, useValue: { guideSwitch: GuideSwitchComponent, guideStrip: GuideStripComponent } },
    ],
  })
    .then((app) => {
      Object.assign(window, { ocuPlaced: () => app.injector.get(ScrollKeeper).whenPlaced() });
    })
    .catch((error: unknown) => {
      console.error(error);
    });
}
