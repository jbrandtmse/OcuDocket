import { ChangeDetectionStrategy, Component } from '@angular/core';

/**
 * Two buttons side by side. The caller marks the button that changes nothing `safe` and the one that acts `act`; the safe one
 * always comes first in the DOM and in reading order, whatever the order the caller wrote them in.
 */
@Component({
  selector: 'ocu-button-pair',
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './button-pair.component.html',
  styleUrl: './button-pair.component.css',
})
export class ButtonPairComponent {}
