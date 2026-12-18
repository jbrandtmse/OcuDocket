import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { StringKey } from '../../generated/strings';
import { ButtonBase } from './button.base';
import { ProgressLineComponent } from './progress-line.component';
import { StatusComponent } from './status.component';
import { TextPipe } from './text.pipe';

let nextReason = 0;

/** Why a primary button cannot be pressed: the words stand beside it. Without a `reason` the button is disabled and no words stand beside it. */
export interface Unavailable {
  readonly reason?: StringKey;
  readonly params?: Readonly<Record<string, string | number>>;
}

/**
 * The one filled button of a container: the label is the projected content. Unavailable it is natively disabled and its reason
 * stands beside it as its description.
 */
@Component({
  selector: 'ocu-button-primary',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ProgressLineComponent, StatusComponent, TextPipe],
  templateUrl: './button-primary.component.html',
  styleUrls: ['./button.css', './button-primary.component.css'],
})
export class ButtonPrimaryComponent extends ButtonBase {
  readonly unavailable = input<Unavailable | null>(null);

  protected readonly reasonId = `ocu-button-reason-${nextReason++}`;
}
