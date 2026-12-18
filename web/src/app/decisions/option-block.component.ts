import { ChangeDetectionStrategy, Component, ElementRef, computed, inject, input, output } from '@angular/core';
import { RouterLink } from '@angular/router';

import { Option } from '../../generated/api';
import { AssumptionNoteComponent } from '../shell/assumption-note.component';
import { ButtonPrimaryComponent } from '../shell/button-primary.component';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { Frame } from '../shell/frame';
import { ProgressWords } from '../shell/progress-line.component';
import { ResultNoticeComponent } from '../shell/result-notice.component';
import { StatusComponent } from '../shell/status.component';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { decisionLogPath } from './decision-log';
import { OptionPillsComponent, pillId } from './option-pills.component';

let nextBlock = 0;

/** What the block's action row shows in place of Approve while a press is under way or has not been answered. */
export type PressView =
  | { readonly kind: 'progress'; readonly served: string }
  | { readonly kind: 'failed' }
  | { readonly kind: 'no-answer' }
  | { readonly kind: 'no-answer-yet' }
  | { readonly kind: 'no-outcome' };

/**
 * One option of a decision, as a block: a native radio in the caller's group, the pills of its labels (a chosen option's "Chosen"
 * pill first), its name, its effect lines, its notes beside the head, its reason, and, in the selected block while `approvable`,
 * the large Approve button. While a press of this block is under way (`press` is a progress view) Approve is the progress line, and a
 * press that failed or got no answer leaves the failure notice in the action row, whether or not the block is read-only; Approve
 * never returns in its place, except after a press whose limit passed with no word (`no-answer-yet`) and after one answered 503
 * `no-outcome`: their warning notices stand above Approve, which is offered again. The `no-outcome` notice says the outcome is not
 * known yet and, while the status lists the `log` feature, adds the decision log's sentence and link. Every block shows its effect and notes whether or not it is selected, and a click anywhere on the block
 * selects it. Read-only, the block has no radio and no radio column and never holds Approve; `chosen` marks the approved option.
 * Every text is the API's as served; selecting makes no call, and Approve only emits `approve` with the option's id.
 */
@Component({
  selector: 'ocu-option-block',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [
    AssumptionNoteComponent,
    ButtonPrimaryComponent,
    FailureNoticeComponent,
    OptionPillsComponent,
    ResultNoticeComponent,
    RouterLink,
    StatusComponent,
    StatusPillComponent,
    TextPipe,
  ],
  templateUrl: './option-block.component.html',
  styleUrls: ['./spoken.css', './option-block.component.css'],
  host: { '[class.selected]': 'marked()', '[class.read-only]': 'readOnly()', '[class.chosen]': 'chosen()' },
})
export class OptionBlockComponent {
  readonly option = input.required<Option>();
  /** The name of the radio group every block of the decision shares. */
  readonly group = input.required<string>();
  readonly selected = input(false);
  readonly readOnly = input(false);
  readonly chosen = input(false);
  /** Whether Approve may stand: the decision is open and changes are not stopped. */
  readonly approvable = input(false);
  /** The press this block carries, or null: its progress line, the failure notice that stands where Approve was, or a warning notice above Approve. */
  readonly press = input<PressView | null>(null);
  /** The failure notice's "Try again": it reads the decision again and presses nothing. */
  readonly retry = input<() => unknown>(() => undefined);

  /** The block was selected, by a click anywhere on it or by the keys of the radio group. */
  readonly selectedChange = output<string>();
  /** Approve was pressed in this block; the value is the option's id. */
  readonly approve = output<string>();

  private readonly serial = nextBlock++;
  protected readonly nameId = `ocu-option-name-${this.serial}`;
  private readonly frame = inject(Frame);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);
  protected readonly marked = computed(() => this.selected() && !this.readOnly());
  /** The radio is named by the block's visible words: each pill, then the option's name. */
  protected readonly labelledBy = computed(() => [...this.option().labels.map((_, index) => pillId(this.nameId, index)), this.nameId].join(' '));
  protected readonly approvableHere = computed(() => this.marked() && this.approvable());
  protected readonly progress = computed<ProgressWords | null>(() => {
    const press = this.press();
    return press?.kind === 'progress' ? { served: press.served, later: 'press.progress.later' } : null;
  });
  protected readonly showsApprove = computed(() => this.progress() !== null || (this.pressOpen() && this.approvableHere()));
  /** Whether Approve may be offered: no press stands, or the one that does got no answer within the limit or was answered `no-outcome`. */
  private readonly pressOpen = computed(() => {
    const kind = this.press()?.kind;
    return kind === undefined || kind === 'no-answer-yet' || kind === 'no-outcome';
  });
  /** The pointer to the decision log, while the status lists the `log` feature. */
  protected readonly logPath = computed(() => decisionLogPath(this.frame.features()));

  /** Approve: its button takes the focus as it is pressed, as most browsers give it on a click, so that the step can give it back. */
  protected pressApprove(): void {
    this.host.nativeElement.querySelector<HTMLElement>('.actions ocu-button-primary button')?.focus();
    this.approve.emit(this.option().id);
  }

  protected choose(): void {
    if (!this.readOnly()) this.selectedChange.emit(this.option().id);
  }

  /** A press on a control inside the block belongs to that control: Approve is its own, and the radio selects through its change. */
  protected clicked(event: Event): void {
    const target = event.target;
    if (target instanceof Element && target.closest('button, a, input') !== null) return;
    this.choose();
  }
}
