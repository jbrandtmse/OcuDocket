import { Signal, computed } from '@angular/core';

import { GUIDE_EVENT } from '../guide/events';
import { nothingOpenNow, recordOf } from '../guide/part1-live';
import type { GuideFile, GuideLive } from '../guide/steps';

/**
 * Step 2's line follows what step 1 opened: a decision with notes, a decision without, or a job. Null while step 1 has no record, so
 * the file's own line stands. While nothing in the order is open it also waits with the "nothing open" line; the recorded line comes
 * back when an item opens again.
 */
export function live(): Signal<GuideLive | null> {
  const opened = recordOf('try-open');
  const nothing = nothingOpenNow();
  return computed<GuideLive | null>(() => {
    const waiting = nothing();
    const record = opened();
    const own: GuideLive | null = record === null ? null : { next: { key: lineOf(record['hasNotes']) } };
    return waiting === null ? own : { ...own, waiting };
  });
}

const lineOf = (hasNotes: unknown): 'guide-part-one.read.notes' | 'guide-part-one.read.reason' | 'guide-part-one.read.job' => {
  if (hasNotes === true) return 'guide-part-one.read.notes';
  return hasNotes === false ? 'guide-part-one.read.reason' : 'guide-part-one.read.job';
};

/** Step 2 of the guide: read the recommended option, done when Approve or Confirm is pressed. It has no button. */
export const guide: GuideFile = {
  id: 'try-read',
  number: 2,
  label: 'guide-part-one.read.label',
  next: 'guide-part-one.read.notes',
  event: [GUIDE_EVENT.approvePressed, GUIDE_EVENT.confirmPressed],
  live,
};
