import { ChangeDetectionStrategy, Component, TemplateRef, effect, inject, input, untracked } from '@angular/core';

import type { TaskCheck } from '../../generated/api';
import type { StringKey } from '../../generated/strings';
import { taskCheckLoaded } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { TextPipe } from '../shell/text.pipe';
import { ViewComponent } from '../shell/view.component';
import { versionedLoad } from '../shell/versioned-load';
import { checkSummary } from './check-summary';
import { RowUnder, TaskCheckTableComponent } from './task-check-table.component';
import { StatusComponent } from '../shell/status.component';

/**
 * A task check's view: the back link and the title, the one line that says what the check asks, then the check's table. The table
 * loads when the view opens and again whenever the frame's state version moves, and only then; its rows stay in place while it does.
 * Only the first load shows the progress line, and a failed load shows the failure notice, whose "Try again" loads this check alone.
 * Content marked `ocu-task-above` stands between the line and the table; any other content stands after the table. Each answer that
 * loads is reported to the guide as the event of its task, with the check's summary; a failed load reports nothing.
 */
@Component({
  selector: 'ocu-task-check',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [FailureNoticeComponent, ProgressLineComponent, StatusComponent, TaskCheckTableComponent, TextPipe, ViewComponent],
  templateUrl: './task-check.component.html',
  styleUrl: './task-check.component.css',
})
export class TaskCheckComponent {
  /** The catalog keys of the title, of the line under it and of the table's first column heading. */
  readonly title = input.required<StringKey>();
  readonly asks = input.required<StringKey>();
  readonly heading = input.required<StringKey>();
  /** The catalog key of the third column's heading, passed to the table; "Now" without it. */
  readonly figureHeading = input<StringKey>('checks.table.now');
  /** Reads the check; a rejection is a failed load. */
  readonly load = input.required<() => Promise<TaskCheck>>();
  /** True when the host shows its own sentence for a compared check with no rows, passed to the table. */
  readonly ownNoData = input(false);
  /** A template for the end of each row, passed to the table; without it the rows are as they were. */
  readonly under = input<TemplateRef<RowUnder>>();

  private readonly loaded = versionedLoad(() => this.load()());
  protected readonly state = this.loaded.state;
  protected readonly check = this.loaded.value;
  protected readonly reload = this.loaded.reload;

  constructor() {
    const guide = inject(Guide);
    effect(() => {
      const check = this.check();
      if (this.state() === 'ready' && check !== undefined) untracked(() => guide.report(taskCheckLoaded(check.task), checkSummary(check)));
    });
  }
}
