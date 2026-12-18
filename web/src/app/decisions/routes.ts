import type { Routes } from '@angular/router';

/** The opened decision: `#/decisions/<uid>`, reached while the status lists the `decisions` feature. */
export const routes: Routes = [
  {
    path: 'decisions/:uid',
    loadComponent: () => import('./decision-view.component').then((m) => m.DecisionViewComponent),
  },
];
