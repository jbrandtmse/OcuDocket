import { NgComponentOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, afterNextRender, computed, inject, output, signal, viewChild } from '@angular/core';

import { BrandComponent } from './brand.component';
import { DemoResetInfoComponent } from './demo-reset-info.component';
import { FRAME_PARTS, Frame } from './frame';
import { ScrollKeeper } from './scroll-keeper';
import { TextPipe, around } from './text.pipe';

/**
 * The header of a signed-in tab, in one row that wraps rather than hides anything: the home link, the as-of readout (the label
 * is the Fixed template's text before its date, the value is the status envelope's own text), the Guide switch when a story
 * provides one, the online demo's line when the tab is on the demo, and "Sign out", last. It stays at the top of the window from 600 px
 * wide; in a narrower window it scrolls with the page.
 */
@Component({
  selector: 'ocu-app-header',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [BrandComponent, DemoResetInfoComponent, NgComponentOutlet, TextPipe],
  templateUrl: './app-header.component.html',
  styleUrls: ['./readout.css', './app-header.component.css'],
})
export class AppHeaderComponent {
  protected readonly frame = inject(Frame);
  protected readonly guideSwitch = inject(FRAME_PARTS).guideSwitch ?? null;
  private readonly keeper = inject(ScrollKeeper);

  readonly signOut = output<void>();

  protected readonly asOfLabel = computed(() => around('shell.header.as-of', 'date').before.trimEnd());
  protected readonly wrapped = signal(false);

  private readonly start = viewChild.required<ElementRef<HTMLElement>>('start');
  private readonly end = viewChild.required<ElementRef<HTMLElement>>('end');
  private readonly bar = viewChild.required<ElementRef<HTMLElement>>('bar');

  constructor() {
    const destroyRef = inject(DestroyRef);
    afterNextRender(() => {
      if (typeof ResizeObserver === 'undefined') return;
      const measure = (): void => {
        const start = this.start().nativeElement;
        this.wrapped.set(this.end().nativeElement.offsetTop >= start.offsetTop + start.offsetHeight);
      };
      const observer = new ResizeObserver(measure);
      observer.observe(this.bar().nativeElement);
      destroyRef.onDestroy(() => observer.disconnect());
      measure();
    });
  }

  protected goHome(event: MouseEvent): void {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    void this.keeper.toHome();
  }
}
