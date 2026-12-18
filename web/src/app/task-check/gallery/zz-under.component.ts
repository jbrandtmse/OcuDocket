import { ChangeDetectionStrategy, Component } from '@angular/core';

import { TextPipe } from '../../shell/text.pipe';

/** A test `under` line for a new-tab entry: one muted line in the entry's cell. */
@Component({
  selector: 'ocu-task-harness-under',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './zz-under.component.html',
  styleUrl: './zz-under.component.css',
})
export class ZzUnderComponent {}
