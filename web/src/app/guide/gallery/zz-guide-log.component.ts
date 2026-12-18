import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { TextPipe } from '../../shell/text.pipe';
import { ViewComponent } from '../../shell/view.component';
import { GUIDE_EVENT } from '../events';
import { Guide } from '../guide-state';

/** A test-only view that reports `logOpen` when it opens, as the decision log's view will. */
@Component({
  selector: 'ocu-guide-harness-log',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe, ViewComponent],
  templateUrl: './zz-guide-log.component.html',
})
export class ZzGuideLogComponent {
  constructor() {
    inject(Guide).report(GUIDE_EVENT.logOpen);
  }
}
