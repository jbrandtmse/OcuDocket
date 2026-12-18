import { inject } from '@angular/core';
import { CanMatchFn, Routes } from '@angular/router';

import { areaRoutes } from '../../generated/areas';
import { AreaRoute } from './area';
import { Frame } from './frame';
import { HomeComponent } from './home.component';

/** An area's route matches only when the status lists the area's feature; it waits for the first status answer. */
const featureListed: CanMatchFn = async (route) => {
  const frame = inject(Frame);
  await frame.whenAnswered();
  const feature: unknown = route.data?.['feature'];
  return typeof feature === 'string' && frame.features().includes(feature);
};

/**
 * The home view, then every area route with its area's feature in the route data and the feature check, then the route an address
 * that leads nowhere falls to: it opens the home view and raises banner 3.
 */
export function withHome(areas: readonly AreaRoute[]): Routes {
  return [
    { path: '', component: HomeComponent },
    ...areas.map(({ feature, ...route }) => ({ ...route, data: { ...route.data, feature }, canMatch: [...(route.canMatch ?? []), featureListed] })),
    {
      path: '**',
      redirectTo: () => {
        inject(Frame).notAvailable();
        return '';
      },
    },
  ];
}

export const routes: Routes = withHome(areaRoutes);
