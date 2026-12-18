import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import { IconComponent, IconName } from './icon.component';

export type PillTone = 'neutral' | 'recommended' | 'success' | 'warning' | 'guide';

/**
 * A kind or a state with its word, never a control. The word is the projected content. A warning always carries the triangle,
 * and a success carries the check only when `check` is set.
 */
@Component({
  selector: 'ocu-status-pill',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent],
  templateUrl: './status-pill.component.html',
  styleUrl: './status-pill.component.css',
  host: { class: 'type-label', '[attr.data-tone]': 'tone()' },
})
export class StatusPillComponent {
  readonly tone = input<PillTone>('neutral');
  readonly check = input(false);

  protected readonly icon = computed<IconName | null>(() => {
    if (this.tone() === 'warning') return 'triangle-alert';
    return this.tone() === 'success' && this.check() ? 'check' : null;
  });
}
