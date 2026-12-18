import type { Routes } from '@angular/router';

import { taskCheckRoute } from '../task-check/task-check-route';

/** Task check 3, which exists only while the guide is on. */
export const routes: Routes = [
  taskCheckRoute({
    path: 'humidity-alerts',
    loadComponent: () => import('./humidity-check.component').then((m) => m.HumidityCheckComponent),
  }),
];
