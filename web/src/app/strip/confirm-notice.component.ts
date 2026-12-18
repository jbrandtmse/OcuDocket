import { ChangeDetectionStrategy, Component, computed, inject, input, linkedSignal } from '@angular/core';
import { RouterLink } from '@angular/router';

import { ApproveNoticeComponent, noticeWords } from '../decisions/approve-notice.component';
import { decisionLogPath } from '../decisions/decision-log';
import { HomeNoticeValue } from '../decisions/home-notice';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { Frame } from '../shell/frame';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ResultNoticeComponent } from '../shell/result-notice.component';
import { StatusComponent } from '../shell/status.component';
import { TextPipe } from '../shell/text.pipe';
import { strings } from '../../generated/strings';
import { ConfirmView } from './confirm-press';

/** The refusal notice a refused view stands for: the refusal message, or the not-ready message when the view says so. */
function refusalOf(view: { readonly notReady?: boolean }): HomeNoticeValue {
  return view.notReady === true ? { kind: 'refused', notReady: true } : { kind: 'refused' };
}

/**
 * The words of a Confirm's result for a screen reader: the visible notice's words without its links and buttons, from the same
 * catalog strings and served sentences, joined with single spaces and never parsed. Null while the call runs. `decisionLog` is the
 * path the failure notice gets: a no-answer result says the decision-log sentence only with it, as the notice shows it.
 */
export function confirmWords(view: ConfirmView, decisionLog: string | null): string | null {
  switch (view.kind) {
    case 'progress':
      return null;
    case 'applied': {
      const { notice } = view;
      if (notice.kind !== 'applied') return null;
      return noticeWords(notice);
    }
    case 'refused':
      return noticeWords(refusalOf(view));
    case 'failed':
      return strings['shell.failure.message'];
    case 'no-answer':
      return decisionLog === null ? strings['shell.failure.message'] : `${strings['shell.failure.message']} ${strings['shell.failure.no-answer']}`;
    case 'no-answer-yet':
      return strings['press.notice.no-answer-yet'];
    case 'no-outcome':
      return decisionLog === null ? strings['press.notice.no-outcome'] : `${strings['press.notice.no-outcome']} ${strings['shell.failure.no-answer']}`;
  }
}

/**
 * What a Confirm shows for its job, in one of three modes. `row` draws it in the job's row: the progress line while the call runs
 * (the job's words, then the catalog's after ten seconds), the success notice of an answer that took effect, the one refusal
 * message (the not-ready message for a not-ready refusal), or the failure notice, which adds the decision-log pointer when the call got no answer, or, when the 65 s limit passed
 * with no word, the warning notice of no answer yet, or, for a 503 `no-outcome`, the warning notice that says the outcome is not
 * known yet, with the decision-log sentence and link while the `log` feature is listed. The failure notice's "Try again" is `retry` and sends nothing. Each is the
 * shell's component, and it stands in this component's own `ocu-status` region (a job's row holds one of its own around it, which
 * then only wraps: a region inside a region has no role). `alone` draws the same notice in the place of a job that has left the
 * strip, in a quiet region with no role, because the strip's container region speaks its words. `spoken` draws no notice: it is
 * that container region's content, the result's words (`confirmWords`) out of sight, and only for a result that arrives after
 * this component stands, so a result already announced elsewhere is never spoken twice. The words come from the same catalog
 * strings and served sentences as the visible notices, and `strip-announce.spec.ts` pins the two to the same text.
 */
@Component({
  selector: 'ocu-confirm-notice',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ApproveNoticeComponent, FailureNoticeComponent, ProgressLineComponent, ResultNoticeComponent, RouterLink, StatusComponent, TextPipe],
  templateUrl: './confirm-notice.component.html',
  styleUrls: ['../decisions/spoken.css', './confirm-notice.component.css'],
  host: { '[class.words-only]': "mode() === 'spoken'" },
})
export class ConfirmNoticeComponent {
  readonly view = input.required<ConfirmView>();
  /** The failure notice's "Try again": it reads the strip again and presses nothing. */
  readonly retry = input.required<() => unknown>();
  /** Where the notice stands: in a job's row, alone in the row's place of a job that has left, or only as the words for the strip's container region. */
  readonly mode = input<'row' | 'alone' | 'spoken'>('row');

  private readonly frame = inject(Frame);

  /** False for the first view this component sees, true once a later view has come: a result that stood before it is never spoken. */
  private readonly moved = linkedSignal<ConfirmView, boolean>({ source: this.view, computation: (_view, previous) => previous !== undefined });
  /** The words to speak: null for the first view, then the words of each view that follows. */
  protected readonly spoken = computed(() => (this.moved() ? confirmWords(this.view(), this.logPath()) : null));

  protected readonly refused = computed<HomeNoticeValue>(() => {
    const view = this.view();
    return view.kind === 'refused' ? refusalOf(view) : { kind: 'refused' };
  });
  protected readonly served = computed(() => {
    const view = this.view();
    return view.kind === 'progress' ? view.served : '';
  });
  protected readonly applied = computed(() => {
    const view = this.view();
    return view.kind === 'applied' ? view.notice : null;
  });
  /** The pointer to the decision log, while the status lists the `log` feature. */
  protected readonly logPath = computed(() => decisionLogPath(this.frame.features()));
}
