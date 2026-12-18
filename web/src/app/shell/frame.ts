import { DOCUMENT } from '@angular/common';
import { DestroyRef, Injectable, InjectionToken, Type, computed, inject, signal } from '@angular/core';
import { NavigationEnd, Router } from '@angular/router';

import { Session } from './session';

/** The milliseconds between two status reads while the screen is visible. The contract asks for at least one every 5 s. */
export const POLL_MS = 2000;

/**
 * A read still unanswered this long after it began counts as a read that got no answer, once at each later poll; no second read starts
 * while it is under way, and its answer is taken when it comes.
 */
const READ_LIMIT_MS = 2 * POLL_MS;

/** The parts of the frame that later stories fill: the Guide switch in the header and the guide strip under the banner. */
export interface FrameParts {
  readonly guideSwitch?: Type<unknown>;
  readonly guideStrip?: Type<unknown>;
}

export const FRAME_PARTS = new InjectionToken<FrameParts>('FRAME_PARTS', { factory: () => ({}) });

/** `idle` before the first read of a sign-in, `loading` until the first answer, `failed` when that read failed, then `ready`. */
export type FramePhase = 'idle' | 'loading' | 'failed' | 'ready';

/** The one banner that shows, by its number: 1 changes stopped, 2 the list has started fresh, 3 the address is not available. */
export type BannerNumber = 1 | 2 | 3;

