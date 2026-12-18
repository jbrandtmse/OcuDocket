import type { GuideLine, GuideRecord } from './steps';

/** The text of a field of a record, or null when it is not a non-empty string. */
const textOf = (value: unknown): string | null => (typeof value === 'string' && value !== '' ? value : null);

/**
 * Part 1's sentences for the finish, from the record of step 3, the applied Approve or Confirm: what was approved or confirmed, with
 * the result's figure as the screen showed it, then the log sentence, or, when the list has started fresh since then (both reset
 * numbers known and different), the fresh-list sentence. An Approve that left things as they are gives the kept sentence. With no
 * figure, an Approve gives the result's own sentence after "You approved", and a Confirm gives its result's sentence alone, which
 * already names the job. A record that is not readable (no action, no title, or neither a figure nor a sentence) gives no line, and
 * the guide's own finish stands.
 *
 * The record's detail is the flat text that `ApprovePress` and `ConfirmPress` report with the applied event: `uid` and `title`;
 * `action`, 'approve' or 'confirm'; `leaveAsIs`, on an Approve only, true when the chosen option is the leave-as-is one; `sentence`,
 * the result's own sentence; and `figure`, `before` and `after`, the result's first effect line, or null when it has none. Nothing
 * here parses a sentence or works out a figure.
 */
export function partOneFinish(record: GuideRecord, now: { readonly resetNumber: number | null }): GuideLine[] {
  const detail = record.detail;
  if (detail === null) return [];
  const action = detail['action'];
  if (action !== 'approve' && action !== 'confirm') return [];
  const title = textOf(detail['title']);
  if (title === null) return [];
  const approve = action === 'approve';
  const figure = textOf(detail['figure']);
  const before = textOf(detail['before']);
  const after = textOf(detail['after']);
  const sentence = textOf(detail['sentence']);

  let seen: GuideLine;
  if (approve && detail['leaveAsIs'] === true) seen = { key: 'guide-part-one.finish.kept', params: { title } };
  else if (figure !== null && before !== null && after !== null) {
    seen = { key: approve ? 'guide-part-one.finish.approved' : 'guide-part-one.finish.confirmed', params: { title, figure, before, after } };
  } else if (sentence !== null) {
    seen = approve
      ? { key: 'guide-part-one.finish.approved-said', params: { title, sentence } }
      : { key: 'guide-part-one.finish.confirmed-said', params: { sentence } };
  } else return [];

  const then = record.resetNumber;
  const fresh = typeof then === 'number' && typeof now.resetNumber === 'number' && then !== now.resetNumber;
  const log: GuideLine = fresh
    ? { key: 'guide-part-one.finish.fresh' }
    : { key: approve ? 'guide-part-one.finish.log-choice' : 'guide-part-one.finish.log-job' };
  return [seen, log];
}
