import { InjectionToken, WritableSignal, signal } from '@angular/core';

/**
 * The uid of the decision or job that the guide's "Next step" marker names, or null when it names none. A row shows the marker only
 * while the guide is on and its own uid is the one held here. The guide's own files write it; a list row only reads it.
 */
export const NEXT_STEP_UID = new InjectionToken<WritableSignal<string | null>>('NEXT_STEP_UID', {
  providedIn: 'root',
  factory: () => signal<string | null>(null),
});
