import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { IconComponent } from './icon.component';

export type NoticeTone = 'success' | 'warning';

/**
 * What an action did: a band with a left edge, an icon, an optional lead word (content marked `lead`) and the sentences. It is
 * announced politely when it stands in an `ocu-status` region, which every user of it provides; it never takes focus and never goes
 * away by itself.
 */
@Component({
  selector: 'ocu-result-notice',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent],
  templateUrl: './result-notice.component.html',
  styleUrls: ['./notice-text.css', './result-notice.component.css'],
  host: { '[attr.data-tone]': 'tone()' },
})
export class ResultNoticeComponent {
  readonly tone = input<NoticeTone>('success');
}
