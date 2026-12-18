import { NgComponentOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, InjectionToken, PendingTasks, Type, computed, inject, signal } from '@angular/core';

import { homeSlots } from '../../generated/areas';
import { HomeSlot, sortSlots } from './area';
import { Frame } from './frame';
import { TextPipe } from './text.pipe';

/** The slots the home view renders. Tests provide their own list. */
export const HOME_SLOTS = new InjectionToken<readonly HomeSlot[]>('HOME_SLOTS', { factory: () => homeSlots });

/**
 * The home view: the narrow-window line, then the slots by order. A slot shows only while the status lists its feature and, for a
 * guide-only slot, while the guide is on; a dropped slot leaves no element.
 */
@Component({
  selector: 'ocu-home',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [NgComponentOutlet, TextPipe],
  templateUrl: './home.component.html',
  styleUrl: './home.component.css',
})
export class HomeComponent {
  private readonly frame = inject(Frame);
  private readonly slots = sortSlots(inject(HOME_SLOTS));
  private readonly types = signal<ReadonlyMap<string, Type<unknown>>>(new Map());

  protected readonly entries = computed(() => {
    const features = this.frame.features();
    const guideOn = this.frame.guideOn();
    const types = this.types();
    return this.slots.flatMap((slot) => {
      const type = types.get(slot.folder);
      return type !== undefined && features.includes(slot.feature) && (!slot.guideOnly || guideOn) ? [{ folder: slot.folder, type }] : [];
    });
  });

  constructor() {
    void inject(PendingTasks).run(async () => {
      const loaded = await Promise.all(this.slots.map((slot) => slot.component()));
      this.types.set(new Map(this.slots.map((slot, index) => [slot.folder, loaded[index]])));
    });
  }
}
