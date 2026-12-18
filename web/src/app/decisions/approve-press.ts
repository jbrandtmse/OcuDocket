import { Injectable, computed, inject, signal } from '@angular/core';

import { ApiError, Decision, Option, PressAnswer } from '../../generated/api';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { ChangedFigures } from '../shell/changed-figures';
import { Frame } from '../shell/frame';
import { PressLock } from '../shell/press-lock';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { ShellApi } from '../shell/shell-api';
import { decisionLogPath } from './decision-log';
import { AppliedNotice, HomeNotice } from './home-notice';
import { PressView } from './option-block.component';
import { packListEntry } from './pack-list-link';

/** The option that waits for the reader's agreement at a large amount. */
export interface Asking {
  readonly uid: string;
  readonly title: string;
  readonly option: Option;
}

/** The press of one option of one decision, and what it shows now; it stands while `epoch` is the record's current one. */
export interface PressedBlock {
  readonly uid: string;
  readonly optionId: string;
  readonly view: PressView;
  readonly epoch: number;
}

/** A refusal (409 `not-open`, 404 `not-found`): the press changed nothing because the decision is no longer as the reader saw it. */
export function refused(error: unknown): boolean {
  return error instanceof ApiError && (error.code === 'not-open' || error.code === 'not-found');
}

/** A press while OcuDocket is not ready (409 `not-ready`): the press changed nothing and was never recorded. */
export function notReady(error: unknown): boolean {
  return error instanceof ApiError && error.code === 'not-ready';
}

/** A press while changes are stopped (409 `changes-stopped`). */
export function stopped(error: unknown): boolean {
  return error instanceof ApiError && error.code === 'changes-stopped';
}

/** A press answered 503 `no-outcome`: its command was not sent, or had not finished, when the press deadline passed, so it may still be applied. */
export function noOutcome(error: unknown): boolean {
  return error instanceof ApiError && error.code === 'no-outcome';
}

/**
 * The press answer inside what a press call resolved with: that envelope's `data` object, or null when the call resolved with no
 * envelope or an envelope with no `data` (a 2xx with an empty body reads as `undefined`). Null is a call with no answer.
 */
export function pressAnswer(answer: unknown): PressAnswer | null {
  if (answer === null || typeof answer !== 'object') return null;
  const { data } = answer as Record<string, unknown>;
  return data !== null && typeof data === 'object' ? (data as PressAnswer) : null;
}

/**
 * The Approve of an opened decision, from the press to its answer, for the whole screen: the press outlives the view that made it,
 * so the way back works while the call runs. An option that asks first waits in `asking` for the large-amount step; a press is sent
 * once, carries the option and the amount shown, and is never repeated by anything. It takes the screen's `PressLock` while the call
 * is in flight, so `busy` is true while any press of the screen is, a Confirm included, and no option offers Approve. An answer that
 * took effect, or a refusal, opens the home view at the top with its notice; a failed outcome or no answer leaves the press state of
 * its decision, whose block shows the failure notice. A press while changes are stopped shows no notice: the frame is refreshed and
 * its banner says why. The press goes through `PressLock.run`: a call that ends without an answer, a refusal or a `no-outcome` answer
 * is a call with no answer, and one that has not answered 65 s after it was sent releases the lock and shows the "no answer yet" notice in its block;
 * whatever it answers later changes nothing. An answer with no press answer in it (an empty 2xx body) is a call with no answer.
 * A call answered 503 `no-outcome` (its command was not sent, or had not finished, when the press deadline passed) says its outcome is not
 * known yet in its block's warning notice, which leaves Approve offered; the decision's view drops that notice once the decision
 * reads settled or failed on a refetch.
 */
