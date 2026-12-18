import { ChangeDetectionStrategy, Component, DestroyRef, PendingTasks, computed, effect, inject, untracked } from '@angular/core';

import type { Job } from '../../generated/api';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { Frame } from '../shell/frame';
import { LargeAmountStepComponent } from '../shell/large-amount-step.component';
import { PressLock } from '../shell/press-lock';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ShellApi } from '../shell/shell-api';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { versionedLoad } from '../shell/versioned-load';
import { ConfirmNoticeComponent } from './confirm-notice.component';
import { ConfirmPress, ConfirmView } from './confirm-press';
import { JobRowComponent } from './job-row.component';
import { StripAnswer } from './strip-answer';
import { WarningRowComponent } from './warning-row.component';
import { StatusComponent } from '../shell/status.component';

/**
 * The home view's "To do and watch" slot: its title over one container that holds the jobs and the pack-first list, then the
 * warnings, each as the API serves them and in its order. It loads `getStrip` when it starts and while the frame's state version
 * moves, and only then. The title and the container are always there: until the first answer the shell's progress line stands in the
 * container, and a failed load shows the failure notice there. While its first load is under way the app is not stable, so that the
 * shell puts the page where a way back belongs only once the strip stands there. Confirm goes through the root `ConfirmPress`: the
 * strip passes each row the press its job carries, whether a press of the screen is in flight and the "Try again" of its notice,
 * and draws the large-amount step for the job that asks first; the step closes with nothing sent when changes stop and when the
 * strip is left. The press of a job that the strip no longer serves stands alone in the place its row had, or after the last job,
 * before the warnings. A press answered 503 `no-outcome` is dropped once the strip reads its job confirmed or failed, so that the
 * notice does not come back alone if the job then leaves the strip. The notice's "Try again" reads the strip again and, once it has
 * answered, drops the press it left. While the strip is on screen it publishes its one load in the root `StripAnswer`, for the
 * guide to read, and clears it when it leaves.
 */
@Component({
  selector: 'ocu-todo-strip',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ConfirmNoticeComponent, FailureNoticeComponent, JobRowComponent, LargeAmountStepComponent, ProgressLineComponent, StatusComponent, StatusPillComponent, TextPipe, WarningRowComponent],
  templateUrl: './todo-strip.component.html',
  styleUrl: './todo-strip.component.css',
})
export class TodoStripComponent {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);
  protected readonly press = inject(ConfirmPress);
  protected readonly lock = inject(PressLock);

  private readonly loaded = versionedLoad(async () => (await this.api.getStrip()).data);
  protected readonly state = this.loaded.state;
  protected readonly strip = this.loaded.value;

  /** The failure notice's "Try again": the one call, then the strip. */
  protected readonly reload = this.loaded.reload;

  /** The press that stands now when its job is no longer one of the served jobs. */
  protected readonly orphan = computed(() => {
    const jobs = this.strip()?.jobs;
    const current = this.press.current();
    return jobs !== undefined && current !== null && !jobs.some((job) => job.uid === current.uid) ? current : null;
  });

  /** The press that `job` shows in its row: the one it carries, except that a `no-outcome` notice goes once the strip reads the job confirmed or failed. */
  protected shownFor(job: Job): ConfirmView | null {
    const view = this.press.viewFor(job.uid);
    return view?.kind === 'no-outcome' && job.state !== 'open' ? null : view;
  }

  /** The "Try again" of a press's notice: the strip is read again, and the press it left is dropped once the strip has answered. */
  protected readonly retry = async (): Promise<void> => {
    const uid = this.press.current()?.uid;
    await this.loaded.reload();
    if (this.state() === 'ready' && uid !== undefined) this.press.clear(uid);
  };

  constructor() {
    const answer = inject(StripAnswer);
    answer.current.set(this.loaded);
    let release: (() => void) | null = inject(PendingTasks).add();
    const done = (): void => {
      release?.();
      release = null;
    };
    effect(() => {
      if (this.state() !== 'loading') done();
    });
    effect(() => {
      if (this.frame.changesStopped()) untracked(() => this.press.back());
    });
    effect(() => {
      const current = this.press.current();
      if (current?.view.kind !== 'no-outcome') return;
      const job = this.strip()?.jobs.find((one) => one.uid === current.uid);
      if (job !== undefined && job.state !== 'open') untracked(() => this.press.clear(current.uid));
    });
    inject(DestroyRef).onDestroy(() => {
      done();
      if (answer.current() === this.loaded) answer.current.set(undefined);
      this.press.back();
    });
  }
}
