import { NgTemplateOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, Injector, OnInit, TemplateRef, computed, contentChild, effect, inject, input, model, output, signal, untracked } from '@angular/core';

import { StringKey } from '../../generated/strings';
import { FailureNoticeComponent } from './failure-notice.component';
import { FigureLinkComponent } from './figure-link.component';
import { Frame } from './frame';
import { IconName } from './icon.component';
import { ProgressLineComponent } from './progress-line.component';
import { StatusComponent } from './status.component';

let nextRegion = 0;

type Region<T> = { readonly kind: 'loading' } | { readonly kind: 'failed' } | { readonly kind: 'loaded'; readonly value: T };

/**
 * Content that opens right under its control and pushes the rest down. A press on the control opens it and calls the caller's
 * `load` again; a second press on the same control closes it, and so does a write of `expanded` by the caller. The content is a projected `ng-template`
 * whose `$implicit` is the loaded value. While `load` is pending a progress line stands in the region, and when it rejects the
 * failure notice does, its "Try again" loading again. With `openOnArrival` the content opens once, when the component starts, as a press
 * on the control would open it. The control's words are the catalog keys `closed` and `open` or, when given, the served `closedText`
 * and `openText`. With `reloadOnVersion`, a move of the frame's state version while the content is open loads it again in place: the
 * content, or a failure notice that stands, stays until the new answer, and a failed load shows the failure notice. A change of `reloadKey` does the same.
 * `expanded` is the state, after each press and when the content opens on arrival; `openChange` says each change of it, whether a
 * press or the caller made it. With `ownControl` false no control is drawn: the caller opens and closes the content by writing
 * `expanded`, which loads and drops a pending answer exactly as a press does, and may give the region's id through `region`, so that its own control can name it in `aria-controls`.
 */
@Component({
  selector: 'ocu-in-place',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [FailureNoticeComponent, FigureLinkComponent, NgTemplateOutlet, ProgressLineComponent, StatusComponent],
  templateUrl: './in-place.component.html',
  styleUrl: './in-place.component.css',
})
export class InPlaceComponent<T = unknown> implements OnInit {
  readonly closed = input<StringKey>();
  readonly open = input<StringKey>();
  /** The closed words as the API serves them; they win over `closed`. */
  readonly closedText = input<string>();
  /** The open words as the API serves them; they win over `open`. */
  readonly openText = input<string>();
  readonly icon = input<IconName>();
  /** The type size of the control's words, passed to the figure link. */
  readonly linkType = input<'body-strong' | 'label'>('body-strong');
  readonly load = input.required<() => Promise<T>>();
  /** Whether the content is open on arrival; it opens and loads once, at the start. */
  readonly openOnArrival = input(false);
  /** Whether an open block loads again, in place, when the frame's state version moves. */
  readonly reloadOnVersion = input(false);
  /** A value whose change, while the content is open, loads it again in place, as a move of the state version does. */
  readonly reloadKey = input<unknown>();
  /** Whether the shell's figure link is drawn; false when the caller has its own control and writes `expanded`. */
  readonly ownControl = input(true);
  /** The region's id as the caller names it in its own control's `aria-controls`; absent, one is generated. */
  readonly region = input<string>();
  /** Whether the content is open. A write from outside opens or closes as a press does; `openChange` follows every change. */
  readonly expanded = model(false);
  /** Whether the content is open, after each change of `expanded`: a press, an opening on arrival or a write from outside. */
  readonly openChange = output<boolean>();

  protected readonly content = contentChild.required(TemplateRef);
  protected readonly answer = signal<Region<T>>({ kind: 'loading' });
  protected readonly loadedValue = computed(() => {
    const answer = this.answer();
    return answer.kind === 'loaded' ? answer.value : undefined;
  });
  private readonly generatedId = `ocu-in-place-${nextRegion++}`;
  protected readonly regionId = computed(() => this.region() ?? this.generatedId);

  private readonly injector = inject(Injector);
  private requests = 0;
  private seenVersion: string | null | undefined = undefined;
  private seenKey: { readonly key: unknown } | undefined = undefined;
  private seenExpanded = false;

  constructor() {
    effect(() => {
      if (!this.reloadOnVersion()) return;
      const version = this.injector.get(Frame).version();
      untracked(() => {
        const moved = this.seenVersion !== undefined && version !== this.seenVersion;
        this.seenVersion = version;
        if (moved && this.expanded()) void this.run(this.answer().kind !== 'loading');
      });
    });
  }

  private readonly watchKey = effect(() => {
    const key = this.reloadKey();
    untracked(() => {
      const moved = this.seenKey !== undefined && key !== this.seenKey.key;
      this.seenKey = { key };
      if (moved && this.expanded()) void this.run(this.answer().kind !== 'loading');
    });
  });

  /** Every change of `expanded`, from the control or from outside, loads or drops a pending answer: one path for both. */
  private readonly watchExpanded = effect(() => {
    const expanded = this.expanded();
    untracked(() => {
      if (expanded === this.seenExpanded) return;
      this.seenExpanded = expanded;
      if (expanded) void this.reload();
      else this.requests += 1;
      this.openChange.emit(expanded);
    });
  });

  ngOnInit(): void {
    if (this.openOnArrival()) this.expanded.set(true);
  }

  /** Loads again, with the progress line; the answer of a load that a later press or a close has overtaken is dropped. */
  protected readonly reload = (): Promise<void> => this.run(false);

  /** One load; with `keep` what the region shows, the content or the failure notice, stays until the answer comes. */
  private async run(keep: boolean): Promise<void> {
    const request = (this.requests += 1);
    if (!keep) this.answer.set({ kind: 'loading' });
    try {
      const value = await this.load()();
      if (request === this.requests) this.answer.set({ kind: 'loaded', value });
    } catch {
      if (request === this.requests) this.answer.set({ kind: 'failed' });
    }
  }
}
