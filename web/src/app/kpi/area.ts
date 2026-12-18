import { AreaInfo, HOME_SLOT_ORDER } from '../shell/area';

/** The KPI area: the warehouse KPIs as tiles in the home view's KPI slot, while the status lists the `kpis` feature. */
export const area: AreaInfo = {
  feature: 'kpis',
  slot: { order: HOME_SLOT_ORDER.kpis, component: () => import('./kpi-grid.component').then((m) => m.KpiGridComponent) },
};
