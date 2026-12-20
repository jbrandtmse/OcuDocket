import { ChangeDetectionStrategy, Component, computed, inject, input, output, signal } from '@angular/core';

import { Decision, Rows } from '../../generated/api';
import type { StringKey } from '../../generated/strings';
import { AssumptionNoteComponent } from '../shell/assumption-note.component';
import { ClockTimeComponent } from '../shell/clock-time.component';
import { FigureRowsComponent } from '../shell/figure-rows.component';
import { Frame } from '../shell/frame';
import { IconComponent } from '../shell/icon.component';
import { ShareCountsComponent } from '../shell/share-counts.component';
import { ShellApi } from '../shell/shell-api';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { OptionBlockComponent, PressView } from './option-block.component';
import { orderedOptions } from './option-order';
import { weekRows } from './week-rows';

let nextGroup = 0;

/**
 * One decision as the API serves it, in whichever state it is in. The panel holds the money at risk and the deadline, the facts
 * with their assumption notes beside them (a share shows its two counts beside it) and, for an open decision, the line of the rows
 * link, which opens its rows in place, and the line of the week link when the decision carries a week table; last, in every state
 * and only when the decision carries the uid of the product's issue, the line that names that issue in the sentence for the state.
 * Then the options stand in one radio group, the recommended option first. The recommended option is selected to begin with, and a
 * choice is kept while the option is still served. An open decision shows Approve in the selected block while changes are not
 * stopped; a settled one shows who approved it, when, and the chosen option; a failed one shows its pill and its sentence. Both read
 * only, with no radios.
 * Every text is the API's as served; selecting calls nothing, and Approve only emits `approve` with the option's id. A caller that
 * presses passes the press that the decision carries (`press`: the option and what its block shows), whether a press is in flight
 * (`busy`) and the failure notice's "Try again" (`retry`); while a press is in flight or carried, no block holds Approve. A caller
 * that binds none of these, such as the read-only use of a settled decision, draws no press.
 */
@Component({
  selector: 'ocu-decision-detail',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [
    AssumptionNoteComponent,
    ClockTimeComponent,
    FigureRowsComponent,
    IconComponent,
    OptionBlockComponent,
    ShareCountsComponent,
    StatusPillComponent,
    TextPipe,
  ],
  templateUrl: './decision-detail.component.html',
  styleUrl: './decision-detail.component.css',
})
export class DecisionDetailComponent {
  readonly decision = input.required<Decision>();
  /** The press this decision carries: the option it was made on and what that option's block shows. */
  readonly press = input<{ readonly optionId: string; readonly view: PressView } | null>(null);
  /** True while a press anywhere is in flight. */
  readonly busy = input(false);
  /** The failure notice's "Try again": it reads the decision again and presses nothing. */
  readonly retry = input<() => unknown>(() => undefined);

  /** Approve was pressed in the block of the option whose id this is. */
  readonly approve = output<string>();

  private readonly frame = inject(Frame);
  private readonly api = inject(ShellApi);
  private readonly choice = signal<string | null>(null);

  protected readonly group = `ocu-options-${nextGroup++}`;
  protected readonly options = computed(() => orderedOptions(this.decision().options));
  protected readonly readOnly = computed(() => this.decision().state !== 'open');
  protected readonly approvable = computed(
    () =>
      this.decision().state === 'open' &&
      !this.frame.changesStopped() &&
      !this.busy() &&
      (this.press() === null || this.press()?.view.kind === 'no-answer-yet' || this.press()?.view.kind === 'no-outcome'),
  );
  protected readonly rows = computed(() => {
    const decision = this.decision();
    return decision.state === 'open' ? decision.rows : null;
  });
  protected readonly weeks = computed(() => {
    const decision = this.decision();
    return decision.state === 'open' ? (decision.weeks ?? null) : null;
  });
  protected readonly settled = computed(() => {
    const decision = this.decision();
    return decision.state === 'settled' ? decision : null;
  });
  protected readonly failed = computed(() => {
    const decision = this.decision();
    return decision.state === 'failed' ? decision : null;
  });
  /**
   * The line that names the product's issue behind the decision: the sentence for the decision's state (open, settled or failed) and
   * the issue's uid as served; null while the uid is not a non-empty string.
   */
  protected readonly issue = computed<{ readonly key: StringKey; readonly uid: string } | null>(() => {
    const decision = this.decision();
    const uid = decision.issueUid;
    if (typeof uid !== 'string' || uid === '') return null;
    return { key: `decision-detail.issue.${decision.state}`, uid };
  });
  protected readonly chosenName = computed(() => {
    const settled = this.settled();
    return settled === null ? null : (settled.options.find((option) => option.id === settled.chosenOption)?.name ?? null);
  });

  /**
   * The selected option: the reader's choice while it is still served, else the option the carried press was made on, so that a
   * decision opened again shows Approve in the block that holds the press's notice, else the first block, which is the recommended one.
   */
  protected readonly selectedId = computed(() => {
    const options = this.options();
    const choice = this.choice();
    const pressed = this.press()?.optionId ?? null;
    if (choice !== null && options.some((option) => option.id === choice)) return choice;
    if (pressed !== null && options.some((option) => option.id === pressed)) return pressed;
    return options[0]?.id ?? null;
  });

  /** Reads the rows behind the main number through the generated client, for the decision shown now. */
  protected readonly rowsLoad = async (): Promise<Rows> => (await this.api.getDecisionRows(this.decision().uid)).data;

  /** The week table, which the decision already carries, as rows. */
  protected readonly weeksLoad = (): Promise<Rows> => {
    const table = this.weeks();
    return table === null ? Promise.reject(new Error('no week table')) : Promise.resolve(weekRows(table, this.frame.asOfText() ?? ''));
  };

  /** What the block of the option `id` shows of the press, or null when the press is not on that option. */
  protected pressOf(id: string): PressView | null {
    const press = this.press();
    return press !== null && press.optionId === id ? press.view : null;
  }

  protected select(id: string): void {
    this.choice.set(id);
  }
}
