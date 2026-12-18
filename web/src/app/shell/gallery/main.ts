import { bootstrapApplication } from '@angular/platform-browser';
import { provideBrowserGlobalErrorListeners, provideZonelessChangeDetection } from '@angular/core';
import { provideRouter, withHashLocation } from '@angular/router';

import { bootstrapDecisionsHarness } from '../../decisions/gallery/decisions-harness';
import { bootstrapFeedsHarness } from '../../feeds/gallery/feeds-harness';
import { bootstrapGuideHarness } from '../../guide/gallery/guide-harness';
import { bootstrapKpiHarness } from '../../kpi/gallery/kpi-harness';
import { bootstrapLogHarness } from '../../log/gallery/log-harness';
import { bootstrapSettingsHarness } from '../../settings/gallery/settings-harness';
import { bootstrapTaskHarness } from '../../task-check/gallery/task-harness';
import { bootstrapFrameHarness } from './frame/frame-harness';
import { GalleryComponent } from './gallery.component';

// The test-only entry of the gallery build (angular.json, configuration "gallery"). The production entry is src/main.ts and never
// imports anything from this folder. The address `?frame` starts the real root component on a test area (the frame harness) and
// `?kpi` starts it on the KPI area (the KPI harness) and `?task` on the two home areas of the task checks with a test task area (the
// task harness) and `?guide` on the guide with test steps (the guide harness) and `?decisions` on the decision count and the decision list with
// the guide (the decisions harness) and `?feeds` on the health view with the home view's "Other views" entries (the feeds harness) and `?settings` on the settings view (the settings harness) and `?log` on the decision log with a wide test host for the pack list (the log harness); the tab remembers the choice, because the router's
// first navigation drops the query from the address. Any other tab shows the shared components.
const HARNESS_KEY = 'ocudocket.harness';

type Harness = 'frame' | 'kpi' | 'task' | 'guide' | 'decisions' | 'feeds' | 'settings' | 'log';

function harnessRequested(): Harness | null {
  const asked: Harness | null = location.search === '?frame' ? 'frame' : location.search === '?kpi' ? 'kpi' : location.search === '?task' ? 'task' : location.search === '?guide' ? 'guide' : location.search === '?decisions' ? 'decisions' : location.search === '?feeds' ? 'feeds' : location.search === '?settings' ? 'settings' : location.search === '?log' ? 'log' : null;
  try {
    if (asked !== null) sessionStorage.setItem(HARNESS_KEY, asked);
    const kept = sessionStorage.getItem(HARNESS_KEY);
    return kept === 'frame' || kept === 'kpi' || kept === 'task' || kept === 'guide' || kept === 'decisions' || kept === 'feeds' || kept === 'settings' || kept === 'log' ? kept : null;
  } catch {
    return asked;
  }
}

const harness = harnessRequested();

if (harness === 'frame') {
  bootstrapFrameHarness();
} else if (harness === 'kpi') {
  bootstrapKpiHarness();
} else if (harness === 'task') {
  bootstrapTaskHarness();
} else if (harness === 'guide') {
  bootstrapGuideHarness();
} else if (harness === 'decisions') {
  bootstrapDecisionsHarness();
} else if (harness === 'feeds') {
  bootstrapFeedsHarness();
} else if (harness === 'settings') {
  bootstrapSettingsHarness();
} else if (harness === 'log') {
  bootstrapLogHarness();
} else {
  document.body.append(document.createElement('ocu-gallery'));

  bootstrapApplication(GalleryComponent, {
    providers: [provideZonelessChangeDetection(), provideBrowserGlobalErrorListeners(), provideRouter([], withHashLocation())],
  }).catch((error: unknown) => {
    console.error(error);
  });
}
