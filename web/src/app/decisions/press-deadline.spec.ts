import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { Decision } from '../../generated/api';
import { strings } from '../../generated/strings';
import { decisionAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { Guide } from '../guide/guide-state';
import { ChangedFigures } from '../shell/changed-figures';
import { Frame } from '../shell/frame';
import { PRESS_LIMIT_MS, PressLock } from '../shell/press-lock';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { Session } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { ApprovePress } from './approve-press';
import { DecisionDetailComponent } from './decision-detail.component';
import { OptionBlockComponent } from './option-block.component';

// DW-370 for Approve: a press that gets no answer 65 s after it was sent lets the lock go, shows the no-answer-yet notice in the
// option's block with Approve offered again, and is never sent again; whatever it answers later changes nothing.

const decision: Decision = decisionAnswers(readContract('decisions')).open.data;
const option = decision.options.find((candidate) => !candidate.asksFirst) ?? decision.options[0];

const stubs = {
  approveDecision: vi.fn(),
  frame: { changesStopped: signal(false), pressStarted: vi.fn(), refresh: vi.fn(), features: signal<readonly string[]>(['decisions']) },
};

beforeEach(() => {
  vi.useFakeTimers();
  stubs.approveDecision.mockReset();
  stubs.frame.pressStarted.mockReset();
  stubs.frame.refresh.mockReset();
  TestBed.configureTestingModule({
    providers: [
      provideRouter([], withHashLocation()),
      { provide: ShellApi, useValue: { approveDecision: stubs.approveDecision } },
      { provide: Frame, useValue: stubs.frame },
      { provide: Session, useValue: { status: signal(null) } },
      { provide: Guide, useValue: { report: vi.fn() } },
      { provide: ScrollKeeper, useValue: { toHome: vi.fn(() => Promise.resolve()) } },
    ],
  });
});

afterEach(() => {
  vi.useRealTimers();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();

describe('an Approve that never answers', () => {
  it('lets the lock go at 65 s and not before, sends once, and shows the no-answer-yet view in its block', async () => {
    let settle: (value: unknown) => void = () => undefined;
    stubs.approveDecision.mockImplementation(() => new Promise((resolve) => (settle = resolve)));
    const press = TestBed.inject(ApprovePress);
    const lock = TestBed.inject(PressLock);
    press.approve(decision, option.id);
    await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS - 1);
    expect(lock.busy()).toBe(true);
    expect(press.pressFor(decision.uid)?.view.kind).toBe('progress');
    await vi.advanceTimersByTimeAsync(1);
    expect(lock.busy()).toBe(false);
    expect(press.pressFor(decision.uid)?.view).toEqual({ kind: 'no-answer-yet' });
    expect(stubs.approveDecision).toHaveBeenCalledTimes(1);
    // A late answer changes nothing: no mark, no refresh, no second send.
    settle({ data: { outcome: 'applied', sentence: 'late', effect: [], moved: [{ id: 'late' }], remaining: '', logEntry: null, stateVersion: '9' } });
    await vi.advanceTimersByTimeAsync(0);
    expect(press.pressFor(decision.uid)?.view).toEqual({ kind: 'no-answer-yet' });
    expect(TestBed.inject(ChangedFigures).kpis().size).toBe(0);
    expect(stubs.frame.refresh).not.toHaveBeenCalled();
    expect(stubs.approveDecision).toHaveBeenCalledTimes(1);
  });

  it('shows the notice in the block with Approve offered again, and a press after it is a new press', async () => {
    stubs.approveDecision.mockImplementation(() => new Promise(() => undefined));
    const press = TestBed.inject(ApprovePress);
    press.approve(decision, option.id);
    await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS);
    const fixture = TestBed.createComponent(OptionBlockComponent);
    fixture.componentRef.setInput('option', option);
    fixture.componentRef.setInput('group', 'press-deadline');
    fixture.componentRef.setInput('selected', true);
    fixture.componentRef.setInput('approvable', true);
    fixture.componentRef.setInput('press', press.pressFor(decision.uid)?.view ?? null);
    fixture.detectChanges();
    const host = fixture.nativeElement as HTMLElement;
    const notice = host.querySelector('ocu-result-notice');
    expect(notice?.getAttribute('data-tone')).toBe('warning');
    expect(words(notice as Element)).toBe(strings['press.notice.no-answer-yet']);
    expect(notice?.closest('ocu-status')?.getAttribute('role')).toBe('status');
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(host.querySelector('ocu-button-primary button')).not.toBeNull();
    press.approve(decision, option.id);
    expect(stubs.approveDecision).toHaveBeenCalledTimes(2);
  });

  it('offers Approve again on the opened decision once the no-answer-yet notice stands, and not while the press is in progress', async () => {
    stubs.approveDecision.mockImplementation(() => new Promise(() => undefined));
    const press = TestBed.inject(ApprovePress);
    press.approve(decision, option.id);
    const fixture = TestBed.createComponent(DecisionDetailComponent);
    fixture.componentRef.setInput('decision', decision);
    fixture.componentRef.setInput('press', press.pressFor(decision.uid));
    fixture.detectChanges();
    const host = fixture.nativeElement as HTMLElement;
    expect(press.pressFor(decision.uid)?.view.kind).toBe('progress');
    expect(host.querySelector('ocu-result-notice')).toBeNull();
    await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS);
    fixture.componentRef.setInput('press', press.pressFor(decision.uid));
    fixture.detectChanges();
    expect(press.pressFor(decision.uid)?.view.kind).toBe('no-answer-yet');
    expect(words(host.querySelector('ocu-result-notice') as Element)).toBe(strings['press.notice.no-answer-yet']);
    expect(host.querySelector('ocu-button-primary button')).not.toBeNull();
  });
});
