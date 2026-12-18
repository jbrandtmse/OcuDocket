import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import { StringKey } from '../../generated/strings';
import { formatInstant } from './clock-time';
import { TextPipe } from './text.pipe';

/**
 * A clock time as a field of its own: the label on one line and the date, time and zone on the next, in the browser's zone.
 * `startsFresh` shows the time and the zone alone. An instant that is not ISO 8601 UTC renders nothing.
 */
@Component({
  selector: 'ocu-clock-time',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './clock-time.component.html',
  styleUrl: './clock-time.component.css',
})
export class ClockTimeComponent {
  readonly label = input.required<StringKey>();
  readonly instant = input.required<string>();
  readonly startsFresh = input(false);

  protected readonly value = computed(() => formatInstant(this.instant(), this.startsFresh() ? 'time' : 'date-time'));
}
