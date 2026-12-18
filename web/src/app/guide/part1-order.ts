import type { DecisionList, Strip } from '../../generated/api';
import type { GuideLine } from './steps';

/**
 * The kinds the guide's Part 1 names, in the order it names them: the first kind that the status lists and that has an open item is
 * the item to try. This is the one list of that order; a kind absent from the status, or with no open item, is passed over.
 */
export const NAMED_ITEM_ORDER: readonly string[] = [
  'stop-buying',
  'short-today',
  'order-short-parts',
  'move-suppliers',
  'remove-expired-stock',
  'chase-overdue-shipments',
  'shipping-rule',
];

/** The kind that Part 1's first place names, and whose line is the Fixed `open.first`. */
export const FIRST_KIND = NAMED_ITEM_ORDER[0];

/** The item Part 1 names: its uid and served title, whether it is a job, and whether it is the first place (the largest decision). */
export interface NamedItem {
  readonly uid: string;
  readonly title: string;
  readonly job: boolean;
  readonly first: boolean;
}

/** The kind of a list row: the uid's part before `__` (AD-27). */
export const kindOfUid = (uid: string): string => {
  const at = uid.indexOf('__');
  return at < 0 ? uid : uid.slice(0, at);
};

/**
 * The item to try: the first kind of `NAMED_ITEM_ORDER` that `features` lists and that has an open item, as the answers the screen
 * holds serve it. A decision row is open when its state is `open`. A job is open when it is open, asks to be confirmed and is not
 * the pack-first list. Within a kind the first open item in the served order is named. Null when no kind qualifies, or when neither
 * answer is known.
 */
export function namedItem(list: DecisionList | undefined, strip: Strip | undefined, features: readonly string[]): NamedItem | null {
  const rows = (list?.groups ?? []).flatMap((group) => group.decisions).filter((row) => row.state === 'open');
  const jobs = (strip?.jobs ?? []).filter((job) => job.state === 'open' && job.confirm === true && job.list !== true);
  for (const kind of NAMED_ITEM_ORDER) {
    if (!features.includes(kind)) continue;
    const row = rows.find((candidate) => kindOfUid(candidate.uid) === kind);
    if (row !== undefined) return { uid: row.uid, title: row.title, job: false, first: kind === FIRST_KIND };
    const job = jobs.find((candidate) => candidate.kind === kind);
    if (job !== undefined) return { uid: job.uid, title: job.title, job: true, first: false };
  }
  return null;
}

/** Step 1's "Next" line for the named item: the Fixed first line, or "the next decision" or "the next job" with the served title. */
export function stepOneLine(item: NamedItem): GuideLine {
  if (item.first) return { key: 'guide-part-one.open.first' };
  return { key: item.job ? 'guide-part-one.open.job' : 'guide-part-one.open.decision', params: { title: item.title } };
}

/**
 * The "Next" line while nothing in the order is open: "Everything has been decided." on the online demo, with the field that gives
 * the time the list starts fresh, the line that points to the README on a local install with a saved copy, and the line that names
 * no reset on an install with none (an IPM install, which has no reset).
 */
export function nothingOpenLine(demo: boolean, savedCopy: boolean): GuideLine {
  if (demo) return { key: 'guide-part-one.nothing.demo', startsFresh: true };
  return { key: savedCopy ? 'guide-part-one.nothing.local' : 'guide-part-one.nothing.local-no-reset' };
}
