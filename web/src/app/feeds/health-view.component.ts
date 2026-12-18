import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';

import type { FeedHealth } from '../../generated/api';
import { EmptyStateComponent } from '../shell/empty-state.component';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { formatInstant } from '../shell/clock-time';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ShellApi } from '../shell/shell-api';
import { TextPipe } from '../shell/text.pipe';
import { ViewComponent } from '../shell/view.component';
import { versionedLoad } from '../shell/versioned-load';
import { StatusComponent } from '../shell/status.component';

/**
 * The view of the weather feed's health at `/feeds`: the back link, the title, then one container with one row. The row holds the
 * feed's name and its readings side by side, wrapping where narrow: since when it counts (the one clock helper), the attempts, the
 * errors, and one reading for each type of error the API serves, in the order served. When the API serves a one-line state instead of
 * types, that line stands in the types' place and no table or empty list shows. Every figure, name and line is the API's, shown as it
 * comes; the screen's own words are the three labels. The feed health loads when the view opens and again whenever the frame's state
 * version moves, in place, the answer on screen staying until the next one is in; until the first answer a progress line stands where
 * the container will be, and a failed load shows the failure notice, whose "Try again" loads once more.
 */
@Component({
  selector: 'ocu-health-view',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [EmptyStateComponent, FailureNoticeComponent, ProgressLineComponent, StatusComponent, TextPipe, ViewComponent],
  templateUrl: './health-view.component.html',
  styleUrl: './health-view.component.css',
})
export class HealthViewComponent {
  private readonly api = inject(ShellApi);
  private readonly loaded = versionedLoad<FeedHealth>(async () => (await this.api.getFeeds()).data);

  protected readonly state = this.loaded.state;
  /** The latest answer; it stays while a later load is under way or has failed. */
  protected readonly feed = this.loaded.value;
  /** The failure notice's "Try again": the one call. */
  protected readonly reload = this.loaded.reload;
  /** The instant counting started, as the shell's one formatter shows it; empty when the answer's instant is not one. */
  protected readonly since = computed(() => {
    const feed = this.feed();
    return feed === undefined ? '' : (formatInstant(feed.countingSince, 'date-time') ?? '');
  });
}
