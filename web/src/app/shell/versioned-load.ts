import { Signal, effect, inject, signal, untracked } from '@angular/core';

import { Frame } from './frame';

/** What `versionedLoad` gives: the load's state, the latest answer, and the one call that loads again. */
export interface VersionedLoad<T> {
  /** `loading` until the first answer, `failed` when the latest load failed, `ready` once an answer is in. */
  readonly state: Signal<'loading' | 'failed' | 'ready'>;
  /** The latest answer; it stays in place while a later load is under way or has failed. */
  readonly value: Signal<T | undefined>;
  /** Loads once more, for the failure notice's "Try again". It settles when that load has. */
  readonly reload: () => Promise<void>;
}

/**
 * Loads through `load` when the component starts and whenever the frame's applied state version moves, and only then. A load that a
 * later one has overtaken drops its answer and its failure. Call it from an injection context, such as a component's constructor
 * or field initializer.
 */
export function versionedLoad<T>(load: () => Promise<T>): VersionedLoad<T> {
  const frame = inject(Frame);
  const state = signal<'loading' | 'failed' | 'ready'>('loading');
  const value = signal<T | undefined>(undefined);
  let requests = 0;

  const run = async (): Promise<void> => {
    const request = (requests += 1);
    try {
      const answer = await load();
      if (request !== requests) return;
      value.set(answer);
      state.set('ready');
    } catch {
      if (request === requests) state.set('failed');
    }
  };

  effect(() => {
    frame.version();
    untracked(() => void run());
  });

  return { state: state.asReadonly(), value: value.asReadonly(), reload: run };
}
