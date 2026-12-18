import { GUIDE_EVENT } from '../guide/events';
import type { GuideFile } from '../guide/steps';

/** Step 4 of the guide: open the decision log, done when the log's first answer has loaded. */
export const guide: GuideFile = {
  id: 'try-log',
  number: 4,
  label: 'guide-part-one.log.label',
  next: 'guide-part-one.log.next',
  event: GUIDE_EVENT.logOpen,
  opens: '/log',
};
