import { describe, expect, it } from 'vitest';

import { strings } from '../../generated/strings';
import { Decision, Job } from '../../generated/api';
import { confirmAnswers, decisionAnswers, pressAnswers, readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { fill } from '../shell/text.pipe';
import { partOneFinish } from './part1-finish';
import type { GuideLine, GuideRecord } from './steps';

// Tier 1 of Part 1's finish sentences: every variant the recorded result selects, the fresh-list sentence, and the records that give
// no line. The records are built as `ApprovePress` and `ConfirmPress` build the detail they report, from the contract's fixtures: the
// opened decision, the strip's job and their answers. No title, figure or sentence is typed here, and each expected text is the
// catalog's wording filled with the fixture's own values.

const presses = pressAnswers(readContract('decisions'));
const confirms = confirmAnswers(readContract('strip'));
const decision: Decision = decisionAnswers(readContract('decisions')).open.data;
const job: Job = stripAnswers(readContract('strip')).mustShip.data.jobs[0];

interface Served {
  readonly data: { readonly sentence: string; readonly effect: readonly { name: string; before: { text: string }; after: { text: string } }[] };
}

const APPROVED = decision.title;
const CONFIRMED = job.title;

/** The detail an applied Approve reports, as `ApprovePress` builds it. */
const approveRecord = (answer: Served, leaveAsIs: boolean, resetNumber: number | null = 1): GuideRecord => {
  const first = answer.data.effect[0];
  return {
    detail: {
      uid: decision.uid,
      title: APPROVED,
      action: 'approve',
      leaveAsIs,
      sentence: answer.data.sentence,
      figure: first?.name ?? null,
      before: first?.before.text ?? null,
      after: first?.after.text ?? null,
    },
    resetNumber,
  };
};

/** The detail an applied Confirm reports, as `ConfirmPress` builds it. */
const confirmRecord = (answer: Served, resetNumber: number | null = 1): GuideRecord => {
  const first = answer.data.effect[0];
  return {
    detail: {
      uid: job.uid,
      title: CONFIRMED,
      action: 'confirm',
      sentence: answer.data.sentence,
      figure: first?.name ?? null,
      before: first?.before.text ?? null,
      after: first?.after.text ?? null,
    },
    resetNumber,
  };
};

const text = (lines: readonly GuideLine[]): string => lines.map((line) => fill(strings[line.key], line.params ?? {})).join(' ');
const keys = (lines: readonly GuideLine[]): string[] => lines.map((line) => line.key);
const NOW = { resetNumber: 1 };

describe('partOneFinish: what was seen', () => {
  it('restates an approved decision with the figure as the screen showed it, then says the choice is in the log', () => {
    const answer = presses.applied as Served;
    const lines = partOneFinish(approveRecord(answer, false), NOW);
    const first = answer.data.effect[0];
    expect(keys(lines)).toEqual(['guide-part-one.finish.approved', 'guide-part-one.finish.log-choice']);
    expect(text(lines)).toBe(`You approved "${APPROVED}". ${first.name} went from ${first.before.text} to ${first.after.text}. The choice is in the decision log.`);
  });

  it('restates a leave-as-is choice with no figure and no served sentence', () => {
    const lines = partOneFinish(approveRecord(presses.recorded as Served, true), NOW);
    expect(keys(lines)).toEqual(['guide-part-one.finish.kept', 'guide-part-one.finish.log-choice']);
    expect(text(lines)).toBe(`You approved "${APPROVED}" and kept things as they are. The choice is in the decision log.`);
  });

  it('puts a leave-as-is choice before the figure and the sentence, whatever else the record holds', () => {
    const record = approveRecord(presses.applied as Served, true);
    expect(keys(partOneFinish(record, NOW))[0]).toBe('guide-part-one.finish.kept');
  });

  it('restates a confirmed job with the figure as the screen showed it, then says it is in the log', () => {
    const answer = confirms.withMoved as Served;
    const lines = partOneFinish(confirmRecord(answer), NOW);
    const first = answer.data.effect[0];
    expect(keys(lines)).toEqual(['guide-part-one.finish.confirmed', 'guide-part-one.finish.log-job']);
    expect(text(lines)).toBe(`You confirmed "${CONFIRMED}". ${first.name} went from ${first.before.text} to ${first.after.text}. It is in the decision log.`);
  });

  it('gives the result\'s own sentence for an Approve whose effect names no figure', () => {
    const answer = structuredClone(presses.applied) as { data: { effect: unknown[]; sentence: string } };
    answer.data.effect = [];
    const lines = partOneFinish(approveRecord(answer as Served, false), NOW);
    expect(keys(lines)).toEqual(['guide-part-one.finish.approved-said', 'guide-part-one.finish.log-choice']);
    expect(text(lines)).toBe(`You approved "${APPROVED}". ${answer.data.sentence} The choice is in the decision log.`);
  });

  it('gives the result\'s own sentence alone for a Confirm whose effect names no figure, since it names the job once already', () => {
    const answer = structuredClone(confirms.applied) as { data: { effect: unknown[]; sentence: string } };
    answer.data.effect = [];
    const lines = partOneFinish(confirmRecord(answer as Served), NOW);
    expect(keys(lines)).toEqual(['guide-part-one.finish.confirmed-said', 'guide-part-one.finish.log-job']);
    expect(text(lines)).toBe(`${answer.data.sentence} It is in the decision log.`);
    expect(text(lines).split(`"${CONFIRMED}"`).length - 1, 'the job is named once').toBe(1);
  });

  it('gives the sentence when only part of the figure is there', () => {
    const record = approveRecord(presses.applied as Served, false);
    const partial: GuideRecord = { ...record, detail: { ...record.detail, after: null } };
    expect(keys(partOneFinish(partial, NOW))[0]).toBe('guide-part-one.finish.approved-said');
  });

  it('types no figure: no catalog sentence of the finish holds a digit or a dollar sign', () => {
    const keys = Object.keys(strings).filter((name) => name.startsWith('guide-part-one.finish.'));
    expect(keys).toHaveLength(8);
    for (const key of keys) expect(strings[key as keyof typeof strings], key).not.toMatch(/[$0-9]/);
  });
});

describe('partOneFinish: after a fresh list', () => {
  const fresh = ['guide-part-one.finish.fresh'];

  it.each([
    ['approved', approveRecord(presses.applied as Served, false), 'guide-part-one.finish.approved'],
    ['kept', approveRecord(presses.recorded as Served, true), 'guide-part-one.finish.kept'],
    ['confirmed', confirmRecord(confirms.withMoved as Served), 'guide-part-one.finish.confirmed'],
  ])('replaces the log sentence of the %s result when the reset number has moved', (_name, record, first) => {
    const lines = partOneFinish(record, { resetNumber: 2 });
    expect(keys(lines)).toEqual([first, ...fresh]);
    expect(text(lines).endsWith(strings['guide-part-one.finish.fresh'])).toBe(true);
  });

  it('keeps the log sentence when the numbers are the same', () => {
    expect(keys(partOneFinish(approveRecord(presses.applied as Served, false, 3), { resetNumber: 3 }))[1]).toBe('guide-part-one.finish.log-choice');
  });

  it('keeps the log sentence when either number is not known', () => {
    expect(keys(partOneFinish(approveRecord(presses.applied as Served, false, null), { resetNumber: 2 }))[1]).toBe('guide-part-one.finish.log-choice');
    expect(keys(partOneFinish(approveRecord(presses.applied as Served, false, 1), { resetNumber: null }))[1]).toBe('guide-part-one.finish.log-choice');
    expect(keys(partOneFinish(confirmRecord(confirms.withMoved as Served, null), { resetNumber: null }))[1]).toBe('guide-part-one.finish.log-job');
  });

  it('replaces the log sentence of a result that has only a sentence', () => {
    const answer = structuredClone(confirms.applied) as { data: { effect: unknown[]; sentence: string } };
    answer.data.effect = [];
    expect(keys(partOneFinish(confirmRecord(answer as Served), { resetNumber: 2 }))).toEqual(['guide-part-one.finish.confirmed-said', ...fresh]);
  });
});

describe('partOneFinish: a record that cannot be read', () => {
  const good = approveRecord(presses.applied as Served, false);
  const detail = good.detail as Record<string, string | number | boolean | null>;
  const without = (...names: string[]): GuideRecord => ({ ...good, detail: Object.fromEntries(Object.entries(detail).filter(([name]) => !names.includes(name))) });

  it('gives no line for a record with no detail', () => {
    expect(partOneFinish({ detail: null, resetNumber: 1 }, NOW)).toEqual([]);
  });

  it('gives no line for a record with no action, or an action that is neither approve nor confirm', () => {
    expect(partOneFinish(without('action'), NOW)).toEqual([]);
    expect(partOneFinish({ ...good, detail: { ...detail, action: 'agree' } }, NOW)).toEqual([]);
  });

  it('gives no line for a record with no figure and no sentence', () => {
    expect(partOneFinish(without('figure', 'before', 'after', 'sentence'), NOW)).toEqual([]);
    expect(partOneFinish({ ...good, detail: { ...detail, figure: null, before: null, after: null, sentence: '' } }, NOW)).toEqual([]);
  });

  it('gives no line for a record with no title', () => {
    expect(partOneFinish(without('title'), NOW)).toEqual([]);
  });

  it('gives no line for a record of an earlier build, with the old fields only', () => {
    const old: GuideRecord = { detail: { uid: 'stop-buying__all', title: APPROVED, figure: 'x', before: 'a', after: 'b' }, resetNumber: 1 };
    expect(partOneFinish(old, NOW)).toEqual([]);
  });
});
