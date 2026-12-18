import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';

import { Kpi } from '../../generated/api';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ShellApi } from '../shell/shell-api';
import { TextPipe } from '../shell/text.pipe';
import { versionedLoad } from '../shell/versioned-load';
import { gridSpans } from './grid-spans';
import { KPI_CHANGED, KPI_TILE_BODIES, KPI_TILE_PARTS } from './kpi-hooks';
import { KpiTileComponent } from './kpi-tile.component';
import { StatusComponent } from '../shell/status.component';

/**
 * The home view's KPI slot: the heading and one grid of tiles, exactly the KPIs that the API answers, in its order. It loads while
 * the frame's state version moves, and only then; the tiles stay in place while it does. Until the first answer a progress line
 * stands where the grid will be, and a failed load shows the failure notice instead. An answer with no KPI renders nothing.
 */
@Component({
  selector: 'ocu-kpi-grid',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [FailureNoticeComponent, KpiTileComponent, ProgressLineComponent, StatusComponent, TextPipe],
  templateUrl: './kpi-grid.component.html',
  styleUrl: './kpi-grid.component.css',
})
export class KpiGridComponent {
  private readonly api = inject(ShellApi);
  protected readonly changed = inject(KPI_CHANGED);
  protected readonly parts = inject(KPI_TILE_PARTS);
  protected readonly bodies = inject(KPI_TILE_BODIES);

  private readonly loaded = versionedLoad(async () => (await this.api.listKpis()).data);
  protected readonly state = this.loaded.state;
  protected readonly kpis = computed<readonly Kpi[]>(() => this.loaded.value() ?? []);
  protected readonly spans = computed(() =>
    gridSpans(
      this.kpis().map((kpi) => kpi.rows !== undefined),
      this.kpis().map((kpi) => this.bodies.get(kpi.id)?.fullRow === true),
    ),
  );

  /** The failure notice's "Try again": the one call, then the grid. */
  protected readonly reload = this.loaded.reload;
}
