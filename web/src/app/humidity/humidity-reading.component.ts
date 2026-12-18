import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import type { Humidity } from '../../generated/api';
import { ClockTimeComponent } from '../shell/clock-time.component';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';

/** The three states of the humidity readout: the weather source's reading, the same reading gone stale, and no reading from the source. */
export type HumidityTileState = 'live' | 'stale' | 'no-live';

/** The state the readout shows for an answer. A stale mark with no live reading is no live reading. */
export function stateOf(data: Humidity): HumidityTileState {
  if (data.live === null) return 'no-live';
  return data.stale ? 'stale' : 'live';
}

/**
 * The weather source's reading in the words of the humidity tile, for the two states that have one. Live: the figure with "now", the
 * forecast peak with its hour, and the time of the source's data under "Weather data from". Stale: the last reading with a warning pill and the time of its
 * data, with no "now" and no peak. It shows nothing for an answer with no live reading, so each place that holds it says what stands
 * there then. Every figure and every time is the API's, every sentence a catalog's.
 */
@Component({
  selector: 'ocu-humidity-reading',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ClockTimeComponent, StatusPillComponent, TextPipe],
  templateUrl: './humidity-reading.component.html',
  styleUrls: ['./humidity-lines.css', './humidity-reading.component.css'],
})
export class HumidityReadingComponent {
  /** The humidity call's answer. */
  readonly humidity = input.required<Humidity>();

  protected readonly state = computed(() => stateOf(this.humidity()));
}
