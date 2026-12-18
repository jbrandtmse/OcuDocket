import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { Kpi } from '../../../generated/api';
import { ClockTimeComponent } from '../../shell/clock-time.component';

/** A test part for a KPI tile: a clock time as a field of its own, at a fixed instant. */
@Component({
  selector: 'ocu-kpi-harness-clock',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ClockTimeComponent],
  templateUrl: './clock-part.component.html',
})
export class ClockPartComponent {
  readonly kpi = input.required<Kpi>();
}
