import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import { formatInstant } from './clock-time';
import { TextPipe } from './text.pipe';

/**
 * The online demo's line in the header: "Demo resets" over the clock time, with its zone and no date, of the instant given, or over
 * "10 minutes after a change" while nothing has changed. Text only: no icon, no timer, and nothing changes as the time nears.
 */
@Component({
  selector: 'ocu-demo-reset-info',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './demo-reset-info.component.html',
  styleUrls: ['./readout.css', './demo-reset-info.component.css'],
})
export class DemoResetInfoComponent {
  readonly startsFreshAt = input<string | null>(null);

  protected readonly time = computed(() => {
    const instant = this.startsFreshAt();
    return instant === null ? null : formatInstant(instant, 'time');
  });
}
