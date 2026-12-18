import { DestroyRef, Signal, computed, inject, signal } from '@angular/core';
import { NavigationEnd, Router } from '@angular/router';

import { GUIDE_EVENT } from '../guide/events';
import type { GuideFile, GuideLive } from '../guide/steps';

/** The router path of task check 2. */
export const OPENS = '/next-expiring-lot';

/** While the view is open the "Next" line asks for the run, in place of the line that sends the reader to the view. Null elsewhere. */
export function live(): Signal<GuideLive | null> {
  const router = inject(Router);
  const url = signal(router.url);
  const subscription = router.events.subscribe((event) => {
    if (event instanceof NavigationEnd) url.set(event.urlAfterRedirects);
  });
  inject(DestroyRef).onDestroy(() => subscription.unsubscribe());
  return computed(() => (url().split(/[?#]/)[0] === OPENS ? { next: { key: 'lots.guide.run' } } : null));
}

/** Step 6 of the guide: task 2, done when the view has run the example and its check has answered. */
export const guide: GuideFile = {
  id: 'next-expiring-lot',
  number: 6,
  label: 'lots.guide.label',
  next: 'lots.guide.next',
  event: GUIDE_EVENT.taskTwoAnswered,
  opens: OPENS,
  task: 2,
  live,
};
