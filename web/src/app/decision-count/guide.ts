import { Signal, computed } from '@angular/core';

import { GUIDE_EVENT } from '../guide/events';
import { markNamedItem, namedItemNow, nothingOpenNow } from '../guide/part1-live';
import { stepOneLine } from '../guide/part1-order';
import type { GuideFile, GuideLive } from '../guide/steps';

/**
 * While the guide is made, starts the writer of the "Next step" marker and gives step 1 the line for the item Part 1 names now: the
 * largest decision, the next decision or the next job. While nothing in the order is open it waits with the "nothing open" line, so
 * that the guide goes on to the four tasks. Null while no item is known, so the file's own line stands.
 */
export function live(): Signal<GuideLive | null> {
  const named = namedItemNow();
  const nothing = nothingOpenNow();
  markNamedItem(named);
  return computed(() => {
    const waiting = nothing();
    if (waiting !== null) return { waiting };
    const item = named();
    return item === null || item === undefined ? null : { next: stepOneLine(item) };
  });
}

/** Step 1 of the guide: open the item Part 1 names, done when a decision or a job's rows are open or Confirm is pressed on a job. It has no button. */
export const guide: GuideFile = {
  id: 'try-open',
  number: 1,
  label: 'guide-part-one.open.label',
  next: 'guide-part-one.open.first',
  event: [GUIDE_EVENT.decisionOpen, GUIDE_EVENT.jobRowsOpen, GUIDE_EVENT.confirmPressed],
  live,
};
