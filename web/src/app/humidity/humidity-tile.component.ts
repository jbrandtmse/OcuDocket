import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';

import { Kpi } from '../../generated/api';
import { ClockTimeComponent } from '../shell/clock-time.component';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ShellApi } from '../shell/shell-api';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { versionedLoad } from '../shell/versioned-load';
import { HumidityReadingComponent, type HumidityTileState, stateOf } from './humidity-reading.component';
import { StatusComponent } from '../shell/status.component';

export { stateOf, type HumidityTileState };

/**
 * The body of the humidity KPI's tile, in place of its figure line: it reads the humidity call (again whenever the frame's state
 * version moves) and shows one of three states. Live and stale are the weather source's reading in the readout's words
 * (ocu-humidity-reading): the figure with "now", the forecast peak and the time of its data, or the last reading with a warning pill. No live
 * reading: the sentence that the source has not answered (or, when the answer says `liveOff`, that the live feed is switched off: the
 * install recorded an empty weather source), and, when the recorded sample has a reading, its figure with a neutral
 * pill and its data time, the time it was recorded, under "Weather data from". Every figure and every time is the API's, every sentence a catalog's; a failed load shows the
 * failure notice. `kpi` is the tile's KPI, which the tile gives every body.
 */
@Component({
  selector: 'ocu-humidity-tile',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ClockTimeComponent, FailureNoticeComponent, HumidityReadingComponent, ProgressLineComponent, StatusComponent, StatusPillComponent, TextPipe],
  templateUrl: './humidity-tile.component.html',
  styleUrls: ['./humidity-lines.css', './humidity-tile.component.css'],
})
export class HumidityTileComponent {
  readonly kpi = input<Kpi>();

  private readonly api = inject(ShellApi);
  private readonly loaded = versionedLoad(async () => (await this.api.getHumidity()).data);
  protected readonly load = this.loaded.state;
  protected readonly data = this.loaded.value;
  protected readonly state = computed<HumidityTileState | null>(() => {
    const data = this.data();
    return data === undefined ? null : stateOf(data);
  });

  /** The failure notice's "Try again": the one call, then the tile. */
  protected readonly reload = this.loaded.reload;
}
