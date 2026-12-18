import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { ButtonSecondaryComponent } from '../../shell/button-secondary.component';
import { TextPipe } from '../../shell/text.pipe';
import { ViewComponent } from '../../shell/view.component';
import { GUIDE_EVENT } from '../events';
import { Guide } from '../guide-state';
import { GuideDetail } from '../steps';

/** The detail every probe button sends: the four display texts an applied action carries. */
export const PROBE_DETAIL: GuideDetail = { title: 'A test decision', figure: 'A test figure', before: 'A test before', after: 'A test after' };

/**
 * A test-only view that stands for the views of later epics: one button for each guide event, which reports it through `Guide`
 * with a fixed detail. The browser spec presses them where a real view would report from API state.
 */
@Component({
  selector: 'ocu-zz-guide-view',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonSecondaryComponent, TextPipe, ViewComponent],
  templateUrl: './zz-guide-view.component.html',
  styleUrl: './zz-guide-view.component.css',
})
export class ZzGuideViewComponent {
  private readonly guide = inject(Guide);

  protected readonly events: readonly string[] = Object.values(GUIDE_EVENT);

  protected report(event: string): void {
    this.guide.report(event, PROBE_DETAIL);
  }
}
