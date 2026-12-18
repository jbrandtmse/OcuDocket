import { taskCheckLoaded } from '../guide/events';
import type { GuideFile } from '../guide/steps';

/** Step 8 of the guide: task 4, done when task check 4 is open and its answer has loaded. */
export const guide: GuideFile = {
  id: 'warehouse-dashboard',
  number: 8,
  label: 'warehouse.guide.label',
  next: 'warehouse.guide.next',
  event: taskCheckLoaded(4),
  opens: '/warehouse-dashboard',
  task: 4,
};
