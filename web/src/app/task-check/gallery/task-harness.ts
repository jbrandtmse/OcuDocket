import { provideBrowserGlobalErrorListeners, provideZonelessChangeDetection } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { provideRouter, withDisabledInitialNavigation, withHashLocation } from '@angular/router';

import type { StringKey } from '../../../generated/strings';
import { taskCheckLoaded } from '../../guide/events';
import { GUIDE_STEPS } from '../../guide/steps';
import { VIEW_ENTRIES } from '../../other-views/entries';
import { withHome } from '../../shell/app.routes';
import { AreaRoute, AreaViewEntry, AreaGuideStep, HOME_SLOT_ORDER, HomeSlot, VIEW_ENTRY_ORDER, slotsOf } from '../../shell/area';
import { Frame } from '../../shell/frame';
import { HOME_SLOTS } from '../../shell/home.component';
import { RootComponent } from '../../shell/root.component';
import { ScrollKeeper } from '../../shell/scroll-keeper';
import { area as otherViews } from '../../other-views/area';
import { area as taskCheck } from '../area';
import { taskCheckRoute } from '../task-check-route';
import { ZzBlockComponent } from './zz-block.component';
import { ZzTaskComponent } from './zz-task.component';
import { ZzUnderComponent } from './zz-under.component';

/** One test task: its place in the route, the feature its area would carry, the catalog keys it reads, and its reader. */
export interface TestTask {
  readonly number: number;
  readonly task: number;
  readonly feature: string;
  readonly path: string;
  readonly label: StringKey;
  /** The "Next" line while the task's step is current: an existing key of 34 to 45 characters, so the line stays on one line. */
  readonly next: StringKey;
  readonly asks: StringKey;
  readonly heading: StringKey;
  readonly loader: string;
}

/** The four test tasks, which the guide harness reuses. */
export const TEST_TASKS: readonly TestTask[] = [
  { number: 5, task: 901, feature: 'kpis', path: 'zz-task/901', label: 'kpis.definition.counted', next: 'common.error.unknown-part', asks: 'kpis.grid.heading', heading: 'shell.header.starts-fresh', loader: 'kpi-901' },
  { number: 6, task: 902, feature: 'kpis', path: 'zz-task/902', label: 'kpis.definition.against', next: 'common.error.not-built', asks: 'kpis.grid.heading', heading: 'shell.header.starts-fresh', loader: 'kpi-902' },
  { number: 7, task: 2, feature: 'lots/next-expiring', path: 'zz-task/lots', label: 'kpis.definition.left-out', next: 'common.error.internal', asks: 'kpis.grid.heading', heading: 'shell.header.starts-fresh', loader: 'lots' },
  { number: 8, task: 3, feature: 'humidity', path: 'zz-task/humidity', label: 'shell.header.not-due', next: 'shell.sign-in.refused-demo', asks: 'kpis.grid.heading', heading: 'shell.header.starts-fresh', loader: 'humidity' },
];

/** The routes of the four test tasks. */
export const testTaskRoutes: AreaRoute[] = TEST_TASKS.map((task) => ({
  ...taskCheckRoute({ path: task.path, component: ZzTaskComponent, data: { title: task.label, asks: task.asks, heading: task.heading, loader: task.loader } }),
  feature: task.feature,
}));

/** The guide steps of the four test tasks, 5 to 8: each completes when its check has loaded. */
export const testTaskSteps: AreaGuideStep[] = TEST_TASKS.map((task) => ({
  id: `zz-task-${task.task}`,
  feature: task.feature,
  folder: 'zz-task',
  number: task.number,
  label: task.label,
  next: task.next,
  event: taskCheckLoaded(task.task),
  opens: `/${task.path}`,
  task: task.task,
}));

const testSlots: HomeSlot[] = [
  { folder: 'zz-block', feature: 'status', order: HOME_SLOT_ORDER.kpis, component: () => Promise.resolve(ZzBlockComponent) },
  ...slotsOf('task-check', taskCheck),
  ...slotsOf('other-views', otherViews),
];

const testEntries: AreaViewEntry[] = [
  { folder: 'zz-new-tab', feature: 'status', order: VIEW_ENTRY_ORDER.dashboards, label: 'kpis.tile.changed', opens: { newTab: '/ocudocket/zz-new-tab' }, under: ZzUnderComponent },
  { folder: 'zz-route', feature: 'status', order: VIEW_ENTRY_ORDER.decisionLog, label: 'kpis.tile.definition', opens: { route: '/zz-task/901' } },
  { folder: 'zz-absent', feature: 'zz-never-listed', order: VIEW_ENTRY_ORDER.settings, label: 'shell.header.starts-fresh', opens: { route: '/zz-task/901' } },
];

/**
 * Starts the real root component, in the test-only build, with the two home areas of the task checks and a test task area, for the
 * Chromium check of the ways, the task-check view and "Other views" (web/components/task-check.spec.ts, and on a stack
 * web/browser/task-check.spec.ts); the page's API is the spec's stub or a stack. The test area holds four tasks (901 and 902 read
 * through `kpiTaskCheck`, one through the next-expiring call and one through the humidity call), a plain block in the KPI place and
 * three entries. `window.ocuGuide(on)` sets the guide's state and `window.ocuPlaced()` settles when the page has been put where the
 * latest navigation belongs. The harness provides no guide strip and no switch: the guide's service starts when the first task check
 * renders, and only from then does it keep the hidden flag and close an open check when the guide turns off.
 */
export function bootstrapTaskHarness(): void {
  bootstrapApplication(RootComponent, {
    providers: [
      provideZonelessChangeDetection(),
      provideBrowserGlobalErrorListeners(),
      provideRouter(withHome(testTaskRoutes), withHashLocation(), withDisabledInitialNavigation()),
      { provide: HOME_SLOTS, useValue: testSlots },
      { provide: GUIDE_STEPS, useValue: testTaskSteps },
      { provide: VIEW_ENTRIES, useValue: testEntries },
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
