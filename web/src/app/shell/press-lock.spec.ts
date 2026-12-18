import { TestBed } from '@angular/core/testing';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { PRESS_LIMIT_MS, PressLock } from './press-lock';

describe('PressLock', () => {
  it('gives one hold at a time and frees it on release', () => {
    const lock = TestBed.inject(PressLock);
    const release = lock.take();
    expect(release).not.toBeNull();
    expect(lock.busy()).toBe(true);
    expect(lock.take()).toBeNull();
    release?.();
    expect(lock.busy()).toBe(false);
  });

  it('lets a release that is called again leave a later hold alone', () => {
    const lock = TestBed.inject(PressLock);
    const first = lock.take();
    first?.();
    const second = lock.take();
    expect(second).not.toBeNull();
    first?.();
    expect(lock.busy()).toBe(true);
    second?.();
    expect(lock.busy()).toBe(false);
  });

  describe('run', () => {
    beforeEach(() => vi.useFakeTimers());
    afterEach(() => vi.useRealTimers());

    const never = (): { readonly promise: Promise<string>; readonly settle: (value: string) => void } => {
      let settle: (value: string) => void = () => undefined;
      const promise = new Promise<string>((resolve) => (settle = resolve));
      return { promise, settle };
    };

    it('answers busy without calling while the lock is held', async () => {
      const lock = TestBed.inject(PressLock);
      const release = lock.take();
      const call = vi.fn(() => Promise.resolve('x'));
      expect(await lock.run(call)).toEqual({ kind: 'busy' });
      expect(call).not.toHaveBeenCalled();
      release?.();
    });

    it('holds the lock while the call is out and answers with its value', async () => {
      const lock = TestBed.inject(PressLock);
      const held = never();
      const call = vi.fn(() => held.promise);
      const run = lock.run(call);
      expect(lock.busy()).toBe(true);
      held.settle('yes');
      expect(await run).toEqual({ kind: 'answered', value: 'yes' });
      expect(lock.busy()).toBe(false);
      expect(call).toHaveBeenCalledTimes(1);
    });

    it('answers a rejection, or a call that throws, as an error and lets go', async () => {
      const lock = TestBed.inject(PressLock);
      const boom = new Error('boom');
      expect(await lock.run(() => Promise.reject(boom))).toEqual({ kind: 'error', error: boom });
      expect(lock.busy()).toBe(false);
      expect(
        await lock.run(() => {
          throw boom;
        }),
      ).toEqual({ kind: 'error', error: boom });
      expect(lock.busy()).toBe(false);
    });

    it('releases a call that never settles at the limit and not a moment before', async () => {
      const lock = TestBed.inject(PressLock);
      const call = vi.fn(() => never().promise);
      let ended = false;
      const run = lock.run(call).then((value) => {
        ended = true;
        return value;
      });
      await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS - 1);
      expect(ended).toBe(false);
      expect(lock.busy()).toBe(true);
      await vi.advanceTimersByTimeAsync(1);
      expect(await run).toEqual({ kind: 'no-answer-yet' });
      expect(lock.busy()).toBe(false);
      expect(PRESS_LIMIT_MS).toBe(65_000);
      expect(call).toHaveBeenCalledTimes(1);
    });

    it('ignores a call that settles after the limit, and keeps a later hold', async () => {
      const lock = TestBed.inject(PressLock);
      const held = never();
      const run = lock.run(() => held.promise);
      await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS);
      expect(await run).toEqual({ kind: 'no-answer-yet' });
      const next = lock.take();
      expect(next).not.toBeNull();
      held.settle('late');
      await vi.advanceTimersByTimeAsync(0);
      expect(lock.busy()).toBe(true);
      next?.();
      expect(lock.busy()).toBe(false);
    });

    it('stops the timer when the call settles first', async () => {
      const lock = TestBed.inject(PressLock);
      await lock.run(() => Promise.resolve(1));
      expect(vi.getTimerCount()).toBe(0);
    });
  });
});
