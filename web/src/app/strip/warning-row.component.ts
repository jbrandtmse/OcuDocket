import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import { Warning } from '../../generated/api';
import { strings } from '../../generated/strings';
import { AssumptionNoteComponent } from '../shell/assumption-note.component';
import { ClockTimeComponent } from '../shell/clock-time.component';
import { StatusPillComponent } from '../shell/status-pill.component';
import { fill, TextPipe } from '../shell/text.pipe';

/**
 * One warning of the strip: no control, no chevron. The kind column stacks the "Warning" pill, the "recorded" pill of a warning from
 * the recorded sample and the "Failed" pill of a warning that failed. The served title is the row's one line, and under it stand, in
 * this order: the sentence of a failed warning, "Starts" over the time of the first fact that carries one, the soft goods block when
 * the answer has it, and the source field (a muted "Recorded sample" line and "Recorded", or "Weather source") over the data's time.
 * The assumption note stands in the note column. Every time goes through the shell's clock helper, and no relative word is drawn.
 *
 * A recorded warning ends with one sentence that says it is a sample and not a storm ahead. It is the same in every state: it names
 * nothing the live forecast holds, so the row makes no call of its own. A live warning has no sentence.
 */
@Component({
  selector: 'ocu-warning-row',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [AssumptionNoteComponent, ClockTimeComponent, StatusPillComponent, TextPipe],
  templateUrl: './warning-row.component.html',
  styleUrl: './warning-row.component.css',
})
export class WarningRowComponent {
  readonly warning = input.required<Warning>();

  protected readonly failed = computed(() => this.warning().state === 'failed');
  protected readonly recorded = computed(() => this.warning().source === 'recorded-sample');
  /** The time of the first fact that carries one, chosen by structure and never by name. */
  protected readonly starts = computed(() => this.warning().facts.find((fact) => fact.at !== undefined)?.at ?? null);
  /** The soft goods groups joined into one line through the catalog pattern, each group's words as served. */
  protected readonly groups = computed(() =>
    (this.warning().softGoods?.groups ?? []).map((group) => fill(strings['strip.soft-goods.group'], { name: group.name, units: group.units.text, value: group.value.text })).join(' '),
  );
}
