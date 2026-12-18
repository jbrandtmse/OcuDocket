import { ChangeDetectionStrategy, Component, input } from '@angular/core';
import { RouterLink } from '@angular/router';

import { StringKey } from '../../generated/strings';
import { IconComponent } from './icon.component';
import { TextPipe } from './text.pipe';

/** The first thing in a view: a link to `to` with a chevron pointing left, pulled up and left so the chevron meets the title's edge. */
@Component({
  selector: 'ocu-back-link',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent, RouterLink, TextPipe],
  templateUrl: './back-link.component.html',
  styleUrl: './back-link.component.css',
})
export class BackLinkComponent {
  readonly text = input.required<StringKey>();
  readonly to = input.required<string>();
}
