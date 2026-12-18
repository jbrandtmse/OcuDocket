import { ComponentFixture, TestBed } from '@angular/core/testing';
import { describe, expect, it, vi } from 'vitest';

import { ApiError } from '../../generated/api';
import { strings } from '../../generated/strings';
import { confirmAnswers, pressAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { ChangedFigures } from '../shell/changed-figures';
import { PRESS_LIMIT_MS } from '../shell/press-lock';
import { fill } from '../shell/text.pipe';
import { ConfirmNoticeComponent, confirmWords } from './confirm-notice.component';
import { ConfirmView } from './confirm-press';
import { JOB, all, confirmOf, deferred, jobRow, one, served, settle, stripWith, stubs, useStripHooks, words } from './strip.spec-setup';

// DW-547 (U-192): a Confirm result for a job that has left the strip is announced by the strip's container region, the node that
// stands first in `.rows` from the first render, and by no other live region. Tier 1, with the Confirm held at a gate. Under jsdom,
// which applies no component stylesheet.

useStripHooks();

const confirms = confirmAnswers(readContract('strip'));
const presses = pressAnswers(readContract('decisions'));
const SENTENCE = confirms.withMoved.data.sentence as string;
const [MOVED] = confirms.withMoved.data.effect as { name: string; before: { text: string }; after: { text: string } }[];
const EXPIRED = fill(strings['press.notice.effect-spoken'], { name: MOVED.name, before: MOVED.before.text, after: MOVED.after.text });

type Opened = Awaited<ReturnType<typeof stripWith>>;
const containerOf = (opened: Opened): HTMLElement => one(opened.host, '.rows > ocu-status');
const liveRegions = (root: ParentNode): HTMLElement[] => all(root, '[role="status"], [aria-live]');
const moveVersion = async (opened: Opened, version: string): Promise<void> => {
  stubs.frame.version.set(version);
  await settle(opened.fixture);
};
const stripNow = (name: Parameters<typeof served>[0], noJobs = false): void => {
  stubs.getStrip.mockImplementation(() => {
    const answer = served(name);
    if (noJobs) answer.data.jobs = [];
    return Promise.resolve(answer);
  });
};

/** Presses Confirm on the job that asks nothing first, holds the answer, then lets the strip serve the job as gone (with no job at all when `noJobs`, so the notice stands after the last row). */
async function leaveDuringCall(noJobs = false): Promise<{ opened: Opened; container: HTMLElement; held: ReturnType<typeof deferred<{ data: unknown }>> }> {
  stubs.frame.features.set(['decisions', 'strip', 'log']);
  const held = deferred<{ data: unknown }>();
  stubs.confirmJob.mockImplementation(() => held.promise);
  const opened = await stripWith(served('noAsk'));
  const container = containerOf(opened);
  expect([container.getAttribute('role'), container.getAttribute('aria-live')]).toEqual(['status', 'polite']);
  confirmOf(jobRow(opened.host, JOB))!.click();
  await settle(opened.fixture);
  expect(one(opened.host, 'ocu-job-row ocu-progress-line')).not.toBeNull();
  stripNow('jobLeft', noJobs);
  await moveVersion(opened, '2-0');
  expect(one(opened.host, 'ocu-confirm-notice.alone ocu-progress-line')).not.toBeNull();
  expect(words(container)).toBe('');
  return { opened, container, held };
}

function expectAnnounced(opened: Opened, container: HTMLElement, expected: readonly string[]): void {
  expect(containerOf(opened)).toBe(container);
  expect(opened.host.querySelector('.rows')?.firstElementChild).toBe(container);
  expect(container.getAttribute('role')).toBe('status');
  for (const text of expected) expect(words(container)).toContain(text);
  const alone = one(opened.host, 'ocu-confirm-notice.alone');
  expect(alone.hasAttribute('role') || alone.hasAttribute('aria-live') || liveRegions(alone).length > 0).toBe(false);
  expect(liveRegions(opened.host).filter((region) => region !== container && region.contains(alone))).toEqual([]);
  const holders = liveRegions(opened.host).filter((region) => words(region).includes(expected[0]));
  expect(holders).toEqual([container]);
}

describe('a Confirm result for a job that left during the call', () => {
  it('is spoken by the container region from before the press, with the effect lines, and by no other', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.resolve(structuredClone(confirms.withMoved));
    await settle(opened.fixture);
    expectAnnounced(opened, container, [SENTENCE, EXPIRED]);
    expect(words(one(container, '.spoken'))).toBe(words(container));
    expect(words(one(opened.host, 'ocu-confirm-notice.alone'))).toContain(SENTENCE);
    expect(opened.host.querySelectorAll('ocu-confirm-notice.alone ocu-result-notice')).toHaveLength(1);
  });

  it('is spoken by the container region when the notice stands after the last row', async () => {
    const { opened, container, held } = await leaveDuringCall(true);
    expect(Array.from(one(opened.host, '.rows').children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-status', 'ocu-confirm-notice', 'ocu-warning-row']);
    held.resolve(structuredClone(confirms.withMoved));
    await settle(opened.fixture);
    expectAnnounced(opened, container, [SENTENCE, EXPIRED]);
  });

  it('is spoken for the refusal', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.reject(new ApiError(presses.errorStatus.refused, presses.refused.code));
    await settle(opened.fixture);
    expectAnnounced(opened, container, [strings['common.error.not-open']]);
  });

  it('is spoken for the not-ready refusal, in the words of the visible notice', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.reject(new ApiError(presses.errorStatus.notReady, presses.notReady.code));
    await settle(opened.fixture);
    expectAnnounced(opened, container, [strings['common.error.not-ready']]);
    expect(words(container)).not.toContain(strings['common.error.not-open']);
    expect(words(one(opened.host, 'ocu-confirm-notice.alone'))).toBe(strings['common.error.not-ready']);
  });

  it('is spoken for a failed outcome', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.resolve(structuredClone(confirms.failed));
    await settle(opened.fixture);
    expectAnnounced(opened, container, [strings['shell.failure.message']]);
    expect(words(container)).not.toContain(strings['shell.failure.no-answer']);
  });

  it('is spoken for no answer, with the decision-log sentence', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.reject(new ApiError(500, 'internal'));
    await settle(opened.fixture);
    expectAnnounced(opened, container, [strings['shell.failure.message'], strings['shell.failure.no-answer']]);
  });

  it('is spoken for no outcome, with the decision-log sentence and not the failure words', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.reject(new ApiError(presses.errorStatus.noOutcome, presses.noOutcome.code));
    await settle(opened.fixture);
    expectAnnounced(opened, container, [strings['press.notice.no-outcome'], strings['shell.failure.no-answer']]);
    expect(words(container)).not.toContain(strings['shell.failure.message']);
  });

  it('is spoken for no answer yet, 65 s after the press', async () => {
    stubs.frame.features.set(['decisions', 'strip', 'log']);
    stubs.confirmJob.mockImplementation(() => deferred<{ data: unknown }>().promise);
    const opened = await stripWith(served('noAsk'));
    const container = containerOf(opened);
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    const flush = async (): Promise<void> => {
      await vi.advanceTimersByTimeAsync(0);
      opened.fixture.detectChanges();
    };
    confirmOf(jobRow(opened.host, JOB))!.click();
    await flush();
    stripNow('jobLeft');
    stubs.frame.version.set('2-0');
    await flush();
    await flush();
    expect(one(opened.host, 'ocu-confirm-notice.alone ocu-progress-line')).not.toBeNull();
    expect(words(container)).toBe('');
    await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS);
    opened.fixture.detectChanges();
    expectAnnounced(opened, container, [strings['press.notice.no-answer-yet']]);
    vi.useRealTimers();
  });

  it('goes when the next action starts, and the container is empty again', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.resolve(structuredClone(confirms.withMoved));
    await settle(opened.fixture);
    expect(words(container)).toContain(SENTENCE);
    TestBed.inject(ChangedFigures).actionStarted();
    await settle(opened.fixture);
    expect(opened.host.querySelector('ocu-confirm-notice')).toBeNull();
    expect(words(container)).toBe('');
    expect(containerOf(opened)).toBe(container);
  });

  it('shows the failure notice in the container, and no twin, when the strip cannot be read again', async () => {
    const { opened, container, held } = await leaveDuringCall();
    held.resolve(structuredClone(confirms.withMoved));
    await settle(opened.fixture);
    stubs.getStrip.mockImplementation(() => Promise.reject(new Error('down')));
    await moveVersion(opened, '3-0');
    expect(container.querySelector('ocu-failure-notice')).not.toBeNull();
    expect(container.querySelector('.spoken')).toBeNull();
    expect(words(container)).not.toContain(SENTENCE);
  });
});

