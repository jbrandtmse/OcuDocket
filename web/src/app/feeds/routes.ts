import type { Routes } from '@angular/router';

/** The health view of the weather feed: `#/feeds`, reached while the status lists the `feeds` feature. */
export const routes: Routes = [
  {
    path: 'feeds',
    loadComponent: () => import('./health-view.component').then((m) => m.HealthViewComponent),
  },
];
