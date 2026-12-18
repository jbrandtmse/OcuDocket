import type { TaskCheck } from '../../generated/api';

/**
 * What a task check tells the guide: whether it compared anything, and whether every compared row stands as the README has it.
 * `noData` is there, and true, only for a check that compared and has no rows: it is neither a match nor a mismatch.
 */
export type CheckSummary = {
  readonly compared: boolean;
  readonly matches: boolean;
  readonly noData?: true;
};

/**
 * The summary of a task check's answer. `matches` means the check compared, has at least one row and no row is marked `differs`: a row marked
 * `changed` counts as a match, because something the reader did changed the data. A compared check with no rows has no data: it is
 * no match and no mismatch, and says `noData`. It tallies the API's own marks and is no figure of the data.
 */
export function checkSummary(check: TaskCheck): CheckSummary {
  if (check.compared && check.rows.length === 0) return { compared: true, matches: false, noData: true };
  return { compared: check.compared, matches: check.compared && check.rows.every((row) => row.mark !== 'differs') };
}
