import { taskCheckLoaded } from '../guide/events';
import type { GuideFile } from '../guide/steps';

/** Step 7 of the guide: task 3, done when task check 3 is open and its answer and the recorded storm warning have loaded. */
export const guide: GuideFile = {
  id: 'humidity-alerts',
  number: 7,
  label: 'humidity.guide.label',
  next: 'humidity.guide.next',
  event: taskCheckLoaded(3),
  opens: '/humidity-alerts',
  task: 3,
};
