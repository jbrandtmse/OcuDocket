import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { ButtonBase } from './button.base';
import { ProgressLineComponent } from './progress-line.component';
import { StatusComponent } from './status.component';

export type SecondaryTone = 'neutral' | 'action';

/**
 * An outlined button: the label is the projected content. It has no unavailable state; whatever cannot be done is not offered.
 */
@Component({
  selector: 'ocu-button-secondary',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ProgressLineComponent, StatusComponent],
  templateUrl: './button-secondary.component.html',
  styleUrls: ['./button.css', './button-secondary.component.css'],
})
export class ButtonSecondaryComponent extends ButtonBase {
  readonly tone = input<SecondaryTone>('neutral');
}
