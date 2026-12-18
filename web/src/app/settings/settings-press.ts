import { Injectable, computed, inject, signal } from '@angular/core';

import { MinimumDaysChoice } from '../../generated/api';
import { noOutcome, notReady, pressAnswer, refused, stopped } from '../decisions/approve-press';
import { HomeNoticeValue } from '../decisions/home-notice';
import { ChangedFigures } from '../shell/changed-figures';
import { Frame } from '../shell/frame';
import { PressLock } from '../shell/press-lock';
import { ShellApi } from '../shell/shell-api';

/**
 * What the minimum days' row shows for its change: the progress line while the call runs (`days` is the value being set), the
 * notice of an answer that took effect, the failure notice of a failed outcome, the one refusal message (the not-ready message for a press refused because OcuDocket is not ready), the failure notice of a
 * call that got no answer, the warning notice of a call that got no answer within the limit, or the warning notice of a call answered
 * 503 `no-outcome` (the change was not sent, or had not finished, when the press deadline passed, so it may still be applied; `days`
 * is the value pressed).
 */
export type SettingsView =
  | { readonly kind: 'progress'; readonly days: number }
  | { readonly kind: 'applied'; readonly notice: HomeNoticeValue }
  | { readonly kind: 'failed' }
  | { readonly kind: 'refused'; readonly notReady?: boolean }
  | { readonly kind: 'no-answer' }
  | { readonly kind: 'no-answer-yet' }
  | { readonly kind: 'no-outcome'; readonly days: number };

interface Pressed {
  readonly view: SettingsView;
  readonly epoch: number;
}

/**
 * The change of the minimum days, from the press to its answer, for the whole screen: the press outlives the view that made it. It
 * asks nothing: a press is sent at once with the value the reader saw as current (`oldValue`) and the value chosen (`newValue`),
 * once, and is never repeated by anything. It goes through `PressLock.run`, so it holds the lock while the call is out, no other
 * press is offered or sent meanwhile, and a call with no answer 65 s after it was sent is let go. The answer stays in the row: the
 * success notice with the API's sentence and no effect lines (the sentence states the change), the failure notice, the one refusal
 * message, or the failure notice with the decision-log pointer for no answer. Every answer marks the figures it moved and refreshes
 * the frame, so the row shows the value as it now is. A press while changes are stopped shows no notice: the frame is refreshed and
 * its banner says why. Whatever view the press leaves stands until the next action starts, a reset is seen, or the list has been
 * read again by the failure notice's "Try again" (`clear`). A call that resolves with no envelope (an empty 2xx body) or with an
 * envelope that has no `data` object is a call with no answer: it marks no figure and does not refresh the frame. A call answered
 * 503 `no-outcome` shows its warning notice and leaves the button offered; the settings view drops the notice once the list reads
 * the pressed value as current.
 */
@Injectable({ providedIn: 'root' })
export class SettingsPress {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);
  private readonly changed = inject(ChangedFigures);
  private readonly lock = inject(PressLock);

  private readonly pressed = signal<Pressed | null>(null);

  /** The view that stands now, or null: the pressed view while no action has started and no reset has been seen since. */
  readonly view = computed<SettingsView | null>(() => {
    const pressed = this.pressed();
    return pressed !== null && pressed.epoch === this.changed.epoch() ? pressed.view : null;
  });

  /** The reader chose `choice` while `current` stands: nothing happens when another press is out, changes are stopped, or the value is the current one. */
  async change(choice: MinimumDaysChoice, current: MinimumDaysChoice): Promise<void> {
    if (this.lock.busy() || this.frame.changesStopped() || choice.days === current.days) return;
    this.changed.actionStarted();
    this.frame.pressStarted();
    const epoch = this.changed.epoch();
    this.show(epoch, { kind: 'progress', days: choice.days });
    const run = await this.lock.run(() => this.api.changeMinimumDays({ oldValue: current.days, newValue: choice.days }));
    if (run.kind === 'busy') return;
    if (run.kind === 'error') {
      this.failed(run.error, epoch, choice.days);
      return;
    }
    if (this.changed.epoch() !== epoch) return;
    if (run.kind === 'no-answer-yet') {
      this.show(epoch, { kind: 'no-answer-yet' });
      return;
    }
    const answer = pressAnswer(run.value);
    if (answer === null) {
      this.show(epoch, { kind: 'no-answer' });
      return;
    }
    this.changed.answered(answer.moved, { count: false });
    if (answer.outcome === 'failed') {
      this.show(epoch, { kind: 'failed' });
    } else {
      this.show(epoch, { kind: 'applied', notice: { kind: 'applied', lead: 'done', sentence: answer.sentence, effect: [], remaining: answer.remaining } });
    }
    void this.frame.refresh();
  }

  /** The list was read again by "Try again" on `shown`, or reads the value a `no-outcome` press `shown` pressed: that view is gone, unless another has taken its place meanwhile. */
  clear(shown: SettingsView): void {
    if (this.pressed()?.view === shown) this.pressed.set(null);
  }

  private failed(error: unknown, epoch: number, days: number): void {
    if (stopped(error)) {
      this.pressed.set(null);
      void this.frame.refresh();
    } else if (this.changed.epoch() !== epoch) {
      return;
    } else if (notReady(error)) {
      this.show(epoch, { kind: 'refused', notReady: true });
      void this.frame.refresh();
    } else if (refused(error)) {
      this.show(epoch, { kind: 'refused' });
      void this.frame.refresh();
    } else if (noOutcome(error)) {
      this.show(epoch, { kind: 'no-outcome', days });
    } else {
      this.show(epoch, { kind: 'no-answer' });
    }
  }

  private show(epoch: number, view: SettingsView): void {
    this.pressed.set({ view, epoch });
  }
}
