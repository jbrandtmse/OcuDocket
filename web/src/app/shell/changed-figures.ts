import { Injectable, Signal, computed, effect, inject, signal } from '@angular/core';

import { Session } from './session';

/** How long a mark stays at least: the next action clears it only once this has passed since the mark was set. */
export const MARK_MIN_MS = 10_000;

/** Which screen figures an answer marks: the KPI tiles it moved are always marked, the decision count only when asked. */
export interface MarkedFigures {
  readonly count: boolean;
}

/**
 * The one screen-wide record of the figures that the reader's own action moved. `kpis` holds the ids of the moved KPI tiles and
 * `count` says whether the decision count is marked; a mark shows the highlight fill that fades and a "Changed" pill, and the pill
 * stays while the mark does. A mark stays until the next action starts or ten seconds have passed since it was set, whichever is
 * later, and goes at once on a reset (a different reset number in the status). `epoch` moves whenever an action starts and whenever
 * a reset is seen, so that whatever stands for an earlier action can tell that it is out of date.
 */
@Injectable({ providedIn: 'root' })
export class ChangedFigures {
  private readonly session = inject(Session);
  private readonly marked = signal<ReadonlySet<string>>(new Set());
  private readonly counted = signal(false);
  private readonly turn = signal(0);
  private markedAt = 0;
  private clearTimer: ReturnType<typeof setTimeout> | null = null;
  private replayFrame: number | null = null;
  private seenReset: number | null = null;

  /** The ids of the KPI tiles to mark. */
  readonly kpis: Signal<ReadonlySet<string>> = this.marked.asReadonly();
  /** True while the decision count is marked. */
  readonly count: Signal<boolean> = this.counted.asReadonly();
  /** Moves on each action start and on each reset. */
  readonly epoch: Signal<number> = this.turn.asReadonly();

  constructor() {
    const resetNumber = computed(() => this.session.status()?.data?.resetNumber ?? null);
    effect(() => {
      const number = resetNumber();
      if (number === null) return;
      const moved = this.seenReset !== null && this.seenReset !== number;
      this.seenReset = number;
      if (moved) {
        this.clearNow();
        this.turn.update((value) => value + 1);
      }
    });
  }

  /** An action starts. The marks go when ten seconds have passed since they were set, at once when they have already. */
  actionStarted(): void {
    this.turn.update((value) => value + 1);
    this.cancelReplay();
    if (this.marked().size === 0 && !this.counted()) return;
    this.cancelClear();
    const wait = Math.max(0, this.markedAt + MARK_MIN_MS - Date.now());
    if (wait === 0) this.clearNow();
    else this.clearTimer = setTimeout(() => this.clearNow(), wait);
  }

  /**
   * An answer moved these figures: they replace the marks and keep any pending clear from taking them. A figure that is already
   * marked goes first and returns two animation frames later, once the browser has drawn it without the mark, so that its fill
   * fades again (a mark taken out and put back before the browser computes styles does not restart the fade).
   */
  answered(moved: readonly { readonly id: string }[], figures: MarkedFigures): void {
    this.cancelClear();
    this.cancelReplay();
    const ids = new Set(moved.map((figure) => figure.id));
    this.markedAt = Date.now();
    const again = (figures.count && this.counted()) || [...ids].some((id) => this.marked().has(id));
    if (!again) {
      this.marked.set(ids);
      this.counted.set(figures.count);
      return;
    }
    this.marked.set(new Set());
    this.counted.set(false);
    this.replayFrame = requestAnimationFrame(() => {
      this.replayFrame = requestAnimationFrame(() => {
        this.replayFrame = null;
        this.marked.set(ids);
        this.counted.set(figures.count);
      });
    });
  }

  private cancelClear(): void {
    if (this.clearTimer !== null) clearTimeout(this.clearTimer);
    this.clearTimer = null;
  }

  private cancelReplay(): void {
    if (this.replayFrame !== null) cancelAnimationFrame(this.replayFrame);
    this.replayFrame = null;
  }

  private clearNow(): void {
    this.cancelClear();
    this.cancelReplay();
    if (this.marked().size > 0) this.marked.set(new Set());
    if (this.counted()) this.counted.set(false);
  }
}
