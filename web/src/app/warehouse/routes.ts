import type { Routes } from '@angular/router';

import { taskCheckRoute } from '../task-check/task-check-route';

/** Task check 4, which exists only while the guide is on. */
export const routes: Routes = [
  taskCheckRoute({
    path: 'warehouse-dashboard',
    loadComponent: () => import('./warehouse-check.component').then((m) => m.WarehouseCheckComponent),
  }),
];
