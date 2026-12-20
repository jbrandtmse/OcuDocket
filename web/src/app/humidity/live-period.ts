import type { Humidity } from '../../generated/api';

/**
 * True when the humidity call has answered with a live reading and no live storm warning in any state it counts (open, confirmed or
 * failed, listed or not yet listed). It does not show that the stored forecast holds no humid period: a live warning is raised only
 * for a humid period under way or starting within the look-ahead, and a stale reading counts as a reading. False for no answer yet,
 * for no live reading and for a live warning. The task 3 page picks its sentence, which names the look-ahead window, by this test.
 */
export function noLivePeriod(humidity: Humidity | null | undefined): boolean {
  return humidity !== null && humidity !== undefined && humidity.live !== null && humidity.liveWarning !== true;
}
