import { ChangeDetectionStrategy, Component, input } from '@angular/core';
import { RouterLink } from '@angular/router';

import { ButtonSecondaryComponent } from './button-secondary.component';
import { ResultNoticeComponent } from './result-notice.component';
import { TextPipe } from './text.pipe';

/**
 * The one failure notice of the screen: a warning notice with no lead word, its sentence and "Try again", which calls the
 * caller's `read` and nothing else, once at a time. Whatever `read` throws or rejects with is not shown; the notice stays. With `decisionLog`, a
 * router path, it also says the decision log shows whether an action was applied and links to it.
 */
@Component({
  selector: 'ocu-failure-notice',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonSecondaryComponent, ResultNoticeComponent, RouterLink, TextPipe],
  templateUrl: './failure-notice.component.html',
  styleUrl: './failure-notice.component.css',
})
export class FailureNoticeComponent {
  readonly read = input.required<() => unknown>();
  readonly decisionLog = input<string | null>(null);

  private reading = false;

  protected async tryAgain(): Promise<void> {
    if (this.reading) return;
    this.reading = true;
    try {
      await this.read()();
    } catch {
      // The notice stays and shows nothing of the cause.
    } finally {
      this.reading = false;
    }
  }
}
