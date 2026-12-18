import { ChangeDetectionStrategy, Component, effect, inject, signal, untracked } from '@angular/core';

import { Frame } from '../../frame';
import { InPlaceComponent } from '../../in-place.component';
import { TextPipe } from '../../text.pipe';
import { ViewComponent } from '../../view.component';

/**
 * A view that loads again, in place, whenever the frame's applied state version moves, counting its loads; it holds tall content,
 * a control that takes the focus and a piece of in-place content, which a version change must leave as they are.
 */
@Component({
  selector: 'ocu-frame-harness-view',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [InPlaceComponent, TextPipe, ViewComponent],
  templateUrl: './test-view.component.html',
  styleUrl: './test-view.component.css',
})
export class TestViewComponent {
  private readonly frame = inject(Frame);
  protected readonly loads = signal(0);
  protected readonly inPlaceLoads = signal(0);
  protected readonly load = (): Promise<string> => {
    this.inPlaceLoads.update((count) => count + 1);
    return Promise.resolve('loaded');
  };

  constructor() {
    effect(() => {
      this.frame.version();
      untracked(() => this.loads.update((count) => count + 1));
    });
  }
}
