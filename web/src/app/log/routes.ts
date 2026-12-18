import type { Routes } from '@angular/router';

import { DECISION_ORIGIN, DecisionOrigin } from '../decisions/decision-origin';

/**
 * The decision log: `#/log`, and a settled decision opened from one of its entries: `#/log/decisions/<uid>`. Both are reached while
 * the status lists the `log` feature. The second is Epic 11's decision view with the log as its origin: its way back reads
 * "Decision log" and goes to `/log`, and only a settled answer is shown there, so a decision that is open again after a reset
 * leads home with banner 3.
 */
export const routes: Routes = [
  {
    path: 'log',
    loadComponent: () => import('./decision-log.component').then((m) => m.DecisionLogComponent),
  },
  {
    path: 'log/decisions/:uid',
    loadComponent: () => import('../decisions/decision-view.component').then((m) => m.DecisionViewComponent),
    data: { [DECISION_ORIGIN]: { back: { text: 'log.view.title', to: '/log' }, settledOnly: true } satisfies DecisionOrigin },
  },
];
