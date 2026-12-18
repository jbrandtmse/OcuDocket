import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';

import { ApproveNoticeComponent } from '../decisions/approve-notice.component';
import { DecisionListAnswer } from '../decisions/decision-list-answer';
import { HomeNotice } from '../decisions/home-notice';
import { ChangedFigures } from '../shell/changed-figures';
import { StatusPillComponent } from '../shell/status-pill.component';
import { StatusComponent } from '../shell/status.component';
import { TextPipe } from '../shell/text.pipe';

/**
 * The home view's count slot: the API's own count text in display-lg and, on its baseline, the line that says who decides. It reads
 * the load that the list shares and shows nothing until that load has an answer, and nothing while its latest load has failed:
 * the failure notice is the list's. Above the count stands the notice that an Approve left, whatever the load's state; with none,
 * nothing stands there. The notice stands in a quiet `ocu-status` (no role): its words are spoken by the root's main region, which
 * is in the page before the notice arrives, so the slot, which is created with the notice in it, announces nothing, and the count
 * itself is not announced. While the record of changed figures marks the count, the figure shows the changed look and the neutral
 * "Changed" pill follows it.
 */
@Component({
  selector: 'ocu-decision-count',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ApproveNoticeComponent, StatusComponent, StatusPillComponent, TextPipe],
  templateUrl: './decision-count.component.html',
  styleUrl: './decision-count.component.css',
})
export class DecisionCountComponent {
  private readonly answer = inject(DecisionListAnswer);
  protected readonly changed = inject(ChangedFigures).count;
  protected readonly notice = inject(HomeNotice).notice;

  protected readonly figure = computed(() => {
    const load = this.answer.current();
    return load !== undefined && load.state() === 'ready' ? (load.value()?.count ?? null) : null;
  });
}
