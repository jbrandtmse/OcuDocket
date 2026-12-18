import { ChangeDetectionStrategy, Component, ElementRef, computed, effect, inject, input, output, signal } from '@angular/core';

import { Job, Rows } from '../../generated/api';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { ButtonSecondaryComponent } from '../shell/button-secondary.component';
import { FigureLinkComponent } from '../shell/figure-link.component';
import { FigureRowsComponent } from '../shell/figure-rows.component';
import { Frame } from '../shell/frame';
import { NEXT_STEP_UID } from '../shell/next-step';
import { ShellApi } from '../shell/shell-api';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { ConfirmNoticeComponent } from './confirm-notice.component';
import { ConfirmView } from './confirm-press';
import { StatusComponent } from '../shell/status.component';

/** Confirm was pressed on `job`, while its rows were open or closed. */
export interface ConfirmPressed {
  readonly job: Job;
  readonly rowsOpen: boolean;
}

/**
 * One job of the strip, or the pack-first list: line one holds the kind pill, the title and the served figures, and the action line
 * under it the muted sentence, the "See the lots" link and, at the right, Confirm. A press on the row or on the link opens the job's
 * rows in place under the action line, across the whole row, and a second press closes them; a press on a button or inside the
 * opened table changes nothing. A failed job shows its served failure sentence in the link's place and the "Failed" pill in
 * Confirm's, and opens nothing. Confirm shows only for a job with `confirm` while changes are not stopped and no press of the screen
 * is in flight (`busy`); its button takes the focus as it is pressed, and the press emits `confirm` with the job and whether its rows
 * are open. The job's `press`, when it has one, stands in the row: the progress line takes the action line's place, and any other
 * view stands above the action line. In Confirm's place stand the "Failed" pill for a job that failed or whose press failed, then
 * the success "confirmed" pill for a job whose press took effect or that is served confirmed, then nothing for a press that got no
 * answer, which claims no outcome, then Confirm. The "Next step" pill shows after the kind pill while the guide is on and its marker
 * names this job. When the rows answer after an opening, the guide hears `job-rows-open` with the job's uid and title.
 */
@Component({
  selector: 'ocu-job-row',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonSecondaryComponent, ConfirmNoticeComponent, FigureLinkComponent, FigureRowsComponent, StatusComponent, StatusPillComponent, TextPipe],
  templateUrl: './job-row.component.html',
  styleUrl: './job-row.component.css',
  host: { '(click)': 'pressed($event)', '[class.opens]': 'link() !== null' },
})
export class JobRowComponent {
  readonly job = input.required<Job>();
  /** Confirm was pressed for this job. */
  readonly confirm = output<ConfirmPressed>();
  /** What this job's press shows now, or null. */
  readonly press = input<ConfirmView | null>(null);
  /** True while a press of the screen is in flight: no Confirm stands in any row. */
  readonly busy = input(false);
  /** The failure notice's "Try again": it reads the strip again and presses nothing. */
  readonly retry = input<() => unknown>(() => undefined);

  private readonly api = inject(ShellApi);
  private readonly guide = inject(Guide);
  protected readonly frame = inject(Frame);
  private readonly nextStep = inject(NEXT_STEP_UID);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef);

  /** Whether the job's rows are open. */
  protected readonly open = signal(false);
  protected readonly region = computed(() => `job-rows-${this.job().uid}`);
  protected readonly marked = computed(() => this.frame.guideOn() && this.nextStep() === this.job().uid);
  protected readonly failed = computed(() => this.job().state === 'failed');
  /** The "Failed" pill stands in Confirm's place: the job is served failed, or its press failed. */
  protected readonly failedPill = computed(() => this.failed() || this.press()?.kind === 'failed');
  /** The "confirmed" pill stands in Confirm's place: the press took effect, or the job is served confirmed. */
  protected readonly confirmedPill = computed(() => this.press()?.kind === 'applied' || this.job().state === 'confirmed');
  protected readonly confirmable = computed(() => this.job().confirm && !this.frame.changesStopped() && !this.busy());
  /** The rows' link, when the row opens: a failed job has none to open. */
  protected readonly link = computed(() => (this.failed() ? null : this.job().rows));

  private reported = false;

  constructor() {
    effect(() => {
      if (!this.open()) this.reported = false;
    });
  }

  /** Reads the job's rows; the first answer after an opening is reported to the guide, a reload of open rows is not. */
  protected readonly rowsLoad = async (): Promise<Rows> => {
    const { uid, title } = this.job();
    const rows = (await this.api.getJobRows(uid)).data;
    if (this.open() && !this.reported) {
      this.reported = true;
      this.guide.report(GUIDE_EVENT.jobRowsOpen, { uid, title });
    }
    return rows;
  };

  /** Confirm: its button takes the focus as it is pressed, as most browsers give it on a click, so that the step can give it back. */
  protected pressConfirm(): void {
    this.host.nativeElement.querySelector<HTMLElement>('.side button')?.focus();
    this.confirm.emit({ job: this.job(), rowsOpen: this.open() });
  }

  /** A press on the row opens or closes the rows, unless it lands on a button or inside the rows. */
  protected pressed(event: Event): void {
    if (this.link() === null) return;
    const target = event.target;
    if (target instanceof Element && target.closest('button, ocu-button-secondary, ocu-figure-rows, .press') !== null) return;
    this.open.update((open) => !open);
  }
}
