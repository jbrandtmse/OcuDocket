import { ChangeDetectionStrategy, Component, DestroyRef, PendingTasks, computed, effect, inject } from '@angular/core';

import { StringKey } from '../../generated/strings';
import { EmptyStateComponent } from '../shell/empty-state.component';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { Frame } from '../shell/frame';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ShellApi } from '../shell/shell-api';
import { TextPipe } from '../shell/text.pipe';
import { versionedLoad } from '../shell/versioned-load';
import { DeadlineGroupComponent } from './deadline-group.component';
import { DecisionListAnswer } from './decision-list-answer';
import { StatusComponent } from '../shell/status.component';

/**
 * The home view's list slot: the deadline groups and their rows exactly as the API serves them, in its order. It owns the one
 * `listDecisions` load, which it shares with the decision count, and it loads while the frame's state version moves, and only then.
 * Until the first answer a progress line stands where the list will be, and a failed load shows the failure notice instead. An answer
 * whose `noneLeft` is set shows one message of the catalog, chosen by the install and by the guide, and under it only the groups that
 * still hold a row: a failed decision stays in its place until a reset, and for good on an install with no saved copy. While its first load is under way the app is not stable, so
 * that the shell puts the page where a way back belongs only once the list stands there.
 */
@Component({
  selector: 'ocu-decision-list',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [DeadlineGroupComponent, EmptyStateComponent, FailureNoticeComponent, ProgressLineComponent, StatusComponent, TextPipe],
  templateUrl: './decision-list.component.html',
  styleUrl: './decision-list.component.css',
})
export class DecisionListComponent {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);

  private readonly loaded = versionedLoad(async () => (await this.api.listDecisions()).data);
  protected readonly state = this.loaded.state;
  protected readonly list = this.loaded.value;

  /**
   * The catalog key of the message that says no decision is left: the demo's, or a local install's. A local install with a saved copy
   * and the guide on gets the sentence that points to the README's reset; with the guide hidden, or with no saved copy (an IPM
   * install, which has no reset), it gets the one without that sentence.
   */
  protected readonly noneLeft = computed<StringKey | null>(() => {
    if (this.list()?.noneLeft == null) return null;
    if (this.frame.demo()) return 'decision-list.none-left.demo';
    return this.frame.guideOn() && this.frame.savedCopy() ? 'decision-list.none-left.local' : 'decision-list.none-left.local-hidden';
  });

  /**
   * The groups to draw: every served group; with `noneLeft` set, only those that carry no line saying nothing is due, so that the
   * message stands alone and a failed decision, which is not counted, keeps its place until a reset (for good on an install with no
   * saved copy).
   */
  protected readonly groups = computed(() => {
    const list = this.list();
    if (list === undefined) return [];
    return list.noneLeft == null ? list.groups : list.groups.filter((group) => group.empty == null);
  });

  /** The failure notice's "Try again": the one call, then the list. */
  protected readonly reload = this.loaded.reload;

  constructor() {
    const answer = inject(DecisionListAnswer);
    let release: (() => void) | null = inject(PendingTasks).add();
    const done = (): void => {
      release?.();
      release = null;
    };
    effect(() => {
      if (this.state() !== 'loading') done();
    });
    answer.current.set(this.loaded);
    inject(DestroyRef).onDestroy(() => {
      done();
      if (answer.current() === this.loaded) answer.current.set(undefined);
    });
  }
}
