import { NgComponentOutlet } from '@angular/common';
import { Component, ElementRef, computed, effect, inject, signal, untracked, viewChild } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { NavigationEnd, Router, RouterOutlet } from '@angular/router';

import { HomeNotice } from '../decisions/home-notice';
import { noticeWords } from '../decisions/approve-notice.component';
import { AppHeaderComponent } from './app-header.component';
import { BannerComponent } from './banner.component';
import { ChangedFigures } from './changed-figures';
import { FailureNoticeComponent } from './failure-notice.component';
import { BannerNumber, FRAME_PARTS, Frame, atHomeAddress } from './frame';
import { ProgressLineComponent } from './progress-line.component';
import { ScrollKeeper } from './scroll-keeper';
import { Session } from './session';
import { SignInComponent } from './sign-in.component';
import { TextPipe } from './text.pipe';
import { StatusComponent } from './status.component';
import { strings } from '../../generated/strings';

/**
 * The words of a banner for a screen reader: what the banner shows (its lead, a space, its sentence), from the same catalog strings,
 * never parsed. Null when no banner shows. The changes-stopped banner (1) has two sentences: the reset sentence where the instance
 * has a saved copy (`savedCopy`, the frame's), the no-reset sentence where it has none, as the visible banner picks them.
 */
export function bannerWords(banner: BannerNumber | null, savedCopy: boolean): string | null {
  switch (banner) {
    case 1:
      return `${strings['shell.banner.stopped-lead']} ${savedCopy ? strings['shell.banner.stopped'] : strings['shell.banner.stopped-no-reset']}`;
    case 2:
      return strings['shell.banner.fresh'];
    case 3:
      return strings['shell.banner.not-available'];
    default:
      return null;
  }
}

/**
 * The screen's root. A tab that holds no token shows the sign-in in place of the routed view and never navigates, so the address it
 * was opened on stays as it was; the router starts on that address at the first sign-in (or at once for a stored session). A
 * signed-in tab shows the frame, top to bottom: the skip link, the header, the banner, the guide strip when a story provides one,
 * the notice for a status that does not answer, and the main column, which holds the routed view once the first status answer is in.
 * The frame reads the status from the first sign-in until the tab signs out. The two regions of the frame, which stand from the
 * frame's first render and across every navigation, also speak what is drawn with no live host of its own: beside its own notices,
 * the frame region holds the banner's words, and the main region holds the words of the home notice that an Approve left, while the
 * home view is the address. Each is a visually hidden twin of the visible copy, and only the region's content changes, so a screen
 * reader hears it arrive. A home notice is spoken once: when the reader leaves the home view or signs out after it was spoken, it is
 * not spoken again on a return; the notice of the next action is. The changes-stopped banner says to reset only where the instance has
 * a saved copy (the frame's `savedCopy`); an instance with none (an IPM install) is told to install again on a clean instance.
 */
@Component({
  selector: 'ocu-root',
  imports: [AppHeaderComponent, BannerComponent, FailureNoticeComponent, NgComponentOutlet, ProgressLineComponent, RouterOutlet, SignInComponent, StatusComponent, TextPipe],
  templateUrl: './root.component.html',
  styleUrls: ['../decisions/spoken.css', './root.component.css'],
})
export class RootComponent {
  protected readonly session = inject(Session);
  protected readonly frame = inject(Frame);
  protected readonly guideStrip = inject(FRAME_PARTS).guideStrip ?? null;
  protected readonly bannerSpoken = computed(() => bannerWords(this.frame.banner(), this.frame.savedCopy()));
  private readonly homeNotice = inject(HomeNotice).notice;
  /** The action turn: a new home notice comes with a new turn, and the same notice set again with a link keeps it. */
  private readonly turn = inject(ChangedFigures).epoch;
  private readonly router = inject(Router);
  private readonly atHome = signal(atHomeAddress(this.router.url));
  /** The turn whose home notice was spoken before the reader left the home view or signed out. */
  private readonly spokenTurn = signal<number | null>(null);
  protected readonly homeSpoken = computed(() => {
    const notice = this.homeNotice();
    return notice === null || !this.atHome() || this.spokenTurn() === this.turn() ? null : noticeWords(notice);
  });
  private readonly main = viewChild<ElementRef<HTMLElement>>('main');
  private started = false;

  constructor() {
    inject(ScrollKeeper).start();
    this.router.events.pipe(takeUntilDestroyed()).subscribe((event) => {
      if (!(event instanceof NavigationEnd)) return;
      const home = atHomeAddress(event.urlAfterRedirects);
      if (!home) this.leaveHome();
      this.atHome.set(home);
    });
    effect(() => {
      if (!this.session.signedIn()) {
        untracked(() => {
          this.leaveHome();
          this.frame.stop();
        });
        return;
      }
      untracked(() => {
        if (!this.started) {
          this.started = true;
          this.router.initialNavigation();
        }
        this.frame.start();
      });
    });
  }

  protected signOut(): void {
    void this.session.signOut();
  }

  /** The reader leaves the home view or signs out: a home notice spoken until now is not spoken again in its turn. */
  private leaveHome(): void {
    if (this.homeSpoken() !== null) this.spokenTurn.set(this.turn());
  }

  protected skip(event: MouseEvent): void {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    this.main()?.nativeElement.focus();
  }
}
