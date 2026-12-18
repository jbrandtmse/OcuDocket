import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { Job } from '../../generated/api';
import { strings } from '../../generated/strings';
import { readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { Guide } from '../guide/guide-state';
import { ChangedFigures } from '../shell/changed-figures';
import { Frame } from '../shell/frame';
import { NEXT_STEP_UID } from '../shell/next-step';
import { PRESS_LIMIT_MS, PressLock } from '../shell/press-lock';
import { Session } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { ConfirmPress } from './confirm-press';
import { JobRowComponent } from './job-row.component';

// DW-370 for Confirm: a press that gets no answer 65 s after it was sent lets the lock go, shows the no-answer-yet notice in the job's
// row with Confirm offered again, and is never sent again; whatever it answers later changes nothing.

const job: Job = (stripAnswers(readContract('strip')).noAsk.data.jobs as Job[]).find((candidate) => candidate.confirm && !candidate.asksFirst) as Job;

const stubs = {
  confirmJob: vi.fn(),
  frame: {
    changesStopped: signal(false),
    guideOn: signal(false),
    version: signal<string | null>('1-0'),
    pause: vi.fn(() => vi.fn()),
    pressStarted: vi.fn(),
    refresh: vi.fn(),
    features: signal<readonly string[]>(['strip']),
  },
};

beforeEach(() => {
  vi.useFakeTimers();
  stubs.confirmJob.mockReset();
  stubs.frame.pressStarted.mockReset();
  stubs.frame.refresh.mockReset();
  TestBed.configureTestingModule({
    providers: [
      provideRouter([], withHashLocation()),
      { provide: ShellApi, useValue: { confirmJob: stubs.confirmJob, getJobRows: vi.fn() } },
      { provide: Frame, useValue: stubs.frame },
      { provide: Session, useValue: { status: signal(null) } },
      { provide: Guide, useValue: { report: vi.fn() } },
      { provide: NEXT_STEP_UID, useValue: signal<string | null>(null) },
    ],
  });
});

afterEach(() => {
  vi.useRealTimers();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();

describe('a Confirm that never answers', () => {
  it('lets the lock go at 65 s and not before, sends once, and shows the no-answer-yet view in its row', async () => {
    let settle: (value: unknown) => void = () => undefined;
    stubs.confirmJob.mockImplementation(() => new Promise((resolve) => (settle = resolve)));
    const press = TestBed.inject(ConfirmPress);
    const lock = TestBed.inject(PressLock);
    press.confirm(job, false, 0);
    await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS - 1);
    expect(lock.busy()).toBe(true);
    expect(press.viewFor(job.uid)?.kind).toBe('progress');
    await vi.advanceTimersByTimeAsync(1);
    expect(lock.busy()).toBe(false);
    expect(press.viewFor(job.uid)).toEqual({ kind: 'no-answer-yet' });
    expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    settle({ data: { outcome: 'applied', sentence: 'late', effect: [], moved: [{ id: 'late' }], remaining: '', logEntry: null, stateVersion: '9' } });
    await vi.advanceTimersByTimeAsync(0);
    expect(press.viewFor(job.uid)).toEqual({ kind: 'no-answer-yet' });
    expect(TestBed.inject(ChangedFigures).kpis().size).toBe(0);
    expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
  });

  it('shows the notice in the job row with Confirm offered again', async () => {
    stubs.confirmJob.mockImplementation(() => new Promise(() => undefined));
    const press = TestBed.inject(ConfirmPress);
    const lock = TestBed.inject(PressLock);
    press.confirm(job, false, 0);
    await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS);
    const fixture = TestBed.createComponent(JobRowComponent);
    fixture.componentRef.setInput('job', job);
    fixture.componentRef.setInput('press', press.viewFor(job.uid));
    fixture.componentRef.setInput('busy', lock.busy());
    fixture.detectChanges();
    const host = fixture.nativeElement as HTMLElement;
    const notice = host.querySelector('ocu-confirm-notice ocu-result-notice');
    expect(notice?.getAttribute('data-tone')).toBe('warning');
    expect(words(notice as Element)).toBe(strings['press.notice.no-answer-yet']);
    expect(host.querySelector('ocu-confirm-notice ocu-failure-notice')).toBeNull();
    expect(host.querySelector('.side button')).not.toBeNull();
    press.confirm(job, false, 0);
    expect(stubs.confirmJob).toHaveBeenCalledTimes(2);
  });
});
