import { ChangeDetectionStrategy, Component, DestroyRef, computed, inject, input, signal } from '@angular/core';

import { StringKey, strings } from '../../generated/strings';
import { IconComponent } from './icon.component';
import { fill } from './text.pipe';

/**
 * The words a progress line shows and the one change of words after ten seconds. The first words are the catalog's `text` or, when the
 * API serves them, `served` as they are; `later` is optional and takes over after ten seconds.
 */
export interface ProgressWords {
  readonly text?: StringKey;
  readonly served?: string;
  readonly params?: Readonly<Record<string, string | number>>;
  readonly later?: StringKey;
  readonly laterParams?: Readonly<Record<string, string | number>>;
}

/** Ten seconds after a progress line is created its words change once to `later`. */
export const PROGRESS_LATER_MS = 10_000;

/**
 * A wait the screen cannot measure: a spinner, one line of words and a bar that travels along its track and never fills. It
 * shows no percentage. The only timer of the notice family: one change of words, cleared when the line is destroyed.
 */
@Component({
  selector: 'ocu-progress-line',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent],
  templateUrl: './progress-line.component.html',
  styleUrl: './progress-line.component.css',
})
export class ProgressLineComponent {
  readonly text = input<StringKey>();
  /** The words the API serves, shown as they are in place of `text` until `later` takes over. */
  readonly served = input<string>();
  readonly params = input<Readonly<Record<string, string | number>>>();
  readonly later = input<StringKey>();
  readonly laterParams = input<Readonly<Record<string, string | number>>>();

  private readonly waited = signal(false);

  protected readonly shown = computed(() => {
    const later = this.later();
    if (this.waited() && later !== undefined) return fill(strings[later], this.laterParams() ?? {});
    const served = this.served();
    if (served !== undefined) return served;
    const text = this.text();
    return text === undefined ? '' : fill(strings[text], this.params() ?? {});
  });

  constructor() {
    const timer = setTimeout(() => this.waited.set(true), PROGRESS_LATER_MS);
    inject(DestroyRef).onDestroy(() => clearTimeout(timer));
  }
}
