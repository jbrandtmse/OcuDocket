import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';

import type { Humidity, HumidityTaskCheck, TaskCheck, Warning } from '../../generated/api';
import { type StringKey } from '../../generated/strings';
import { ClockTimeComponent } from '../shell/clock-time.component';
import { Frame } from '../shell/frame';
import { ShellApi } from '../shell/shell-api';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { TaskCheckComponent } from '../task-check/task-check.component';
import { HumidityReadingComponent } from './humidity-reading.component';

/** What a load read: task 3's answer and the humidity call's answer, which has the times and the reading's words. */
interface Loaded {
  readonly task: HumidityTaskCheck;
  readonly humidity: Humidity;
}

const SOURCE_RECORDED = 'recorded-sample';

/** Whether a warning is listed: open or confirmed. */
const listed = (warning: Warning): boolean => warning.state === 'open' || warning.state === 'confirmed';

/**
 * The recorded sample's storm warning as the area lists it: the first listed one, else a failed one, else none. The rows of the check
 * come from the first listed one only.
 */
export function recordedWarning(warnings: readonly Warning[]): Warning | null {
  const recorded = warnings.filter((warning) => warning.source === SOURCE_RECORDED);
  return recorded.find(listed) ?? recorded.find((warning) => warning.state === 'failed') ?? null;
}

/**
 * Task check 3: what the contest asks and the rows of the recorded storm warning (when it starts, how long it lasts and its highest
 * humidity), the README's answer beside the recorded answer, under the heading "Recorded", with the API's mark. Above the rows stand the "recorded" pill, the source's
 * name and the time the sample was recorded; under them the rule that raised the warning, the time it was raised, the link to
 * "To do and watch" when the strip is among the features, and the latest live reading in the tile's words, or that the source has
 * not answered (or, when the humidity call says `liveOff`, that the live feed is switched off), or that its forecast holds no humid period. When the check lists no row (no recorded warning is listed), a muted
 * sentence above the table says so; under a failed warning's sentence a second one gives the next step, a reset, only when the
 * instance has a saved copy (the frame's `savedCopy`: an IPM install has none, so it has no reset). The task check and the humidity
 * call are read together: a failure of either is a failed load, and the guide hears `task-check-loaded-3`, with the check's summary, only after both have answered.
 */
@Component({
  selector: 'ocu-humidity-check',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ClockTimeComponent, HumidityReadingComponent, RouterLink, StatusPillComponent, TaskCheckComponent, TextPipe],
  templateUrl: './humidity-check.component.html',
  styleUrl: './humidity-check.component.css',
})
export class HumidityCheckComponent {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);

  protected readonly title: StringKey = 'humidity.task.title';
  protected readonly asks: StringKey = 'humidity.task.asks';
  protected readonly heading: StringKey = 'humidity.task.heading';
  protected readonly loaded = signal<Loaded | null>(null);
  protected readonly warning = computed(() => {
    const loaded = this.loaded();
    return loaded === null ? null : recordedWarning(loaded.humidity.warnings);
  });
  protected readonly failed = computed(() => this.warning()?.state === 'failed');
  /** True once a load has answered and the check lists no row: no recorded warning is listed, whether none exists or one failed. */
  protected readonly noneListed = computed(() => this.loaded()?.task.check.rows.length === 0);
  /** True when the instance has a saved copy, so a reset exists. */
  protected readonly savedCopy = computed(() => this.frame.savedCopy());
  protected readonly withStrip = computed(() => this.frame.features().includes('strip'));
  /**
   * True when the weather source has a reading and holds no live storm warning in any state the call counts: open or confirmed,
   * listed or not yet listed, or failed (the call's `liveWarning`; the warnings it serves leave the not yet listed one out).
   */
  protected readonly noPeriod = computed(() => {
    const loaded = this.loaded();
    return loaded !== null && loaded.humidity.live !== null && loaded.humidity.liveWarning !== true;
  });

  private requests = 0;

  /**
   * Reads task 3's check and the humidity call together. The parts above and under the rows show once a load has answered and go
   * again when a load fails; a load that a later one has overtaken changes neither.
   */
  protected readonly load = async (): Promise<TaskCheck> => {
    const request = (this.requests += 1);
    try {
      const [task, humidity] = await Promise.all([this.api.getHumidityTaskCheck(), this.api.getHumidity()]);
      if (request === this.requests) this.loaded.set({ task: task.data, humidity: humidity.data });
      return task.data.check;
    } catch (failure) {
      if (request === this.requests) this.loaded.set(null);
      throw failure;
    }
  };
}
