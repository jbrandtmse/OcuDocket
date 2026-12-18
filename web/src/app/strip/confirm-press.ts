import { Injectable, computed, inject, signal } from '@angular/core';

import { Job } from '../../generated/api';
import { strings } from '../../generated/strings';
import { noOutcome, notReady, pressAnswer, refused, stopped } from '../decisions/approve-press';
import { HomeNoticeValue } from '../decisions/home-notice';
import { PressView } from '../decisions/option-block.component';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { ChangedFigures } from '../shell/changed-figures';
import { Frame } from '../shell/frame';
import { PressLock } from '../shell/press-lock';
import { ShellApi } from '../shell/shell-api';

/** What a job's row shows for its press: a press view, or the answer that took effect, or the refusal. */
export type ConfirmView = PressView | { readonly kind: 'applied'; readonly notice: HomeNoticeValue } | { readonly kind: 'refused'; readonly notReady?: boolean };

/** The job that waits for the large-amount step, with the rows' state and the place it stood at when Confirm was pressed. */
export interface ConfirmAsking {
  readonly job: Job;
  readonly rowsOpen: boolean;
  readonly index: number;
}

/** The press of one job and what it shows now; it stands while `epoch` is the record's current one. `index` is the job's place in the strip. */
export interface ConfirmedBlock {
  readonly uid: string;
  readonly index: number;
  readonly view: ConfirmView;
  readonly epoch: number;
}

/**
 * The Confirm of a job of the strip, from the press to its answer, for the whole screen: the press outlives the strip that made it.
 * A job that asks first waits in `asking` for the large-amount step; a press is sent once, carries the amount the job showed, and
 * is never repeated by anything. It takes the screen's `PressLock` while the call is in flight, so no row offers Confirm and no
 * option offers Approve meanwhile. The answer goes to the job's row: its progress line while the call runs, then the notice of an
 * answer that took effect, the failure notice of a failed outcome or of no answer, the one refusal message, or, for a press refused because OcuDocket is not ready, the not-ready message. A press while changes
 * are stopped shows no notice: the frame is refreshed and its banner says why. Whatever view the press leaves stands until the
 * next action starts, a reset is seen, or its job's strip has been read again by "Try again" (`clear`). The press goes through
 * `PressLock.run`: a call that ends without an answer, a refusal or a `no-outcome` answer is a call with no answer, which claims no
 * outcome, and one that
 * has not answered 65 s after it was sent releases the lock and shows the "no answer yet" notice in the job's row; whatever it
 * answers later changes nothing. An answer with no press answer in it (an empty 2xx body) is a call with no answer. A call answered
 * 503 `no-outcome` (its command was not sent, or had not finished, when the press deadline passed) shows the warning notice that
 * says its outcome is not known yet in the job's row, with Confirm offered again; the strip drops that press once the job reads
 * `confirmed` or `failed` on a refetch.
 */
@Injectable({ providedIn: 'root' })
export class ConfirmPress {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);
  private readonly guide = inject(Guide);
  private readonly changed = inject(ChangedFigures);
  private readonly lock = inject(PressLock);

  private readonly askingState = signal<ConfirmAsking | null>(null);
  private readonly pressed = signal<ConfirmedBlock | null>(null);

  /** The job that waits for the large-amount step, or null. */
  readonly asking = this.askingState.asReadonly();
  /** The press that stands now, or null: the pressed block while no action has started and no reset has been seen since. */
  readonly current = computed(() => {
    const pressed = this.pressed();
    return pressed !== null && pressed.epoch === this.changed.epoch() ? pressed : null;
  });

  /** The press that the job `uid` carries now, or null. */
  viewFor(uid: string): ConfirmView | null {
    const current = this.current();
    return current !== null && current.uid === uid ? current.view : null;
  }

  /** Confirm was pressed on `job`, the `index`th of the strip, with its rows open or not: the step opens when the job asks first, else the press is sent. */
  confirm(job: Job, rowsOpen: boolean, index: number): void {
    if (this.lock.busy() || this.askingState() !== null || !job.confirm || this.frame.changesStopped()) return;
    const asking: ConfirmAsking = { job, rowsOpen, index };
    if (job.asksFirst) this.askingState.set(asking);
    else void this.send(asking);
  }

  /** The reader agreed to the amount. */
  agree(): void {
    const asking = this.askingState();
    if (asking === null) return;
    this.askingState.set(null);
    void this.send(asking);
  }

  /** The reader went back from the step; nothing is sent. */
  back(): void {
    this.askingState.set(null);
  }

  /** The strip was read again by "Try again", or reads the job of a `no-outcome` press confirmed or failed: whatever the press of `uid` left is gone. */
  clear(uid: string): void {
    if (this.pressed()?.uid === uid) this.pressed.set(null);
  }

  private async send({ job, rowsOpen, index }: ConfirmAsking): Promise<void> {
    if (this.lock.busy()) return;
    const { uid, title } = job;
    this.changed.actionStarted();
    this.frame.pressStarted();
    this.guide.report(GUIDE_EVENT.confirmPressed, { uid, title, rowsOpen });
    const epoch = this.changed.epoch();
    this.show(uid, index, epoch, { kind: 'progress', served: job.progressText ?? strings['press.progress.later'] });
    const run = await this.lock.run(() => this.api.confirmJob(uid, { amountShown: job.amount?.value ?? null }));
    if (run.kind === 'busy') return;
    if (run.kind === 'error') {
      this.failed(run.error, uid, index, epoch);
      return;
    }
    if (this.changed.epoch() !== epoch) return;
    if (run.kind === 'no-answer-yet') {
      this.show(uid, index, epoch, { kind: 'no-answer-yet' });
      return;
    }
    const answer = pressAnswer(run.value);
    if (answer === null) {
      this.show(uid, index, epoch, { kind: 'no-answer' });
      return;
    }
    this.changed.answered(answer.moved, { count: false });
    if (answer.outcome === 'failed') {
      this.show(uid, index, epoch, { kind: 'failed' });
      void this.frame.refresh();
      return;
    }
    const notice: HomeNoticeValue = { kind: 'applied', lead: 'done', sentence: answer.sentence, effect: answer.effect, remaining: answer.remaining };
    this.show(uid, index, epoch, { kind: 'applied', notice });
    const first = answer.effect[0];
    this.guide.report(GUIDE_EVENT.confirmApplied, {
      uid,
      title,
      action: 'confirm',
      sentence: answer.sentence,
      figure: first?.name ?? null,
      before: first?.before.text ?? null,
      after: first?.after.text ?? null,
    });
    void this.frame.refresh();
  }

  private failed(error: unknown, uid: string, index: number, epoch: number): void {
    if (stopped(error)) {
      this.pressed.set(null);
      void this.frame.refresh();
    } else if (this.changed.epoch() !== epoch) {
      return;
    } else if (notReady(error)) {
      this.show(uid, index, epoch, { kind: 'refused', notReady: true });
      void this.frame.refresh();
    } else if (refused(error)) {
      this.show(uid, index, epoch, { kind: 'refused' });
      void this.frame.refresh();
    } else if (noOutcome(error)) {
      this.show(uid, index, epoch, { kind: 'no-outcome' });
    } else {
      this.show(uid, index, epoch, { kind: 'no-answer' });
    }
  }

  private show(uid: string, index: number, epoch: number, view: ConfirmView): void {
    this.pressed.set({ uid, index, view, epoch });
  }
}
