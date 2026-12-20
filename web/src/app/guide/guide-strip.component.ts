import { DOCUMENT } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, computed, inject, signal, viewChild } from '@angular/core';
import { NavigationEnd, Router, RouterLink } from '@angular/router';

import { StringKey, strings } from '../../generated/strings';
import { ButtonPrimaryComponent } from '../shell/button-primary.component';
import { ButtonSecondaryComponent } from '../shell/button-secondary.component';
import { formatInstant } from '../shell/clock-time';
import { Frame } from '../shell/frame';
import { IconComponent } from '../shell/icon.component';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe, fill } from '../shell/text.pipe';
import { Guide } from './guide-state';
import { GuideLine, StripStep, partOf } from './steps';

type StepState = 'done' | 'current' | 'upcoming';

const PART_LABELS: Readonly<Record<1 | 2, StringKey>> = { 1: 'guide.part.try', 2: 'guide.part.tasks' };

/** The words a step's state shows to a screen reader. */
const STATE_WORDS: Readonly<Record<StepState, StringKey>> = { done: 'guide.state.done', current: 'guide.state.current', upcoming: 'guide.state.upcoming' };

/**
 * The guide strip, under the banner: the introduction line, row one (the tag, the time, the "Next" line, "Open it" at a step that
 * opens a view, and "Hide guide"), then each present part with its steps. When every present step is done or waiting it shows the
 * finish instead: row one with "Done", "Run again" and "Hide guide", and one paragraph of the finish's sentences. The strip reads the
 * guide's state and reports nothing: a step is done only by an event a view reports.
 */
@Component({
  selector: 'ocu-guide-strip',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonPrimaryComponent, ButtonSecondaryComponent, IconComponent, RouterLink, StatusPillComponent, TextPipe],
  templateUrl: './guide-strip.component.html',
  styleUrl: './guide-strip.component.css',
})
export class GuideStripComponent {
  protected readonly guide = inject(Guide);
  private readonly frame = inject(Frame);
  private readonly router = inject(Router);
  private readonly document = inject(DOCUMENT);
  private readonly band = viewChild.required<ElementRef<HTMLElement>>('band');
  private readonly url = signal(this.router.url);

  protected readonly asOf = computed(() => this.frame.asOfText() ?? '');
  protected readonly finished = this.guide.finished;
  protected readonly stateWords = STATE_WORDS;

  /** The present parts, each with its label and its steps in number order. */
  protected readonly parts = computed(() =>
    ([1, 2] as const)
      .map((part) => ({ part, label: PART_LABELS[part], steps: this.guide.steps().filter((step) => partOf(step.number) === part) }))
      .filter((part) => part.steps.length > 0),
  );

  /** The "Next" words: the line's text with its placeholders filled. */
  protected readonly nextWords = computed(() => this.words(this.guide.nextLine()));

  /** The online demo's field after the "Next" line: the time the demo resets, or "10 minutes after a change"; null when the line has none. */
  protected readonly startsFresh = computed(() => {
    if (this.guide.nextLine()?.startsFresh !== true || !this.frame.demo()) return null;
    const at = this.frame.startsFreshAt();
    return (at === null ? null : formatInstant(at, 'time')) ?? strings['shell.header.not-due'];
  });

  /** The finish paragraph: the finish's sentences, in order, joined by a space. */
  protected readonly summary = computed(() => this.guide.finish().map((line) => this.words(line)).filter((text) => text !== '').join(' '));

  /** Where "Open it" goes: the current step's view, unless the router is on it already. */
  protected readonly opens = computed(() => {
    const opens = this.guide.current()?.opens;
    return opens === undefined || this.url().split(/[?#]/)[0] === opens ? null : opens;
  });

  constructor() {
    const subscription = this.router.events.subscribe((event) => {
      if (event instanceof NavigationEnd) this.url.set(event.urlAfterRedirects);
    });
    inject(DestroyRef).onDestroy(() => subscription.unsubscribe());
  }

  protected stateOf(step: StripStep): StepState {
    if (Object.hasOwn(this.guide.done(), step.id)) return 'done';
    return this.guide.current()?.id === step.id ? 'current' : 'upcoming';
  }

  protected open(): void {
    const to = this.opens();
    if (to !== null) void this.router.navigateByUrl(to);
  }

  /** Hides the guide, and puts the focus on the header switch, the control that brings it back. */
  protected hide(): void {
    this.guide.setOn(false);
    this.document.querySelector<HTMLElement>('ocu-guide-switch button')?.focus();
  }

  /** Starts the route again, and puts the focus on the strip's band, which both buttons leave behind. */
  protected again(): void {
    this.guide.runAgain();
    this.band().nativeElement.focus();
  }

  private words(line: GuideLine | null): string {
    // A key that is not in the catalog renders nothing, whatever a guide file says (the matrix row "Live hook").
    return line === null || !Object.hasOwn(strings, line.key) ? '' : fill(strings[line.key], line.params ?? {});
  }
}
