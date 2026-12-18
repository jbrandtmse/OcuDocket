import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { TwoCounts } from '../../generated/api';
import { TextPipe } from './text.pipe';

/**
 * A share with the two counts behind it, side by side on one line: the share in `body-strong` and, beside it, the count and the
 * total in the words of the KPI tile's counts line, in `figure`. The texts are the API's as served; no label stands over either.
 */
@Component({
  selector: 'ocu-share-counts',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './share-counts.component.html',
  styleUrl: './share-counts.component.css',
})
export class ShareCountsComponent {
  readonly counts = input.required<TwoCounts>();
}
