import { Injectable, signal } from '@angular/core';

import { DecisionList } from '../../generated/api';
import { VersionedLoad } from '../shell/versioned-load';

/**
 * The one load of the decision list that the home view's two slots share: the list area, which owns the load, publishes it here
 * while it is on screen and clears it when it leaves, and the decision count reads it. Neither slot loads on its own.
 */
@Injectable({ providedIn: 'root' })
export class DecisionListAnswer {
  readonly current = signal<VersionedLoad<DecisionList> | undefined>(undefined);
}
