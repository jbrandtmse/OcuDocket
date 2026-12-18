import { InjectionToken } from '@angular/core';

import { viewEntries } from '../../generated/areas';
import { AreaViewEntry } from '../shell/area';

/** The entries the "Other views" slot lists, as the areas declare them. Tests provide their own list. */
export const VIEW_ENTRIES = new InjectionToken<readonly AreaViewEntry[]>('VIEW_ENTRIES', { factory: () => viewEntries });