@Injectable({ providedIn: 'root' })
export class ApprovePress {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);
  private readonly guide = inject(Guide);
  private readonly changed = inject(ChangedFigures);
  private readonly notice = inject(HomeNotice);
  private readonly keeper = inject(ScrollKeeper);
  private readonly lock = inject(PressLock);

  private readonly askingState = signal<Asking | null>(null);
  private readonly pressed = signal<PressedBlock | null>(null);

  /** The option that waits for the large-amount step, or null. */
  readonly asking = this.askingState.asReadonly();
  /** True while a press of the screen is in flight, whichever action sent it. */
  readonly busy = this.lock.busy;
  private readonly current = computed(() => {
    const pressed = this.pressed();
    return pressed !== null && pressed.epoch === this.changed.epoch() ? pressed : null;
  });

  /** The press that `uid` carries now, or null. */
  pressFor(uid: string): PressedBlock | null {
    const current = this.current();
    return current !== null && current.uid === uid ? current : null;
  }

  /** Approve was pressed on `optionId` of `decision`: the step opens when the option asks first, else the press is sent. */
  approve(decision: Decision, optionId: string): void {
    if (this.lock.busy() || this.askingState() !== null) return;
    const option = decision.options.find((candidate) => candidate.id === optionId);
    if (option === undefined) return;
    const asking: Asking = { uid: decision.uid, title: decision.title, option };
    if (option.asksFirst) this.askingState.set(asking);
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

  /** The decision `uid` was read again: whatever its press left is gone. */
  clear(uid: string): void {
    if (this.pressed()?.uid === uid) this.pressed.set(null);
  }

  private async send({ uid, title, option }: Asking): Promise<void> {
    if (this.lock.busy()) return;
    this.changed.actionStarted();
    this.frame.pressStarted();
    this.guide.report(GUIDE_EVENT.approvePressed, { uid, title, option: option.id });
    const epoch = this.changed.epoch();
    this.pressed.set({ uid, optionId: option.id, view: { kind: 'progress', served: option.progressText }, epoch });
    const run = await this.lock.run(() => this.api.approveDecision(uid, { optionId: option.id, amountShown: option.amount?.value ?? null }));
    if (run.kind === 'busy') return;
    if (run.kind === 'error') {
      this.failed(run.error, uid, option.id, epoch);
      return;
    }
    if (this.changed.epoch() !== epoch) return;
    if (run.kind === 'no-answer-yet') {
      this.show(uid, option.id, epoch, { kind: 'no-answer-yet' });
      return;
    }
    const answer = pressAnswer(run.value);
    if (answer === null) {
      this.show(uid, option.id, epoch, { kind: 'no-answer' });
      return;
    }
    if (answer.outcome === 'failed') {
      this.changed.answered(answer.moved, { count: false });
      this.show(uid, option.id, epoch, { kind: 'failed' });
      return;
    }
    this.changed.answered(answer.moved, { count: true });
    this.pressed.set(null);
    const applied: AppliedNotice = {
      kind: 'applied',
      lead: option.labels.includes('leave-as-is') ? 'recorded' : 'done',
      sentence: answer.sentence,
      effect: answer.effect,
      remaining: answer.remaining,
    };
    this.notice.set(applied);
    void this.linkPackList(applied, uid, answer.logEntry, epoch);
    const first = answer.effect[0];
    this.guide.report(GUIDE_EVENT.approveApplied, {
      uid,
      title,
      action: 'approve',
      leaveAsIs: option.labels.includes('leave-as-is'),
      sentence: answer.sentence,
      figure: first?.name ?? null,
      before: first?.before.text ?? null,
      after: first?.after.text ?? null,
    });
    void this.keeper.toHome();
  }

  /**
   * Reads the settled decision once the notice stands and, when its log entry holds a pack list, sets the notice again with the id of
   * that entry, so that it shows "See the pack list". Nothing changes when there is no log, no entry, no pack list or no answer, or
   * when the notice has moved on (another action, a reset) in the meantime.
   */
  private async linkPackList(shown: AppliedNotice, uid: string, logEntry: string | null, epoch: number): Promise<void> {
    if (typeof logEntry !== 'string' || decisionLogPath(this.frame.features()) === null) return;
    const entry = await packListEntry(this.api, uid, logEntry);
    if (entry === null || this.changed.epoch() !== epoch || this.notice.notice() !== shown) return;
    this.notice.set({ ...shown, packList: entry });
  }

  private failed(error: unknown, uid: string, optionId: string, epoch: number): void {
    if (stopped(error)) {
      this.pressed.set(null);
      void this.frame.refresh();
    } else if (this.changed.epoch() !== epoch) {
      return;
    } else if (notReady(error)) {
      this.pressed.set(null);
      this.notice.set({ kind: 'refused', notReady: true });
      void this.keeper.toHome();
    } else if (refused(error)) {
      this.pressed.set(null);
      this.notice.set({ kind: 'refused' });
      void this.keeper.toHome();
    } else if (noOutcome(error)) {
      this.show(uid, optionId, epoch, { kind: 'no-outcome' });
    } else {
      this.show(uid, optionId, epoch, { kind: 'no-answer' });
    }
  }

  private show(uid: string, optionId: string, epoch: number, view: PressView): void {
    this.pressed.set({ uid, optionId, view, epoch });
  }
}
