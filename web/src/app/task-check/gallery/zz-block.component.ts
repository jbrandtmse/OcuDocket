import { ChangeDetectionStrategy, Component } from '@angular/core';

import { TextPipe } from '../../shell/text.pipe';

/** A plain block in the home view's KPI place, so that the ways and the entries have something above them. */
@Component({
  selector: 'ocu-task-harness-block',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './zz-block.component.html',
  styleUrl: './zz-block.component.css',
})
export class ZzBlockComponent {}
