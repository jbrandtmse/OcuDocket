import { provideBrowserGlobalErrorListeners, provideZonelessChangeDetection } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import { area as kpi } from '../../kpi/area';
import { area as otherViews } from '../../other-views/area';
import { VIEW_ENTRIES } from '../../other-views/entries';
import { withHome } from '../../shell/app.routes';
import { AreaRoute, AreaViewEntry, HomeSlot, VIEW_ENTRY_ORDER, slotsOf } from '../../shell/area';
import { Frame } from '../../shell/frame';
import { HOME_SLOTS } from '../../shell/home.component';
import { RootComponent } from '../../shell/root.component';
import { ScrollKeeper } from '../../shell/scroll-keeper';
import { area as taskCheck } from '../../task-check/area';
import { testTaskRoutes, testTaskSteps } from '../../task-check/gallery/task-harness';
import { ZzUnderComponent } from '../../task-check/gallery/zz-under.component';
import { GUIDE_EVENT } from '../events';
import { provideGuide } from '../provide-guide';
import { GUIDE_STEPS, StripStep } from '../steps';
import { ZzGuideLogComponent } from './zz-guide-log.component';
import { ZzGuideViewComponent } from './zz-guide-view.component';

const routes: AreaRoute[] = [
  { path: 'zz-guide', component: ZzGuideViewComponent, feature: 'status' },
  { path: 'zz-guide/log', component: ZzGuideLogComponent, feature: 'status' },
  ...testTaskRoutes,
];

/**
 * The four test steps of Part 1, so that the strip has both parts. Step 1 completes on the first open of a decision, of a job's rows
 * or on a confirm, and its "Next" line is an existing key of about 70 characters, which takes two lines. Step 3's finish fills an
 * existing key's placeholder from the detail's title, and adds lines so that the finish paragraph takes four lines at 1024. Step 4
 * opens the test log view.
 */
const partOne: StripStep[] = [
  {
    id: 'zz-guide-1',
    feature: 'status',
    folder: 'zz-guide',
    number: 1,
    label: 'shell.header.home',
    next: 'shell.sign-in.demo-line',
    event: [GUIDE_EVENT.decisionOpen, GUIDE_EVENT.jobRowsOpen, GUIDE_EVENT.confirmPressed],
  },
  {
    id: 'zz-guide-2',
    feature: 'status',
    folder: 'zz-guide',
    number: 2,
    label: 'shell.view.home',
    next: 'shell.sign-in.ended-action',
    event: [GUIDE_EVENT.approvePressed, GUIDE_EVENT.confirmPressed],
  },
  {
    id: 'zz-guide-3',
    feature: 'status',
    folder: 'zz-guide',
    number: 3,
    label: 'shell.banner.stopped-lead',
    next: 'shell.failure.message',
    event: GUIDE_EVENT.approveApplied,
    finish: (record) => [
      { key: 'shell.header.as-of', params: { date: String(record.detail?.['title'] ?? '') } },
      { key: 'shell.banner.fresh' },
      { key: 'shell.banner.stopped' },
    ],
  },
  {
    id: 'zz-guide-4',
    feature: 'status',
    folder: 'zz-guide',
    number: 4,
    label: 'shell.failure.open-log',
    next: 'shell.frame.skip',
    event: GUIDE_EVENT.logOpen,
    opens: '/zz-guide/log',
  },
];

const slots: HomeSlot[] = [...slotsOf('kpi', kpi), ...slotsOf('task-check', taskCheck), ...slotsOf('other-views', otherViews)];

const entries: AreaViewEntry[] = [
  { folder: 'zz-new-tab', feature: 'status', order: VIEW_ENTRY_ORDER.dashboards, label: 'kpis.tile.changed', opens: { newTab: '/ocudocket/zz-new-tab' }, under: ZzUnderComponent },
];

/**
 * Starts the real root component, in the test-only build, with the guide: the KPI, task-check and "Other views" slots of the home
 * view, four test steps of Part 1 and the four test tasks of Part 2, a test view with one button for each guide event, and a test
 * log view that reports `logOpen` when it opens (web/components/guide.spec.ts, and on a stack web/browser/guide.spec.ts); the
 * page's API is the spec's stub or a stack. `window.ocuGuide(on)` sets the guide's state and `window.ocuPlaced()` settles when the
 * page has been put where the latest navigation belongs.
 */
export function bootstrapGuideHarness(): void {
  bootstrapApplication(RootComponent, {
    providers: [
      provideZonelessChangeDetection(),
      provideBrowserGlobalErrorListeners(),
      provideRouter(withHome(routes), withHashLocation(), withDisabledInitialNavigation()),
      provideGuide(),
      { provide: HOME_SLOTS, useValue: slots },
      { provide: GUIDE_STEPS, useValue: [...partOne, ...testTaskSteps] },
      { provide: VIEW_ENTRIES, useValue: entries },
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
