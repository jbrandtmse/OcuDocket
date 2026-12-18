import { taskCheckLoaded } from '../guide/events';
import type { GuideFile } from '../guide/steps';

/** Step 5 of the guide: task 1, done when task check 1 is open and its answer has loaded. */
export const guide: GuideFile = {
  id: 'supplier-kpi',
  number: 5,
  label: 'ontime.guide.label',
  next: 'ontime.guide.next',
  event: taskCheckLoaded(1),
  opens: '/supplier-kpi',
  task: 1,
};