describe('a Confirm result for a job still in the strip', () => {
  it('is announced by the row only: the container stays empty after the answer and once the job has left', async () => {
    const held = deferred<{ data: unknown }>();
    stubs.confirmJob.mockImplementation(() => held.promise);
    const opened = await stripWith(served('noAsk'));
    const container = containerOf(opened);
    confirmOf(jobRow(opened.host, JOB))!.click();
    await settle(opened.fixture);
    held.resolve(structuredClone(confirms.withMoved));
    await settle(opened.fixture);
    expect(words(one(jobRow(opened.host, JOB), 'ocu-confirm-notice'))).toContain(SENTENCE);
    expect(words(container)).toBe('');
    stripNow('jobLeft');
    await moveVersion(opened, '2-0');
    expect(words(one(opened.host, 'ocu-confirm-notice.alone'))).toContain(SENTENCE);
    expect(words(container)).toBe('');
    expect(liveRegions(one(opened.host, 'ocu-confirm-notice.alone'))).toEqual([]);
    expect(containerOf(opened)).toBe(container);
  });
});

describe('the twin\'s words', () => {
  const applied = (lead: 'done' | 'recorded', remaining: string): ConfirmView => ({
    kind: 'applied',
    notice: { kind: 'applied', lead, sentence: SENTENCE, effect: structuredClone([MOVED]) as never, remaining },
  });
  const progress: ConfirmView = { kind: 'progress', served: 'Removing 7 lots\u2026' };
  const views: [string, ConfirmView][] = [
    ['applied with effect lines and remaining', applied('done', 'Three decisions are left.')],
    ['applied with no remaining', applied('done', '')],
    ['recorded', applied('recorded', '')],
    ['refused', { kind: 'refused' }],
    ['failed', { kind: 'failed' }],
    ['no-answer', { kind: 'no-answer' }],
    ['no-answer-yet', { kind: 'no-answer-yet' }],
    ['no-outcome', { kind: 'no-outcome' }],
  ];

  /** The visible notice's words: its hidden parts, links and buttons left out, a paragraph's end read as a space, white space as one space. */
  const visibleWords = (host: HTMLElement): string => {
    const copy = host.cloneNode(true) as HTMLElement;
    for (const node of all(copy, '[aria-hidden="true"], a, button')) node.remove();
    for (const paragraph of all(copy, 'p')) paragraph.append(' ');
    return words(copy);
  };

  async function render(mode: 'row' | 'spoken', before: ConfirmView, view: ConfirmView): Promise<HTMLElement> {
    const fixture: ComponentFixture<ConfirmNoticeComponent> = TestBed.createComponent(ConfirmNoticeComponent);
    fixture.componentRef.setInput('mode', mode);
    fixture.componentRef.setInput('view', before);
    fixture.componentRef.setInput('retry', () => undefined);
    await settle(fixture);
    fixture.componentRef.setInput('view', view);
    await settle(fixture);
    return fixture.nativeElement as HTMLElement;
  }

  for (const [name, view] of views) {
    it(`equal the visible notice's words for ${name}`, async () => {
      stubs.frame.features.set(['decisions', 'strip', 'log']);
      const spoken = await render('spoken', progress, view);
      const row = await render('row', progress, view);
      expect(words(spoken)).toBe(confirmWords(view, '/log'));
      expect(words(spoken)).not.toBe('');
      expect(words(spoken)).toBe(visibleWords(row));
      expect(row.querySelector('[role="status"], [aria-live]')).not.toBeNull();
      expect(spoken.querySelector('[role], [aria-live], a, button')).toBeNull();
    });
  }

  // The visible no-answer notice shows its decision-log sentence only while the status lists the `log` feature, so the twin says it
  // only then too: it never says a sentence the notice does not show (U-192).
  it('equal the visible notice\'s words for no-answer while the log feature is off', async () => {
    stubs.frame.features.set(['decisions', 'strip']);
    const view: ConfirmView = { kind: 'no-answer' };
    const spoken = await render('spoken', progress, view);
    const row = await render('row', progress, view);
    expect(words(row)).not.toContain(strings['shell.failure.no-answer']);
    expect(words(spoken)).toBe(visibleWords(row));
    expect(words(spoken)).not.toContain(strings['shell.failure.no-answer']);
  });

  // The no-outcome notice shows its decision-log sentence only while the status lists the `log` feature, and the twin says it only then too.
  it('equal the visible notice\'s words for no-outcome while the log feature is off', async () => {
    stubs.frame.features.set(['decisions', 'strip']);
    const view: ConfirmView = { kind: 'no-outcome' };
    const spoken = await render('spoken', progress, view);
    const row = await render('row', progress, view);
    expect(words(row)).toContain(strings['press.notice.no-outcome']);
    expect(words(row)).not.toContain(strings['shell.failure.no-answer']);
    expect(words(spoken)).toBe(visibleWords(row));
    expect(words(spoken)).toBe(strings['press.notice.no-outcome']);
  });

  it('speaks nothing for the first view it sees, and nothing while the call runs', async () => {
    const result = await render('spoken', views[0][1], views[0][1]);
    expect(words(result)).toBe('');
    expect(confirmWords({ kind: 'progress', served: 'x' }, '/log')).toBeNull();
    const waiting = await render('spoken', { kind: 'progress', served: 'a' }, { kind: 'progress', served: 'b' });
    expect(words(waiting)).toBe('');
  });

  it('speaks nothing for the first view it sees when the status lists other features later', async () => {
    stubs.frame.features.set(['decisions', 'strip', 'log']);
    const fixture: ComponentFixture<ConfirmNoticeComponent> = TestBed.createComponent(ConfirmNoticeComponent);
    fixture.componentRef.setInput('mode', 'spoken');
    fixture.componentRef.setInput('view', { kind: 'no-answer' } satisfies ConfirmView);
    fixture.componentRef.setInput('retry', () => undefined);
    await settle(fixture);
    stubs.frame.features.set(['decisions', 'strip']);
    await settle(fixture);
    expect(words(fixture.nativeElement as HTMLElement)).toBe('');
  });
});
