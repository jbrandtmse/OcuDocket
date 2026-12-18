import type { Data, Router } from '@angular/router';

import type { ViewBack } from '../shell/view.component';

/**
 * Where a decision view was reached from, carried in the data of the route that matched (the address holds only the uid): the way
 * back the view shows, and whether only a settled answer may be shown there. A route without it is the decision list's.
 */
export interface DecisionOrigin {
  readonly back: ViewBack;
  readonly settledOnly: boolean;
}

/** The route-data key under which a route names its origin. */
export const DECISION_ORIGIN = 'decisionOrigin';

/** The origin the route data names: the object under the key when it has the shape of one, else null. */
export function originOf(data: Data): DecisionOrigin | null {
  const value: unknown = data[DECISION_ORIGIN];
  if (value === null || typeof value !== 'object') return null;
  const { back, settledOnly } = value as Record<string, unknown>;
  if (typeof settledOnly !== 'boolean' || back === null || typeof back !== 'object') return null;
  const { text, to } = back as Record<string, unknown>;
  return typeof text === 'string' && typeof to === 'string' ? (value as DecisionOrigin) : null;
}

/** The string the navigation carried in its state under `name` (the state of the history entry, which a reload keeps), or null. */
export function carriedField(router: Router, name: string): string | null {
  const state: unknown = router.currentNavigation()?.extras.state ?? history.state;
  const value = state !== null && typeof state === 'object' ? (state as Record<string, unknown>)[name] : undefined;
  return typeof value === 'string' ? value : null;
}

/** Drops `name` from the state of the history entry now current, so that the browser's Back and a reload do not carry it again. */
export function forgetCarried(name: string): void {
  const state: unknown = history.state;
  if (state === null || typeof state !== 'object' || !(name in state)) return;
  const kept: Record<string, unknown> = { ...(state as Record<string, unknown>) };
  delete kept[name];
  history.replaceState(kept, '');
}
