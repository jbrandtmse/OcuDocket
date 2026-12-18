import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, PendingTasks, effect, inject, untracked } from '@angular/core';
import { Router } from '@angular/router';

import type { LogEntry } from '../../generated/api';
import { carriedField, forgetCarried } from '../decisions/decision-origin';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { zoneName } from '../shell/clock-time';
import { EmptyStateComponent } from '../shell/empty-state.component';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { ShellApi } from '../shell/shell-api';
import { StatusComponent } from '../shell/status.component';
import { TextPipe } from '../shell/text.pipe';
import { ViewComponent } from '../shell/view.component';
import { versionedLoad } from '../shell/versioned-load';
import { LogEntryComponent } from './log-entry.component';

/**
 * The decision log at `/log`: the back link, the title, the muted line that names the browser's time zone, then one container that
 * holds either the empty sentence or one entry for each log entry the API serves, newest first, in the order served. The log loads
 * when the view opens and again whenever the frame's state version moves, in place, the answer on screen staying until the next one
 * is in; until the first answer a progress line stands where the container will be, and a failed load shows the failure notice,
 * whose "Try again" loads once more. The first answer of an open is reported to the guide as the log being open; a failed first load
 * reports nothing. The view holds the app unstable until its first answer is in (or it is destroyed), so that a scroll position is
 * applied only once the entries are drawn. A navigation may carry the id of one entry under `packList` in its state (the result
 * notice's "See the pack list" does; the address stays `#/log`): that entry's pack list opens on arrival, and once the page is placed
 * after the first answer the entry is scrolled into view, once, below the sticky header; the id is then dropped from the history
 * entry, so that the browser's Back and a reload find the log where the reader left it. An id the log does not list opens and
 * scrolls nothing.
 */
@Component({
  selector: 'ocu-decision-log',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [EmptyStateComponent, FailureNoticeComponent, LogEntryComponent, ProgressLineComponent, StatusComponent, TextPipe, ViewComponent],
  templateUrl: './decision-log.component.html',
  styleUrl: './decision-log.component.css',
})
export class DecisionLogComponent {
  private readonly api = inject(ShellApi);
  private readonly loaded = versionedLoad<LogEntry[]>(async () => (await this.api.listLogEntries()).data);

  protected readonly state = this.loaded.state;
  /** The latest answer; it stays while a later load is under way or has failed. */
  protected readonly entries = this.loaded.value;
  /** The failure notice's "Try again": the one call. */
  protected readonly reload = this.loaded.reload;
  /** The short name of the browser's time zone at this moment; null when the browser gives none. */
  protected readonly zone = zoneName();
  /** The id of the entry whose pack list the navigation asked to open, read once; null when it asked none. */
  protected readonly carried = carriedField(inject(Router), 'packList');
  private readonly element = inject<ElementRef<HTMLElement>>(ElementRef);
  private readonly keeper = inject(ScrollKeeper);

  constructor() {
    const guide = inject(Guide);
    let release: (() => void) | null = inject(PendingTasks).add();
    const done = (): void => {
      release?.();
      release = null;
    };
    effect(() => {
      if (this.state() !== 'loading') done();
    });
    inject(DestroyRef).onDestroy(done);
    let reported = false;
    effect(() => {
      if (this.state() !== 'ready' || reported) return;
      reported = true;
      untracked(() => {
        guide.report(GUIDE_EVENT.logOpen);
        void this.showCarried();
      });
    });
  }

  /**
   * Scrolls the entry the navigation named to the top of the window, once the page is placed, and drops the id from the history
   * entry; nothing scrolls when the entry is not listed.
   */
  private async showCarried(): Promise<void> {
    const id = this.carried;
    if (id === null) return;
    await this.keeper.whenPlaced();
    forgetCarried('packList');
    const rows = Array.from(this.element.nativeElement.querySelectorAll<HTMLElement>('ocu-log-entry'));
    rows.find((row) => row.getAttribute('data-entry') === id)?.scrollIntoView({ block: 'start' });
  }
}
