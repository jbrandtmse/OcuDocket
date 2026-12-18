import { ChangeDetectionStrategy, Component, signal } from '@angular/core';

import { strings } from '../../../generated/strings';
import { BackLinkComponent } from '../back-link.component';
import { BannerComponent } from '../banner.component';
import { ButtonPairComponent } from '../button-pair.component';
import { ButtonPrimaryComponent } from '../button-primary.component';
import { ButtonSecondaryComponent } from '../button-secondary.component';
import { ClockTimeComponent } from '../clock-time.component';
import { EmptyStateComponent } from '../empty-state.component';
import { FailureNoticeComponent } from '../failure-notice.component';
import { FigureLinkComponent } from '../figure-link.component';
import { IconComponent } from '../icon.component';
import { InPlaceComponent } from '../in-place.component';
import { ProgressLineComponent, ProgressWords } from '../progress-line.component';
import { ResultNoticeComponent } from '../result-notice.component';
import { StatusComponent } from '../status.component';
import { StatusPillComponent } from '../status-pill.component';
import { TextPipe } from '../text.pipe';

const WAITING: ProgressWords = { text: 'shell.in-place.loading', later: 'shell.failure.try-again' };

/**
 * Every shared component in every state, for the Chromium check of tests in web/components. Each host that a test reads carries
 * `data-probe`. It is test-only: the production entry never imports it, and every word is an existing catalog string.
 */
@Component({
  selector: 'ocu-gallery',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [
    BackLinkComponent,
    BannerComponent,
    ButtonPairComponent,
    ButtonPrimaryComponent,
    ButtonSecondaryComponent,
    ClockTimeComponent,
    EmptyStateComponent,
    FailureNoticeComponent,
    FigureLinkComponent,
    IconComponent,
    InPlaceComponent,
    ProgressLineComponent,
    ResultNoticeComponent,
    StatusComponent,
    StatusPillComponent,
    TextPipe,
  ],
  templateUrl: './gallery.component.html',
  styleUrl: './gallery.component.css',
})
export class GalleryComponent {
  protected readonly waiting = WAITING;
  protected readonly instant = '2026-11-25T10:00:00Z';
  protected readonly freshInstant = '2026-11-25T15:19:00Z';
  /** A long catalog sentence with its spaces taken out: one word wider than the narrow column, as server text can hold. */
  protected readonly longWord = strings['common.error.not-open'].replace(/\s+/g, '');

  protected readonly primaryPresses = signal(0);
  protected readonly primaryProgress = signal<ProgressWords | null>(null);
  protected readonly secondaryPresses = signal(0);
  protected readonly secondaryProgress = signal<ProgressWords | null>(null);
  protected readonly reads = signal(0);
  protected readonly closes = signal(0);
  protected readonly loadsA = signal(0);
  protected readonly loadsB = signal(0);

  protected pressPrimary(): void {
    this.primaryPresses.update((count) => count + 1);
    this.primaryProgress.set(WAITING);
  }

  protected pressSecondary(): void {
    this.secondaryPresses.update((count) => count + 1);
    this.secondaryProgress.set(WAITING);
  }

  protected readonly read = (): void => {
    this.reads.update((count) => count + 1);
  };

  /** A load that never settles. */
  protected readonly loadA = (): Promise<string> => {
    this.loadsA.update((count) => count + 1);
    return new Promise<string>(() => undefined);
  };

  /** A load that rejects the first time and answers every time after. */
  protected readonly loadB = (): Promise<string> => {
    const count = this.loadsB() + 1;
    this.loadsB.set(count);
    return count === 1 ? Promise.reject(new Error('first load')) : Promise.resolve(strings['shell.failure.message']);
  };
}
