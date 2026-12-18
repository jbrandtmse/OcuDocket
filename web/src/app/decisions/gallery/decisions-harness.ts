import { Signal, provideBrowserGlobalErrorListeners, provideZonelessChangeDetection, signal } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import { area as decisionCount } from '../../decision-count/area';
import { GUIDE_EVENT } from '../../guide/events';
import { provideGuide } from '../../guide/provide-guide';
import { GUIDE_STEPS, GuideLive, StripStep } from '../../guide/steps';
import { provideChangedFigures } from '../../shell/app.config';
import { withHome } from '../../shell/app.routes';
import { AreaRoute, HomeSlot, routesOf, slotsOf } from '../../shell/area';
import { Frame } from '../../shell/frame';
import { HOME_SLOTS } from '../../shell/home.component';
import { NEXT_STEP_UID } from '../../shell/next-step';
import { RootComponent } from '../../shell/root.component';
import { ScrollKeeper } from '../../shell/scroll-keeper';
import { testTaskSteps } from '../../task-check/gallery/task-harness';
import { area as stripArea } from '../../strip/area';
import { area as decisionList } from '../area';
import { routes as decisionRoutes } from '../routes';

/** The decision that step 1's "Next" line names, and that the marker names when a spec sets it. */
export const NEXT_TITLE = 'Stop buying parts that are already covered';

const routes: AreaRoute[] = routesOf(decisionList, decisionRoutes);

const slots: HomeSlot[] = [...slotsOf('decision-count', decisionCount), ...slotsOf('decisions', decisionList), ...slotsOf('strip', stripArea)];

/** Step 1's "Next" line: an existing key that takes the title as its parameter, so that the line is as long as the title and wraps to two lines at 1024. */
function namesTheNextDecision(): Signal<GuideLive | null> {
  return signal<GuideLive | null>({ next: { key: 'shell.header.as-of', params: { date: NEXT_TITLE } } }).asReadonly();
}

/**
 * The four steps of Part 1, so that the strip has both parts and is 271 px at step 1. Step 1's "Next" line names the decision the
 * list marks. The steps are the test strip's, and nothing in the harness completes them.
 */
const partOne: StripStep[] = [
  { id: 'zz-decisions-1', feature: 'status', folder: 'zz-decisions', number: 1, label: 'shell.header.home', next: 'shell.sign-in.demo-line', event: GUIDE_EVENT.decisionOpen, live: namesTheNextDecision },
  { id: 'zz-decisions-2', feature: 'status', folder: 'zz-decisions', number: 2, label: 'shell.view.home', next: 'shell.sign-in.ended-action', event: GUIDE_EVENT.approvePressed },
  { id: 'zz-decisions-3', feature: 'status', folder: 'zz-decisions', number: 3, label: 'shell.banner.stopped-lead', next: 'shell.failure.message', event: GUIDE_EVENT.approveApplied },
  { id: 'zz-decisions-4', feature: 'status', folder: 'zz-decisions', number: 4, label: 'shell.failure.open-log', next: 'shell.frame.skip', event: GUIDE_EVENT.logOpen },
];

/**
 * Starts the real root component, in the test-only build, with the decision count, the decision list and the strip in the home view's
 * three slots (the strip shows only while a spec's status lists `strip`) and the guide with test steps, for the Chromium check of the list (web/components/decision-list.spec.ts, and on a stack
 * web/browser/decision-list.spec.ts, of the opened decision in web/components/decision-detail.spec.ts, and of the strip in web/components/strip.spec.ts); the page's API is the spec's
 * stub or a stack. The real route of the decisions area stands at `/decisions/<uid>`. `window.ocuNextStep(uid)` sets the uid that the "Next step" marker names, `window.ocuGuide(on)` sets the guide's state and
 * `window.ocuPlaced()` settles when the page has been put where the latest navigation belongs.
 */
export function bootstrapDecisionsHarness(): void {
  bootstrapApplication(RootComponent, {
    providers: [
      provideZonelessChangeDetection(),
      provideBrowserGlobalErrorListeners(),
      provideRouter(withHome(routes), withHashLocation(), withDisabledInitialNavigation()),
      provideGuide(),
      provideChangedFigures(),
      { provide: HOME_SLOTS, useValue: slots },
      { provide: GUIDE_STEPS, useValue: [...partOne, ...testTaskSteps] },
    ],
  })
    .then((app) => {
      Object.assign(window, {
        ocuPlaced: () => app.injector.get(ScrollKeeper).whenPlaced(),
        ocuGuide: (on: boolean) => app.injector.get(Frame).guideOn.set(on),
        ocuNextStep: (uid: string | null) => app.injector.get(NEXT_STEP_UID).set(uid),
      });
    })
    .catch((error: unknown) => {
      console.error(error);
    });
}
