import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { Decision, Job } from '../../generated/api';
import { guideSteps } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { confirmAnswers, decisionAnswers, pressAnswers, readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { ApprovePress } from '../decisions/approve-press';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { Session } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { ConfirmPress } from '../strip/confirm-press';
import { GUIDE_EVENT } from './events';
import { Guide } from './guide-state';
import { GuideStripComponent } from './guide-strip.component';
import { stripSteps } from './steps';

// Tier 1 of the finish through the real senders: the real `ApprovePress` and `ConfirmPress` answer from a stubbed `ShellApi` with the
// contract's fixtures and report into the real `Guide` with the real generated steps; the finish paragraph of the real strip shows
// the variant the recorded result selects. Every figure, title and sentence is read from the fixtures and the catalog.

const presses = pressAnswers(readContract('decisions'));
const confirms = confirmAnswers(readContract('strip'));
const decision: Decision = decisionAnswers(readContract('decisions')).open.data;
const job: Job = stripAnswers(readContract('strip')).mustShip.data.jobs[0];

interface Served {
  readonly data: { readonly sentence: string; readonly effect: readonly { name: string; before: { text: string }; after: { text: string } }[] };
}

const FEATURES = [...new Set([...guideSteps.map((step) => step.feature), 'decisions', 'strip', 'log'])];
const status = (resetNumber: number) => ({
  asOf: '2026-12-11',
  asOfText: 'Friday, December 11, 2026',
  dataset: 'd',
  stateVersion: '1-0',
  data: { stateVersion: '1-0', capturedAt: null, resetNumber, restoredAt: null, startsFreshAt: null, changesStopped: false, serverTime: '2026-12-11T15:00:00Z', features: FEATURES },
});

const api = { approveDecision: vi.fn(), confirmJob: vi.fn() };
const keeper = { toHome: vi.fn(() => Promise.resolve()) };
const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const eventOf = (step: { event: string | readonly string[] }): string => (typeof step.event === 'string' ? step.event : step.event[0]);

describe('the finish after the real Approve and Confirm', () => {
  let guide: Guide;
  let session: Session;

  beforeEach(() => {
    api.approveDecision.mockReset();
    api.confirmJob.mockReset();
    TestBed.configureTestingModule({
      providers: [
        provideRouter([], withHashLocation()),
        { provide: ScrollKeeper, useValue: keeper },
        { provide: ShellApi, useValue: api },
      ],
    });
    session = TestBed.inject(Session);
    session.status.set(status(1));
    guide = TestBed.inject(Guide);
    guide.runAgain();
  });

  afterEach(() => {
    guide.runAgain();
  });

  /** Opens step 1 and presses the Approve of `optionId`, agreeing to a large amount, until the action has been applied. */
  async function approve(optionId: string, answer: unknown): Promise<void> {
    api.approveDecision.mockResolvedValue(structuredClone(answer));
    guide.report(GUIDE_EVENT.decisionOpen, { uid: decision.uid, title: decision.title, state: 'open', hasNotes: false });
    const press = TestBed.inject(ApprovePress);
    press.approve(decision, optionId);
    if (press.asking() !== null) press.agree();
    await vi.waitFor(() => expect(Object.hasOwn(guide.done(), 'try-approve')).toBe(true));
  }

  /** Opens a job's rows and presses Confirm, agreeing to a large amount, until the action has been applied. */
  async function confirm(answer: unknown): Promise<void> {
    api.confirmJob.mockResolvedValue(structuredClone(answer));
    guide.report(GUIDE_EVENT.jobRowsOpen, { uid: job.uid, title: job.title });
    const press = TestBed.inject(ConfirmPress);
    press.confirm(job, true, 0);
    if (press.asking() !== null) press.agree();
    await vi.waitFor(() => expect(Object.hasOwn(guide.done(), 'try-approve')).toBe(true));
  }

  /** Opens the log and checks the four tasks, then reads the finish paragraph of the real strip. */
  async function finishOf(): Promise<string> {
    guide.report(GUIDE_EVENT.logOpen);
    for (const step of stripSteps(guideSteps, FEATURES).filter((found) => found.number > 4)) guide.report(eventOf(step), { compared: true, matches: true });
    const fixture: ComponentFixture<GuideStripComponent> = TestBed.createComponent(GuideStripComponent);
    TestBed.tick();
    fixture.detectChanges();
    await fixture.whenStable();
    expect(guide.finished()).toBe(true);
    return words((fixture.nativeElement as HTMLElement).querySelector('.summary') as Element);
  }

  const figureLine = (answer: Served): string => {
    const first = answer.data.effect[0];
    return `${first.name} went from ${first.before.text} to ${first.after.text}.`;
  };
  const noEffect = (answer: unknown): Served => {
    const copy = structuredClone(answer) as { data: { effect: unknown[] } };
    copy.data.effect = [];
    return copy as unknown as Served;
  };

  it('says an approved decision with its figure, and that the choice is in the decision log', async () => {
    await approve('cancel', presses.applied);
    const summary = await finishOf();
    expect(summary.startsWith(`You approved "${decision.title}". ${figureLine(presses.applied as Served)} ${strings['guide-part-one.finish.log-choice']}`)).toBe(true);
    expect(summary.split(strings['guide.finish.rules']).length - 1).toBe(1);
    expect(summary).not.toContain(strings['guide.finish.part-two']);
  });

  it('says a leave-as-is choice as kept things, with no figure', async () => {
    await approve('keep', presses.recorded);
    const summary = await finishOf();
    expect(summary.startsWith(`You approved "${decision.title}" and kept things as they are. ${strings['guide-part-one.finish.log-choice']}`)).toBe(true);
  });

  it('says an approved decision whose result names no figure with the result\'s own sentence', async () => {
    const answer = noEffect(presses.applied);
    await approve('cancel', answer);
    const summary = await finishOf();
    expect(summary.startsWith(`You approved "${decision.title}". ${answer.data.sentence} ${strings['guide-part-one.finish.log-choice']}`)).toBe(true);
  });

  it('says a confirmed job with its figure, and that it is in the decision log', async () => {
    await confirm(confirms.withMoved);
    const summary = await finishOf();
    expect(summary.startsWith(`You confirmed "${job.title}". ${figureLine(confirms.withMoved as Served)} ${strings['guide-part-one.finish.log-job']}`)).toBe(true);
    expect(summary.split(strings['guide.finish.rules']).length - 1).toBe(1);
  });

  it('says a confirmed job whose result names no figure with the result\'s own sentence, which names the job once', async () => {
    const answer = noEffect(confirms.applied);
    await confirm(answer);
    const summary = await finishOf();
    expect(summary.startsWith(`${answer.data.sentence} ${strings['guide-part-one.finish.log-job']}`)).toBe(true);
    expect(summary.split(`"${job.title}"`).length - 1, 'the job is named once').toBe(1);
  });

  it('puts the fresh-list sentence in place of the log sentence when the reset number has moved since the action', async () => {
    await approve('cancel', presses.applied);
    session.status.set(status(2));
    const summary = await finishOf();
    expect(summary).toContain(`You approved "${decision.title}". ${figureLine(presses.applied as Served)} ${strings['guide-part-one.finish.fresh']}`);
    expect(summary).not.toContain(strings['guide-part-one.finish.log-choice']);
  });
});
