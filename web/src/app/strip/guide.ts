import { Signal, computed } from '@angular/core';

import { GUIDE_EVENT } from '../guide/events';
import { nothingOpenNow, recordOf } from '../guide/part1-live';
import { partOneFinish } from '../guide/part1-finish';
import type { GuideFile, GuideLive } from '../guide/steps';

/**
 * Step 3's line follows what step 2 pressed: Approve on a decision, or Confirm on a job. Null while step 2 has no record, so the
 * file's own line stands. While nothing in the order is open it also waits with the "nothing open" line; the recorded line comes back
 * when an item opens again.
 */
export function live(): Signal<GuideLive | null> {
  const pressed = recordOf('try-read');
  const nothing = nothingOpenNow();
  return computed<GuideLive | null>(() => {
    const waiting = nothing();
    const record = pressed();
    let own: GuideLive | null = null;
    if (record !== null && Object.hasOwn(record, 'option')) own = { next: { key: 'guide-part-one.approve.approve' } };
    else if (record !== null && Object.hasOwn(record, 'rowsOpen')) own = { next: { key: 'guide-part-one.approve.confirm' } };
    return waiting === null ? own : { ...own, waiting };
  });
}

/**
 * Step 3 of the guide: approve or confirm it, done when the action has been applied. It has no button. Its finish is Part 1's sentence
 * about what was seen, from the record of the applied action.
 */
export const guide: GuideFile = {
  id: 'try-approve',
  number: 3,
  label: 'guide-part-one.approve.label',
  next: 'guide-part-one.approve.approve',
  event: [GUIDE_EVENT.approveApplied, GUIDE_EVENT.confirmApplied],
  live,
  finish: partOneFinish,
};
