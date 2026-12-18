import { TestBed } from '@angular/core/testing';
import { describe, expect, it } from 'vitest';

import { StripAnswer } from './strip-answer';
import { served, settle, stripWith, stubs, useStripHooks } from './strip.spec-setup';

// Tier 1 of the strip's shared load: while the strip is on screen its one load stands in the root StripAnswer, with the answer the
// strip drew, and it is cleared when the strip leaves. The shared stubs and helpers are in strip.spec-setup.ts.

useStripHooks();

describe('the strip\'s shared load', () => {
  it('is empty before the strip is on screen', () => {
    expect(TestBed.inject(StripAnswer).current()).toBeUndefined();
  });

  it('holds the strip\'s own load while the strip is mounted, with the answer it drew and no second call', async () => {
    const { fixture } = await stripWith(served('mustShip'));
    const load = TestBed.inject(StripAnswer).current();
    expect(load).toBeDefined();
    expect(load?.state()).toBe('ready');
    expect(load?.value()?.jobs.map((job) => job.uid)).toEqual(served('mustShip').data.jobs.map((job) => job.uid));
    expect(stubs.getStrip).toHaveBeenCalledTimes(1);
    await settle(fixture);
    expect(TestBed.inject(StripAnswer).current()).toBe(load);
  });

  it('follows a new answer the strip loads when the state version moves', async () => {
    const { fixture } = await stripWith(served('mustShip'));
    const load = TestBed.inject(StripAnswer).current();
    stubs.getStrip.mockImplementation(() => Promise.resolve(served('jobLeft')));
    stubs.frame.version.set('1-1');
    await settle(fixture);
    expect(stubs.getStrip).toHaveBeenCalledTimes(2);
    expect(TestBed.inject(StripAnswer).current()).toBe(load);
    expect(load?.value()?.jobs.map((job) => job.kind)).not.toContain('remove-expired-stock');
  });

  it('clears when the strip is destroyed', async () => {
    const { fixture } = await stripWith();
    expect(TestBed.inject(StripAnswer).current()).toBeDefined();
    fixture.destroy();
    expect(TestBed.inject(StripAnswer).current()).toBeUndefined();
  });

  it('is not cleared by a strip that has been replaced by a later one', async () => {
    const first = await stripWith();
    const second = await stripWith();
    const load = TestBed.inject(StripAnswer).current();
    first.fixture.destroy();
    expect(TestBed.inject(StripAnswer).current()).toBe(load);
    second.fixture.destroy();
    expect(TestBed.inject(StripAnswer).current()).toBeUndefined();
  });
});
