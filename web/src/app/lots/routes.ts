import type { Routes } from '@angular/router';

import { taskCheckRoute } from '../task-check/task-check-route';

/** Task check 2, which exists only while the guide is on. */
export const routes: Routes = [
  taskCheckRoute({
    path: 'next-expiring-lot',
    loadComponent: () => import('./next-expiring-check.component').then((m) => m.NextExpiringCheckComponent),
  }),
];
