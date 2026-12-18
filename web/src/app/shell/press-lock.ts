import { Injectable, signal } from '@angular/core';

/** How long a press waits for its answer: past the server's 50 s press deadline and the 60 s gateway, so an answer that is coming has come. */
export const PRESS_LIMIT_MS = 65_000;

/**
 * What `PressLock.run` ends with: the lock was held and nothing was called (`busy`), the call answered (`answered`), the call failed
 * with `error` (a refusal, a bad answer, no connection), or the limit passed with no word from it (`no-answer-yet`).
 */
export type PressRun<T> =
  | { readonly kind: 'busy' }
  | { readonly kind: 'answered'; readonly value: T }
  | { readonly kind: 'error'; readonly error: unknown }
  | { readonly kind: 'no-answer-yet' };

/**
 * The one press of the screen that may be in flight: a press that writes (an Approve, a Confirm, a change of a setting) takes the
 * lock when it is sent and lets go when its call ends or its limit passes. While the lock is held `busy` is true and no other press
 * is offered or sent, so no action starts while another one waits for its answer within the limit; once the limit has passed, the
 * next press may be sent although the first call has not ended. `run` is the one way a press is sent.
 */
@Injectable({ providedIn: 'root' })
export class PressLock {
  private readonly held = signal(false);

  /** True from the moment a press takes the lock until its release is called. */
  readonly busy = this.held.asReadonly();

  /** Takes the lock and returns its release, which does nothing when it is called again; returns null while the lock is held. */
  take(): (() => void) | null {
    if (this.held()) return null;
    this.held.set(true);
    let released = false;
    return () => {
      if (released) return;
      released = true;
      this.held.set(false);
    };
  }

  /**
   * Sends one press: answers `busy` without calling while the lock is held; otherwise takes the lock, calls `call` once and waits for
   * it for at most `PRESS_LIMIT_MS`. The lock is released when the call settles or when the limit passes, whichever is first, and the
   * answer is what settled first; a call that settles after the limit changes nothing and is never repeated.
   */
  run<T>(call: () => Promise<T>): Promise<PressRun<T>> {
    const release = this.take();
    if (release === null) return Promise.resolve({ kind: 'busy' });
    return new Promise<PressRun<T>>((resolve) => {
      let over = false;
      const end = (run: PressRun<T>): void => {
        if (over) return;
        over = true;
        clearTimeout(timer);
        release();
        resolve(run);
      };
      const timer = setTimeout(() => end({ kind: 'no-answer-yet' }), PRESS_LIMIT_MS);
      let pending: Promise<T>;
      try {
        pending = call();
      } catch (error) {
        end({ kind: 'error', error });
        return;
      }
      pending.then(
        (value) => end({ kind: 'answered', value }),
        (error: unknown) => end({ kind: 'error', error }),
      );
    });
  }
}
