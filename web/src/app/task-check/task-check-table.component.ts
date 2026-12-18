import { NgTemplateOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, TemplateRef, computed, inject, input } from '@angular/core';

import type { TaskCheck, TaskCheckRow, TaskValue } from '../../generated/api';
import type { StringKey } from '../../generated/strings';
import { formatInstant } from '../shell/clock-time';
import { Frame } from '../shell/frame';
import { PillTone, StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';

/** What a mark looks like: the pill's tone and check, its words and the sentence beside it, all from the `checks` catalog. */
interface MarkLook {
  readonly tone: PillTone;
  readonly check: boolean;
  readonly words: StringKey;
  readonly line: StringKey;
}

const MARKS: Readonly<Record<NonNullable<TaskCheckRow['mark']>, MarkLook>> = {
  matches: { tone: 'success', check: true, words: 'checks.mark.matches', line: 'checks.mark.matches-line' },
  changed: { tone: 'neutral', check: false, words: 'checks.mark.changed', line: 'checks.mark.changed-line' },
  differs: { tone: 'warning', check: false, words: 'checks.mark.differs', line: 'checks.mark.differs-line' },
};

/** What a row's `under` template receives: the row, as `$implicit`, and its place in the check. */
export interface RowUnder {
  readonly $implicit: TaskCheckRow;
  readonly index: number;
}

/**
 * One task check's table: when the API says nothing is compared, its one muted line, and when it compared and lists no row, one
 * muted no-data sentence (unless the host gives its own, `ownNoData`); then a container with a head row (the check's
 * own heading, "README" and the third column's heading, "Now" unless the caller gives another) and one row for each check. A row shows what is checked, the README's answer and the answer now, and,
 * when the API marked it, the mark's pill and sentence. The table compares nothing and works out no mark: it shows the API's figure
 * texts (an instant through the shell's one clock formatter) and the words of the API's `mark`; the `changed` mark has the words of an
 * install with no saved copy (an IPM install, which has no reset) when the frame says there is none. A caller's `under` template, when
 * given, stands in each row after the mark, or where the mark would stand; without it the rows are as they were.
 */
@Component({
  selector: 'ocu-task-check-table',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [NgTemplateOutlet, StatusPillComponent, TextPipe],
  templateUrl: './task-check-table.component.html',
  styleUrl: './task-check-table.component.css',
})
export class TaskCheckTableComponent {
  private readonly frame = inject(Frame);
  readonly check = input.required<TaskCheck>();
  /** The first column's heading: the catalog key of the name of what the table checks. */
  readonly heading = input.required<StringKey>();
  /** The third column's heading: the catalog key of the word for the figures the API gives as `now`; "Now" unless the caller gives another. */
  readonly figureHeading = input<StringKey>('checks.table.now');
  /** True when the host shows its own sentence for a compared check with no rows, so the table adds none. */
  readonly ownNoData = input(false);
  /** Content for the end of each row: a template that receives the row and its index. */
  readonly under = input<TemplateRef<RowUnder>>();

  /** The text of a value: a figure's own text, or an instant as the shell's formatter writes it (the API's text when it is no instant). */
  protected shown(value: TaskValue | undefined): string {
    if (value === undefined) return '';
    if (typeof value === 'string') return formatInstant(value, 'date-time') ?? value;
    return value.text;
  }

  /** True when the check compared, lists no row and the host gives no sentence of its own. */
  protected readonly noData = computed(() => this.check().compared && this.check().rows.length === 0 && !this.ownNoData());

  /** The README's answer of a row; the cell stays empty when nothing is compared. */
  protected expected(row: TaskCheckRow): string {
    return this.check().compared ? this.shown(row.expected) : '';
  }

  /** The mark's look, or null when nothing is compared or the API gave the row no mark. The changed mark names no reset where there is no saved copy. */
  protected look(row: TaskCheckRow): MarkLook | null {
    if (!this.check().compared || row.mark === undefined) return null;
    if (row.mark === 'changed' && !this.frame.savedCopy()) return { ...MARKS.changed, words: 'checks.mark.changed-no-reset' };
    return MARKS[row.mark];
  }
}
