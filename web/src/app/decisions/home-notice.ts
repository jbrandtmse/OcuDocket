import { Injectable, computed, inject, signal } from '@angular/core';

import { EffectLine } from '../../generated/api';
import { ChangedFigures } from '../shell/changed-figures';

/**
 * What stands above the decision count after a press: the answer of one that took effect, or the refusal of one that did not. A
 * refusal reads the refusal message, or, with `notReady`, the not-ready message (a 409 `not-ready`).
 */
export type HomeNoticeValue = AppliedNotice | { readonly kind: 'refused'; readonly notReady?: boolean };

/** The notice of a press that took effect. */
export type AppliedNotice = {
  readonly kind: 'applied';
  /** `done` for a change, `recorded` for a choice that changed nothing. */
  readonly lead: 'done' | 'recorded';
  readonly sentence: string;
  readonly effect: readonly EffectLine[];
  readonly remaining: string;
  /** The id of the log entry whose pack list the notice links to; absent or null when the decision's entry holds none. */
  readonly packList?: string | null;
};

/**
 * The one notice of the home view that an action leaves: it stands above the decision count from the moment it is set until the next
 * action starts or a reset is seen (the change of `ChangedFigures.epoch`), and never goes on a timer.
 */
@Injectable({ providedIn: 'root' })
export class HomeNotice {
  private readonly changed = inject(ChangedFigures);
  private readonly held = signal<{ readonly value: HomeNoticeValue; readonly epoch: number } | null>(null);

  /** The notice to show now, or null. */
  readonly notice = computed(() => {
    const held = this.held();
    return held !== null && held.epoch === this.changed.epoch() ? held.value : null;
  });

  set(value: HomeNoticeValue): void {
    this.held.set({ value, epoch: this.changed.epoch() });
  }
}
