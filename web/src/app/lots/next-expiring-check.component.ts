import { DOCUMENT } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';

import { ApiError, type Envelope, type NextExpiringLot, type TaskCheck } from '../../generated/api';
import { nextExpiringExample } from '../../generated/examples';
import { StringKey, strings } from '../../generated/strings';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { ButtonPrimaryComponent } from '../shell/button-primary.component';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { Frame } from '../shell/frame';
import { InPlaceComponent } from '../shell/in-place.component';
import type { ProgressWords } from '../shell/progress-line.component';
import { Session, SignInFile } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { TextPipe, fill } from '../shell/text.pipe';
import { ViewComponent } from '../shell/view.component';
import { checkSummary } from '../task-check/check-summary';
import { TaskCheckTableComponent } from '../task-check/task-check-table.component';
import { CopyBoxComponent } from './copy-box.component';
import { StatusComponent } from '../shell/status.component';

/** The two answers of one run: the example call's and the task check's. The call is null when it answered 404 `unknown-part` (the data does not hold the example's part): the check is shown without the call's sentence. */
interface Answered {
  readonly call: (Envelope & { data: NextExpiringLot }) | null;
  readonly check: Envelope & { data: TaskCheck };
}

/**
 * Task check 2: what the contest asks, the example's address (on the online demo, the whole command with the demo's shared account)
 * to copy, and "Run the example". A run makes the real call, then reads the check, and shows the API's sentence, the check's table
 * with the mark of its row and the full response of the call. The answer is a snapshot: it does not load again when the state
 * version moves, and a new press runs the example again and replaces it. Either request failing shows the failure notice, whose
 * "Try again" runs the example again. The guide hears `taskTwoAnswered`, with the check's summary, once both requests have answered.
 * A call that answers with the code `unknown-part` (404) is not a failure: the data holds no such part, the check still answers (its row says there is
 * no lot), so the view skips the call's sentence and full response, shows the check's table and reports `taskTwoAnswered`. The view
 * writes no sentence of its own for it.
 */
@Component({
  selector: 'ocu-next-expiring-check',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonPrimaryComponent, CopyBoxComponent, FailureNoticeComponent, InPlaceComponent, StatusComponent, TaskCheckTableComponent, TextPipe, ViewComponent],
  templateUrl: './next-expiring-check.component.html',
  styleUrls: ['./code-box.css', './next-expiring-check.component.css'],
})
export class NextExpiringCheckComponent {
  private readonly api = inject(ShellApi);
  private readonly guide = inject(Guide);
  private readonly frame = inject(Frame);
  private readonly origin = inject(DOCUMENT).location.origin;
  private readonly file = signal<SignInFile | null>(null);

  protected readonly progress = signal<ProgressWords | null>(null);
  protected readonly failed = signal(false);
  protected readonly answered = signal<Answered | null>(null);

  /** The shared account of the online demo; null on a local install. */
  private readonly account = computed(() => {
    const file = this.file();
    return this.frame.demo() && file !== null && file.demo ? file : null;
  });

  /** The address of the example call. */
  protected readonly address = `${this.origin}${strings['calls.next-expiring.path']}?${strings['calls.next-expiring.part']}=${nextExpiringExample.part}`;

  /** What the box holds: the address, or on the online demo the whole command. */
  protected readonly boxText = computed(() => {
    const account = this.account();
    return account === null ? this.address : fill(strings['lots.task.command'], { name: account.name, password: account.password, address: this.address });
  });
  protected readonly demo = computed(() => this.account() !== null);
  protected readonly copyKey = computed<StringKey>(() => (this.demo() ? 'lots.task.copy-command' : 'lots.task.copy-address'));
  protected readonly lineKey = computed<StringKey>(() => (this.demo() ? 'lots.task.command-line' : 'lots.task.refused'));

  constructor() {
    inject(Session)
      .signInFile()
      .then(
        (file) => this.file.set(file),
        () => this.file.set(null),
      );
  }

  /** The call, then the check. A press while a run is going on does nothing. */
  protected readonly run = async (): Promise<void> => {
    if (this.progress() !== null) return;
    this.failed.set(false);
    this.answered.set(null);
    this.progress.set({ text: 'lots.task.calling' });
    try {
      const call = await this.api.getNextExpiringLot({ part: nextExpiringExample.part }).catch((error: unknown) => {
        if (error instanceof ApiError && error.code === 'unknown-part') return null;
        throw error;
      });
      const check = await this.api.getNextExpiringTaskCheck();
      this.answered.set({ call, check });
      this.guide.report(GUIDE_EVENT.taskTwoAnswered, checkSummary(check.data));
    } catch {
      this.failed.set(true);
    } finally {
      this.progress.set(null);
    }
  };

  /** The held call, as the full response. */
  protected readonly full = (): Promise<unknown> => Promise.resolve(this.answered()?.call ?? null);

  protected json(value: unknown): string {
    return JSON.stringify(value, null, 2);
  }
}
