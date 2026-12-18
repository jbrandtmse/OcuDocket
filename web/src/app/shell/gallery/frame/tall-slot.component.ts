import { ChangeDetectionStrategy, Component } from '@angular/core';
import { RouterLink } from '@angular/router';

import { TextPipe } from '../../text.pipe';

/** A home slot as tall as several windows, with the link to the test view in its middle. */
@Component({
  selector: 'ocu-frame-harness-tall',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [RouterLink, TextPipe],
  templateUrl: './tall-slot.component.html',
  styleUrl: './tall-slot.component.css',
})
export class TallSlotComponent {}
