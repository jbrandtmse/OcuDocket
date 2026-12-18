import { ChangeDetectionStrategy, Component, input, output } from '@angular/core';

import { ButtonSecondaryComponent } from './button-secondary.component';
import { IconComponent } from './icon.component';
import { TextPipe } from './text.pipe';

export type BannerTone = 'neutral' | 'warning';

/**
 * A band across the full width of its parent with a line below: an icon, an optional lead word (content marked `lead`, warning
 * only) and one sentence. With `closable` a Close button at the right end emits `close`. It stays in normal flow.
 */
@Component({
  selector: 'ocu-banner',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonSecondaryComponent, IconComponent, TextPipe],
  templateUrl: './banner.component.html',
  styleUrls: ['./notice-text.css', './banner.component.css'],
  host: { '[attr.data-tone]': 'tone()' },
})
export class BannerComponent {
  readonly tone = input<BannerTone>('neutral');
  readonly closable = input(false);
  readonly close = output<void>();
}
