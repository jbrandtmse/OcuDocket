import { NgTemplateOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';

import { ApiError } from '../../generated/api';
import { StringKey, strings } from '../../generated/strings';
import { BrandComponent } from './brand.component';
import { ButtonPrimaryComponent } from './button-primary.component';
import { ButtonSecondaryComponent } from './button-secondary.component';
import { FailureNoticeComponent } from './failure-notice.component';
import { ProgressWords } from './progress-line.component';
import { ResultNoticeComponent } from './result-notice.component';
import { Session, SignInFile } from './session';
import { TextPipe } from './text.pipe';
import { StatusComponent } from './status.component';

/** Which button a sign-in was started from. */
type Origin = 'form' | 'demo';

/** What a sign-in that did not succeed left, and under which button it shows. */
interface Outcome {
  readonly origin: Origin;
  readonly refused: boolean;
}

/** One notice in the place of a button: a warning or success sentence, or the failure notice. */
interface Placed {
  readonly failure: boolean;
  readonly tone: 'success' | 'warning';
  readonly text: StringKey;
}

const CHECKING: ProgressWords = { text: 'shell.sign-in.checking' };

/**
 * The sign-in: the mark, a title, the line under it that says what OcuDocket is, a Name field, a Password field with a way to show
 * it, and the button. On the online demo the button "Enter the demo" stands above the fields as the one filled button. A refusal
 * keeps what was typed. The screen reads sign-in.json first and shows the failure notice when it cannot be read. The panel's first
 * region (the one that holds that failure notice) stands from the panel's first render and speaks the words of the one notice that
 * stands above a button (the session notice, a refusal or a failed sign-in) once the form is drawn, as a visually hidden twin; the
 * notice itself stands in a quiet host with no role, so one region holds the words and only its content changes.
 */
@Component({
  selector: 'ocu-sign-in',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [BrandComponent, ButtonPrimaryComponent, ButtonSecondaryComponent, FailureNoticeComponent, NgTemplateOutlet, ResultNoticeComponent, StatusComponent, TextPipe],
  templateUrl: './sign-in.component.html',
  styleUrls: ['../decisions/spoken.css', './sign-in.component.css'],
})
export class SignInComponent {
  private readonly session = inject(Session);

  protected readonly file = signal<SignInFile | null>(null);
  protected readonly unreadable = signal(false);
  protected readonly showing = signal(false);
  protected readonly busy = signal<Origin | null>(null);
  protected readonly outcome = signal<Outcome | null>(null);
  protected readonly checking = CHECKING;

  /**
   * The words of the one notice that stands above a button (at most one origin has one), once the form is drawn; null while
   * sign-in.json is unread or unreadable.
   */
  protected readonly spoken = computed(() => {
    if (this.unreadable() || this.file() === null) return null;
    const shown = this.placed('demo') ?? this.placed('form');
    return shown === null ? null : strings[shown.text];
  });

  private last: { readonly origin: Origin; readonly name: string; readonly password: string } | null = null;

  constructor() {
    void this.load();
  }

  /** Reads sign-in.json; the failure notice's "Try again" calls it again. */
  protected readonly load = async (): Promise<void> => {
    try {
      this.file.set(await this.session.signInFile());
      this.unreadable.set(false);
    } catch {
      this.unreadable.set(true);
    }
  };

  /** Repeats the sign-in that the failure notice stands for. */
  protected readonly again = async (): Promise<void> => {
    if (this.last) await this.attempt(this.last.origin, this.last.name, this.last.password);
  };

  /** The one notice that stands directly above the button of this origin, if any. */
  protected placed(origin: Origin): Placed | null {
    const outcome = this.outcome();
    if (outcome !== null) {
      if (outcome.origin !== origin) return null;
      const demo = this.file()?.demo === true;
      return outcome.refused
        ? { failure: false, tone: 'warning', text: demo ? 'shell.sign-in.refused-demo' : 'shell.sign-in.refused' }
        : { failure: true, tone: 'warning', text: 'shell.failure.message' };
    }
    const notice = this.session.notice();
    const home: Origin = this.file()?.demo === true ? 'demo' : 'form';
    if (notice === null || origin !== home) return null;
    if (notice === 'signed-out') return { failure: false, tone: 'success', text: 'shell.sign-in.signed-out' };
    return { failure: false, tone: 'warning', text: notice === 'ended' ? 'shell.sign-in.ended' : 'shell.sign-in.ended-action' };
  }

  protected toggle(): void {
    this.showing.update((shown) => !shown);
  }

  protected submit(event: Event, name: string, password: string): void {
    event.preventDefault();
    void this.attempt('form', name, password);
  }

  protected enterDemo(file: SignInFile): void {
    if (file.demo) void this.attempt('demo', file.name, file.password);
  }

  /** A sign-in: the pressed button gives way to the progress line, any notice goes, and a second press calls nothing. */
  private async attempt(origin: Origin, name: string, password: string): Promise<void> {
    if (this.busy() !== null) return;
    this.last = { origin, name, password };
    this.outcome.set(null);
    this.session.notice.set(null);
    this.busy.set(origin);
    try {
      await this.session.signIn(name, password);
    } catch (error) {
      this.outcome.set({ origin, refused: error instanceof ApiError && error.status === 401 });
    } finally {
      this.busy.set(null);
    }
  }
}
