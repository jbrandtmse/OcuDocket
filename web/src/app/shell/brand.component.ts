import { ChangeDetectionStrategy, Component } from '@angular/core';

import { TextPipe } from './text.pipe';

/** The mark and the wordmark: the eye in the mode's file and "OcuDocket" in two tones. Story 1.8 makes them the header's home link. */
@Component({
  selector: 'ocu-brand',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './brand.component.html',
  styleUrl: './brand.component.css',
})
export class BrandComponent {}
