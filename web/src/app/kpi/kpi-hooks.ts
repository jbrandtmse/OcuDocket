import { InjectionToken, Signal, Type, signal } from '@angular/core';

/**
 * The ids of the KPIs whose figure a person's own action moved. A tile whose id is in the set shows the changed look. The default
 * set is empty and never changes; the story that records changed figures provides its own signal. The highlight fades once each
 * time a tile starts to show the changed look: when its id enters the set, or when the tile is drawn again while its id is in it.
 * To show it again for an id already there, the provider takes the id out and puts it back in a later change detection pass. The
 * pill stays while the id is in the set.
 */
export const KPI_CHANGED = new InjectionToken<Signal<ReadonlySet<string>>>('KPI_CHANGED', {
  providedIn: 'root',
  factory: () => signal<ReadonlySet<string>>(new Set()).asReadonly(),
});

/**
 * A component for the tile of a KPI id, shown in the tile under its muted line; it has the input `kpi`, the tile's KPI. The default
 * map is empty.
 */
export const KPI_TILE_PARTS = new InjectionToken<ReadonlyMap<string, Type<unknown>>>('KPI_TILE_PARTS', {
  providedIn: 'root',
  factory: () => new Map<string, Type<unknown>>(),
});

/** What a tile shows in place of its figure line and rows: a component, and whether the tile takes a whole row of the grid. */
export interface KpiTileBody {
  readonly component: Type<unknown>;
  readonly fullRow: boolean;
}

/**
 * A body for the tile of a KPI id: a component shown in place of the tile's figure line and rows (the tile's name, setting, part and
 * Definition stay); it has the input `kpi`, the tile's KPI. `fullRow` makes the tile start its own row and span all three columns.
 * The default map is empty.
 */
export const KPI_TILE_BODIES = new InjectionToken<ReadonlyMap<string, KpiTileBody>>('KPI_TILE_BODIES', {
  providedIn: 'root',
  factory: () => new Map<string, KpiTileBody>(),
});
