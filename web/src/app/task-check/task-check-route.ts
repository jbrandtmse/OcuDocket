import { inject } from '@angular/core';
import type { CanMatchFn, Route } from '@angular/router';

import { Frame } from '../shell/frame';

/** Matches only while the guide is on. With the guide hidden the address falls to the shell's route for an address that leads nowhere. */
export const guideShown: CanMatchFn = () => inject(Frame).guideOn();

/**
 * The route of a task check: the route as given, with `guideShown` appended to its own `canMatch` guards and `guideOnly: true` added
 * to its own data. The guide closes an open view whose route data says `guideOnly` when the reader turns the guide off.
 */
export function taskCheckRoute(route: Route): Route {
  return { ...route, data: { ...route.data, guideOnly: true }, canMatch: [...(route.canMatch ?? []), guideShown] };
}