/** True when a router address is the home view's: its path, without query or fragment, is `/`. */
export function atHomeAddress(url: string): boolean {
  return url.split(/[?#]/)[0] === '/';
}

/**
 * The shell's frame state for a signed-in tab. While started it reads the status through the session at every POLL_MS and
 * whenever the page becomes visible, and exposes what the header, the banner slot and the views read: the as-of text, the
 * features, the changes-stopped flag, the applied state version with a hold that views take while a step is open, and the one
 * banner. A read that is refused ends the session in the shell's client; the frame then stops.
 */
@Injectable({ providedIn: 'root' })
export class Frame {
  private readonly session = inject(Session);
  private readonly document = inject(DOCUMENT);

  private readonly phaseState = signal<FramePhase>('idle');
  private readonly failures = signal(0);
  private readonly fresh = signal(false);
  private readonly missing = signal(false);
  private readonly applied = signal<string | null>(null);
  private readonly demoState = signal(false);
  private readonly waiters: Array<() => void> = [];
  private latest: string | null = null;
  private pauses = 0;
  private generation = 0;
  private running = false;
  private inFlight: Promise<void> | null = null;
  private readSince = 0;
  private timer: ReturnType<typeof setInterval> | null = null;

  readonly phase = this.phaseState.asReadonly();
  /** The state version views load against; it holds while a pause is held. */
  readonly version = this.applied.asReadonly();
  /** True after two reads in a row got no answer, once a first answer was in; a read that stays unanswered counts as such reads. */
  readonly noAnswer = computed(() => this.phaseState() === 'ready' && this.failures() >= 2);
  readonly asOfText = computed(() => this.session.status()?.asOfText ?? null);
  /** The dataset id the status answer serves, as served; null before the first answer. */
  readonly dataset = computed(() => this.session.status()?.dataset ?? null);
  readonly features = computed<readonly string[]>(() => this.session.status()?.data?.features ?? []);
  readonly changesStopped = computed(() => this.session.status()?.data?.changesStopped ?? false);
  readonly startsFreshAt = computed(() => this.session.status()?.data?.startsFreshAt ?? null);
  /** True when the status gives the time a saved copy was captured. A reset exists only with a saved copy: a Docker install has one, an IPM install has none. */
  readonly savedCopy = computed(() => (this.session.status()?.data?.capturedAt ?? null) !== null);
  /** True on the online demo, by sign-in.json, read once at each start. */
  readonly demo = this.demoState.asReadonly();
  /** The one guide-on state every part reads. The guide's service writes it from the reader's choice. */
  readonly guideOn = signal(true);
  /** False while the guide has no step to show: then there is no strip and no switch. The guide's service sets it. */
  readonly guidePresent = signal(true);
  readonly banner = computed<BannerNumber | null>(() => (this.changesStopped() ? 1 : this.fresh() ? 2 : this.missing() ? 3 : null));

  constructor() {
    const subscription = inject(Router).events.subscribe((event) => {
      if (event instanceof NavigationEnd && !atHomeAddress(event.urlAfterRedirects)) this.missing.set(false);
    });
    inject(DestroyRef).onDestroy(() => {
      subscription.unsubscribe();
      this.stop();
    });
  }

  /** Starts reading: once at once, then at every POLL_MS while visible, and once whenever the page becomes visible. */
  start(): void {
    if (this.running) return;
    this.running = true;
    const generation = ++this.generation;
    this.phaseState.set('loading');
    this.failures.set(0);
    this.session.signInFile().then(
      (file) => {
        if (generation === this.generation) this.demoState.set(file.demo);
      },
      () => {
        if (generation === this.generation) this.demoState.set(false);
      },
    );
    this.document.addEventListener('visibilitychange', this.visibilityChanged);
    this.timer = setInterval(() => {
      if (this.hidden()) return;
      if (this.inFlight !== null && Date.now() - this.readSince >= READ_LIMIT_MS) this.fail();
      void this.refresh();
    }, POLL_MS);
    void this.refresh();
  }

  /** Stops reading and forgets this sign-in's state; the stored reset number stays with the session. */
  stop(): void {
    if (!this.running) return;
    this.running = false;
    this.generation += 1;
    this.pauses = 0;
    if (this.timer !== null) clearInterval(this.timer);
    this.timer = null;
    this.document.removeEventListener('visibilitychange', this.visibilityChanged);
    this.inFlight = null;
    this.phaseState.set('idle');
    this.failures.set(0);
    this.fresh.set(false);
    this.missing.set(false);
    this.demoState.set(false);
    this.applied.set(null);
    this.latest = null;
  }

  /** One read now, or the read already under way. It settles when the read has. */
  readonly refresh = (): Promise<void> => {
    if (!this.running || !this.session.signedIn()) return Promise.resolve();
    if (this.inFlight === null) {
      this.readSince = Date.now();
      const read = this.read().finally(() => {
        if (this.inFlight === read) this.inFlight = null;
      });
      this.inFlight = read;
    }
    return this.inFlight;
  };

  /** Settles when a first status answer is in; at once when it already is. */
  whenAnswered(): Promise<void> {
    return this.phaseState() === 'ready' ? Promise.resolve() : new Promise<void>((resolve) => this.waiters.push(resolve));
  }

  /** Holds the applied version until the returned release is called; the latest version applies when the last hold is released. */
  pause(): () => void {
    this.pauses += 1;
    const generation = this.generation;
    let released = false;
    return () => {
      if (released || generation !== this.generation) return;
      released = true;
      this.pauses -= 1;
      if (this.pauses === 0 && this.latest !== null) this.applied.set(this.latest);
    };
  }

  /** A press has begun: the banner that says the list started fresh goes. */
  pressStarted(): void {
    this.fresh.set(false);
  }

  /** An address led nowhere: banner 3 shows until it is closed or the reader leaves home. */
  notAvailable(): void {
    this.missing.set(true);
  }

  closeBanner(): void {
    this.missing.set(false);
  }

  private readonly visibilityChanged = (): void => {
    if (!this.hidden()) void this.refresh();
  };

  private hidden(): boolean {
    return this.document.visibilityState === 'hidden';
  }

  private async read(): Promise<void> {
    const generation = this.generation;
    const answered = await this.session.readStatus();
    if (generation !== this.generation || !this.running || !this.session.signedIn()) return;
    if (answered) this.accept();
    else this.fail();
  }

  private accept(): void {
    const status = this.session.status();
    if (status === null) return;
    const resetNumber = status.data?.resetNumber;
    if (typeof resetNumber === 'number' && this.session.noteResetNumber(resetNumber)) this.fresh.set(true);
    this.failures.set(0);
    this.latest = status.stateVersion;
    if (this.pauses === 0 || this.phaseState() !== 'ready') this.applied.set(this.latest);
    this.phaseState.set('ready');
    for (const resolve of this.waiters.splice(0)) resolve();
  }

  private fail(): void {
    this.failures.update((count) => count + 1);
    if (this.phaseState() !== 'ready') this.phaseState.set('failed');
  }
}
