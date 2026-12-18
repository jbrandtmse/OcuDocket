import { ChangeDetectionStrategy, Component, ElementRef, afterNextRender, input, viewChild } from '@angular/core';

import type { StringKey } from '../../generated/strings';
import { BackLinkComponent } from './back-link.component';

/** The way back a view names: the catalog key of the link's words and the address it opens. */
export interface ViewBack {
  readonly text: StringKey;
  readonly to: string;
}

/** The way back that goes to the home view. */
export const HOME_BACK: ViewBack = { text: 'shell.view.home', to: '/' };

/**
 * The frame of a view: the way back, then the view's title in an h1 (project it with the `ocu-title` attribute), then the view's
 * blocks `view-gap` apart. The way back goes to the home view unless the view names another place with `back`. When the view has
 * rendered, the focus goes to the title.
 */
@Component({
  selector: 'ocu-view',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [BackLinkComponent],
  templateUrl: './view.component.html',
  styleUrl: './view.component.css',
})
export class ViewComponent {
  /** The way back; the home view unless the view names another place. */
  readonly back = input<ViewBack>(HOME_BACK);

  private readonly title = viewChild.required<ElementRef<HTMLElement>>('title');

  constructor() {
    afterNextRender(() => this.title().nativeElement.focus({ preventScroll: true }));
  }
}
