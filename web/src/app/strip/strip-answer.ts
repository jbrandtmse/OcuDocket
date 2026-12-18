import { Injectable, signal } from '@angular/core';

import { Strip } from '../../generated/api';
import { VersionedLoad } from '../shell/versioned-load';

/**
 * The one load of the strip that the home view's "To do and watch" slot owns: the strip publishes it here while it is on screen and
 * clears it when it leaves, so that the guide reads the jobs the screen already holds and never loads them itself.
 */
@Injectable({ providedIn: 'root' })
export class StripAnswer {
  readonly current = signal<VersionedLoad<Strip> | undefined>(undefined);
}
