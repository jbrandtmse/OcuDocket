import { describe, expect, it } from 'vitest';

import { DecisionList, DecisionRow, Job, Strip } from '../../generated/api';
import { strings } from '../../generated/strings';
import { decisionLists, readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { fill } from '../shell/text.pipe';
import { NAMED_ITEM_ORDER, NamedItem, kindOfUid, namedItem, nothingOpenLine, stepOneLine } from './part1-order';

// Tier 1 of Part 1's named item: the one configuration list, every place in it, every state that is skipped, the kinds the status does
// not list, and the line each place gives step 1. Titles and uids come from the contract's fixtures, never typed here.

const lists = decisionLists(readContract('decisions'));
const strips = stripAnswers(readContract('strip'));

const planned: DecisionRow[] = lists.fullPlan.data.groups.flatMap((group: { decisions: DecisionRow[] }) => group.decisions);
const decisionOf = (kind: string): DecisionRow => {
  const found = [...planned, ...lists.mustShip.data.groups.flatMap((group: { decisions: DecisionRow[] }) => group.decisions)].find((row) => kindOfUid(row.uid) === kind);
  if (!found) throw new Error(`no fixture row of ${kind}`);
  return structuredClone(found);
};
const expiredJob: Job = structuredClone(strips.mustShip.data.jobs[0]);
const packList: Job = structuredClone(strips.mustShip.data.jobs[1]);
const chaseJob: Job = { ...structuredClone(expiredJob), uid: 'chase-overdue-shipments__all', kind: 'chase-overdue-shipments', title: 'Chase the overdue shipments' };

/** The seven places of the order, each with the one open item of its kind. */
const ITEMS: Record<string, { row?: DecisionRow; job?: Job }> = {
  'stop-buying': { row: decisionOf('stop-buying') },
  'short-today': { row: decisionOf('short-today') },
  'order-short-parts': { row: decisionOf('order-short-parts') },
  'move-suppliers': { row: decisionOf('move-suppliers') },
  'remove-expired-stock': { job: expiredJob },
  'chase-overdue-shipments': { job: chaseJob },
  'shipping-rule': { row: decisionOf('shipping-rule') },
};

const FEATURES = ['decisions', 'strip', 'log', ...NAMED_ITEM_ORDER];

function listOf(rows: readonly DecisionRow[]): DecisionList {
  const base: DecisionList = structuredClone(lists.mustShip.data);
  return { ...base, groups: [{ id: 'this-week', name: 'This week', decisions: structuredClone([...rows]) }] };
}
const stripOf = (jobs: readonly Job[]): Strip => ({ ...structuredClone(strips.mustShip.data), jobs: structuredClone([...jobs]) });

/** The answers that hold the open items of the kinds `from` and after it in the order, and the pack-first list. */
function answersFrom(from: number): { list: DecisionList; strip: Strip } {
  const kept = NAMED_ITEM_ORDER.slice(from).map((kind) => ITEMS[kind]);
  return {
    list: listOf(kept.flatMap((item) => (item.row ? [item.row] : []))),
    strip: stripOf([...kept.flatMap((item) => (item.job ? [item.job] : [])), packList]),
  };
}

describe('NAMED_ITEM_ORDER', () => {
  it('is the seven kinds, in the guide\'s order', () => {
    expect(NAMED_ITEM_ORDER).toEqual(['stop-buying', 'short-today', 'order-short-parts', 'move-suppliers', 'remove-expired-stock', 'chase-overdue-shipments', 'shipping-rule']);
  });
});

describe('namedItem: every place in the order', () => {
  it.each(NAMED_ITEM_ORDER.map((kind, at) => [kind, at] as const))('names %s when the earlier kinds have nothing open', (kind, at) => {
    const { list, strip } = answersFrom(at);
    const expected = ITEMS[kind];
    const found = namedItem(list, strip, FEATURES);
    const item = expected.row ?? expected.job;
    expect(found).toEqual({ uid: item?.uid, title: item?.title, job: expected.job !== undefined, first: at === 0 });
  });

  it('names the first place when every kind is open, though the list serves another row first', () => {
    const all = answersFrom(0);
    all.list.groups[0].decisions.reverse();
    expect(namedItem(all.list, all.strip, FEATURES)?.uid).toBe(ITEMS['stop-buying'].row?.uid);
  });

  it('names the first open row of a kind in the served order, whatever its group', () => {
    const later = { ...ITEMS['order-short-parts'].row as DecisionRow, uid: 'order-short-parts__later', title: 'Later parts' };
    const list = listOf([later, ITEMS['order-short-parts'].row as DecisionRow]);
    expect(namedItem(list, stripOf([]), FEATURES)?.uid).toBe('order-short-parts__later');
  });

  it('reads the kind of a row from the part of its uid before "__"', () => {
    expect(kindOfUid('short-today__candy-canes')).toBe('short-today');
    expect(kindOfUid('stop-buying__all')).toBe('stop-buying');
  });

  it('names nothing when neither answer is known or nothing is open', () => {
    expect(namedItem(undefined, undefined, FEATURES)).toBeNull();
    expect(namedItem(listOf([]), stripOf([]), FEATURES)).toBeNull();
    expect(namedItem(structuredClone(lists.noneLeft.data), stripOf([packList]), FEATURES)).toBeNull();
  });
});

describe('namedItem: what is never named', () => {
  const order = NAMED_ITEM_ORDER.indexOf('stop-buying');
  const withChange = (kind: string, change: (row: DecisionRow | Job) => void): ReturnType<typeof namedItem> => {
    const only = ITEMS[kind];
    const list = listOf(only.row ? [only.row] : []);
    const strip = stripOf([...(only.job ? [only.job] : []), packList]);
    for (const row of list.groups[0].decisions) change(row);
    for (const job of strip.jobs) if (job.kind === kind) change(job);
    return namedItem(list, strip, FEATURES);
  };

  it('skips a failed decision and names the next open item', () => {
    const { list, strip } = answersFrom(order);
    list.groups[0].decisions[0].state = 'failed';
    expect(namedItem(list, strip, FEATURES)?.uid).toBe(ITEMS['short-today'].row?.uid);
  });

  it('skips a failed job, a confirmed job, a job that does not confirm and the pack-first list', () => {
    expect(withChange('remove-expired-stock', (job) => Object.assign(job, { state: 'failed' }))).toBeNull();
    expect(withChange('remove-expired-stock', (job) => Object.assign(job, { state: 'confirmed' }))).toBeNull();
    expect(withChange('remove-expired-stock', (job) => Object.assign(job, { confirm: false }))).toBeNull();
    expect(namedItem(listOf([]), stripOf([packList]), FEATURES)).toBeNull();
  });

  it('skips a job marked as a list even when its kind is in the order', () => {
    expect(withChange('remove-expired-stock', (job) => Object.assign(job, { list: true }))).toBeNull();
  });

  it('skips a settled kind and goes on to a later one', () => {
    const { list, strip } = answersFrom(NAMED_ITEM_ORDER.indexOf('remove-expired-stock'));
    strip.jobs[0].state = 'confirmed';
    expect(namedItem(list, strip, FEATURES)?.uid).toBe(chaseJob.uid);
    strip.jobs[1].state = 'failed';
    expect(namedItem(list, strip, FEATURES)?.uid).toBe(ITEMS['shipping-rule'].row?.uid);
  });
});

describe('namedItem: a kind the status does not list is absent', () => {
  it.each(NAMED_ITEM_ORDER.map((kind, at) => [kind, at] as const))('passes over %s without its feature', (kind, at) => {
    const { list, strip } = answersFrom(at);
    const found = namedItem(list, strip, FEATURES.filter((feature) => feature !== kind));
    expect(found?.uid).not.toBe((ITEMS[kind].row ?? ITEMS[kind].job)?.uid);
    const later = NAMED_ITEM_ORDER.slice(at + 1)[0];
    expect(found?.uid).toBe(later === undefined ? undefined : (ITEMS[later].row ?? ITEMS[later].job)?.uid);
  });

  it('names nothing when no kind is listed', () => {
    const { list, strip } = answersFrom(0);
    expect(namedItem(list, strip, ['decisions', 'strip', 'log'])).toBeNull();
  });

  it('does not let the area names stand for a kind', () => {
    const { list, strip } = answersFrom(0);
    expect(namedItem(list, strip, ['decisions', 'strip'])).toBeNull();
  });
});

describe('stepOneLine', () => {
  const served = (kind: string): NamedItem => {
    const { list, strip } = answersFrom(NAMED_ITEM_ORDER.indexOf(kind));
    const found = namedItem(list, strip, FEATURES);
    if (found === null) throw new Error(`nothing named for ${kind}`);
    return found;
  };

  it('uses the Fixed first line for the largest decision', () => {
    expect(stepOneLine(served('stop-buying'))).toEqual({ key: 'guide-part-one.open.first' });
  });

  it('gives the first line the words of the next-decision line with the served stop buying title', () => {
    const first = served('stop-buying');
    expect(strings['guide-part-one.open.first'].replace('Open the largest decision', 'Open the next decision')).toBe(fill(strings['guide-part-one.open.decision'], { title: first.title }));
  });

  it.each(['short-today', 'order-short-parts', 'move-suppliers', 'shipping-rule'])('gives the next-decision line with the served title of %s', (kind) => {
    const item = served(kind);
    expect(stepOneLine(item)).toEqual({ key: 'guide-part-one.open.decision', params: { title: item.title } });
    expect(item.title).toBe((ITEMS[kind].row as DecisionRow).title);
  });

  it.each(['remove-expired-stock', 'chase-overdue-shipments'])('gives the next-job line with the served title of %s', (kind) => {
    const item = served(kind);
    expect(stepOneLine(item)).toEqual({ key: 'guide-part-one.open.job', params: { title: item.title } });
    expect(item.title).toBe((ITEMS[kind].job as Job).title);
  });
});

describe('nothingOpenLine', () => {
  it('is the demo\'s Fixed line with the starts-fresh field, whether or not the install has a saved copy', () => {
    expect(nothingOpenLine(true, true)).toEqual({ key: 'guide-part-one.nothing.demo', startsFresh: true });
    expect(nothingOpenLine(true, false)).toEqual({ key: 'guide-part-one.nothing.demo', startsFresh: true });
    expect(strings['guide-part-one.nothing.demo']).toBe('Everything has been decided.');
  });

  it('is the local install\'s Fixed line with no field where the install has a saved copy', () => {
    expect(nothingOpenLine(false, true)).toEqual({ key: 'guide-part-one.nothing.local' });
    expect(strings['guide-part-one.nothing.local']).toBe('Everything has been decided. The README says how to reset.');
  });

  it('is the line that names no reset, with no field, where the install has no saved copy', () => {
    expect(nothingOpenLine(false, false)).toEqual({ key: 'guide-part-one.nothing.local-no-reset' });
    expect(strings['guide-part-one.nothing.local-no-reset']).toBe('Everything has been decided.');
  });
});
