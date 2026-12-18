import type { Routes } from '@angular/router';

/** The settings view: `#/settings`, reached while the status lists the `settings` feature. */
export const routes: Routes = [
  {
    path: 'settings',
    loadComponent: () => import('./settings-panel.component').then((m) => m.SettingsPanelComponent),
  },
];
