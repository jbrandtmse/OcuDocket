import { Injectable, Injector, Signal, computed, effect, inject, signal, untracked } from '@angular/core';
import { Router } from '@angular/router';

import { Frame } from '../shell/frame';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { Session } from '../shell/session';
import { GuideDone, applyEvent, checksLine, currentStep, finishLines, isFinished, waitingBefore, waitingSteps } from './progress';
import { GUIDE_STEPS, GuideDetail, GuideLine, GuideLive, GuideRecord, StripStep, stripSteps } from './steps';

/** The reader's choice to hide the guide, in localStorage: "true", or absent while the guide is on. */
export const HIDDEN_KEY = 'ocudocket.guide.hidden';

/** The guide's progress for the session, in sessionStorage: `{ [stepId]: GuideRecord }`. */
export const PROGRESS_KEY = 'ocudocket.guide.progress';

const isObject = (value: unknown): value is Record<string, unknown> => value !== null && typeof value === 'object' && !Array.isArray(value);

function detailOf(value: unknown): GuideRecord['detail'] | undefined {
  if (value === null) return null;
  if (!isObject(value)) return undefined;
  const flat = Object.entries(value).every(([, field]) => field === null || ['string', 'number', 'boolean'].includes(typeof field));
  return flat ? (value as GuideDetail) : undefined;
}

function recordOf(value: unknown): GuideRecord | null {
  if (!isObject(value)) return null;
  const detail = detailOf(value['detail']);
  const resetNumber = value['resetNumber'];
  if (detail === undefined || !(resetNumber === null || (typeof resetNumber === 'number' && Number.isFinite(resetNumber)))) return null;
  return { detail, resetNumber };
}

/** The progress kept for this tab; nothing when it is absent, unreadable, or storage throws. */
function readProgress(): GuideDone {
  try {
    const parsed: unknown = JSON.parse(sessionStorage.getItem(PROGRESS_KEY) ?? 'null');
    if (!isObject(parsed)) return {};
    return Object.fromEntries(Object.entries(parsed).flatMap(([id, value]) => {
      const record = recordOf(value);
      return record === null ? [] : [[id, record] as const];
    }));
  } catch {
    return {};
  }
}

function writeProgress(done: GuideDone | null): void {
  try {
    if (done === null) sessionStorage.removeItem(PROGRESS_KEY);
    else sessionStorage.setItem(PROGRESS_KEY, JSON.stringify(done));
  } catch {
    // The progress stays in memory for this page's life.
  }
}

function readHidden(): boolean {
  try {
    return localStorage.getItem(HIDDEN_KEY) === 'true';
  } catch {
    return false;
  }
}

function writeHidden(hidden: boolean): void {
  try {
    if (hidden) localStorage.setItem(HIDDEN_KEY, 'true');
    else localStorage.removeItem(HIDDEN_KEY);
  } catch {
    // The choice holds for this page's life.
  }
}

/**
 * The guide's route and its state. Its steps are the well formed guide files whose area's feature the status lists. A view reports
 * an event with `report`, only from real API state; every present step that names the event and is not done is then done, Part 1
 * in order and Part 2 in any order, with a record of the detail and the status's reset number kept in sessionStorage. The guide
 * keeps nothing on the server and calls no API. The reader's choice to hide it is the one `Frame.guideOn`, kept in localStorage;
 * hidden or shown, the steps keep tracking. Turning the guide off while a view that exists only for the guide is open (route data
 * `guideOnly`) opens the home view.
 */
@Injectable({ providedIn: 'root' })
export class Guide {
  private readonly frame = inject(Frame);
  private readonly session = inject(Session);
  private readonly router = inject(Router);
  private readonly injector = inject(Injector);
  private readonly files = inject(GUIDE_STEPS);
  private readonly doneState = signal<GuideDone>(readProgress());
  private readonly lives = new Map<string, Signal<GuideLive | null>>();

  /** The present steps by number. */
  readonly steps = computed(() => stripSteps(this.files, this.frame.features()));
  /** True while at least one step is present: the strip and the switch exist only then. */
  readonly present = computed(() => this.steps().length > 0);
  /** The done steps with their records. */
  readonly done = this.doneState.asReadonly();

  /** The steps whose live hook says they wait, with the Part 1 steps held behind the first of them. */
  private readonly waiting = computed<ReadonlySet<string>>(() =>
    waitingSteps(this.steps(), this.doneState(), new Set(this.steps().filter((step) => this.liveOf(step)?.waiting !== undefined).map((step) => step.id))),
  );

  /** The first present step that is neither done nor waiting. */
  readonly current = computed(() => currentStep(this.steps(), this.doneState(), this.waiting()));
  /** At least one step is present and every present step is done or waiting. */
  readonly finished = computed(() => isFinished(this.steps(), this.doneState(), this.waiting()));
  /** The "Next" line: the first waiting step's line when one stands before the current step, else the current step's own. */
  readonly nextLine = computed<GuideLine | null>(() => {
    const waiting = waitingBefore(this.steps(), this.doneState(), this.waiting());
    const standIn = waiting === null ? undefined : this.liveOf(waiting)?.waiting;
    if (standIn !== undefined) return standIn;
    const current = this.current();
    return current === null ? null : (this.liveOf(current)?.next ?? { key: current.next });
  });
  /** The sentences of the finish, in order. */
  readonly finish = computed<GuideLine[]>(() => {
    const steps = this.steps();
    const done = this.doneState();
    const checks = checksLine(steps, done);
    return [...finishLines(steps, done, this.resetNumber()), ...(checks === null ? [] : [checks]), { key: 'guide.finish.rules' }, { key: 'guide.finish.more' }];
  });

  constructor() {
    if (readHidden()) this.frame.guideOn.set(false);
    for (const step of this.files) {
      if (typeof step.id !== 'string' || typeof step['live'] !== 'function') continue;
      try {
        this.lives.set(step.id, (step['live'] as () => Signal<GuideLive | null>)());
      } catch {
        // A live hook that cannot start leaves its step with the file's own line.
      }
    }
    effect(() => this.frame.guidePresent.set(this.present()));
    let wasOn = this.frame.guideOn();
    effect(() => {
      const on = this.frame.guideOn();
      untracked(() => {
        writeHidden(!on);
        if (wasOn && !on && this.guideOnlyOpen()) void this.injector.get(ScrollKeeper).toHome();
        wasOn = on;
      });
    });
  }

  /**
   * A view reports an event from real API state. Every present, not yet done step whose `event` names it is marked done with
   * `{ detail, resetNumber }`; a step that is already done keeps its first record. The guide being hidden changes nothing here.
   */
  report(event: string, detail?: GuideDetail): void {
    const record: GuideRecord = { detail: detail ?? null, resetNumber: this.resetNumber() };
    const next = applyEvent(this.steps(), this.doneState(), event, record);
    if (next === this.doneState()) return;
    this.doneState.set(next);
    writeProgress(next);
  }

  /** Shows or hides the guide for the reader. */
  setOn(on: boolean): void {
    this.frame.guideOn.set(on);
    writeHidden(!on);
  }

  /** Clears the progress, with no call to the API and no change to the data. The hidden flag stays. */
  runAgain(): void {
    this.doneState.set({});
    writeProgress(null);
  }

  private liveOf(step: StripStep): GuideLive | null {
    return this.lives.get(step.id)?.() ?? null;
  }

  private resetNumber(): number | null {
    return this.session.status()?.data?.resetNumber ?? null;
  }

  private guideOnlyOpen(): boolean {
    let route = this.router.routerState.snapshot.root;
    while (route.firstChild) route = route.firstChild;
    return route.data['guideOnly'] === true;
  }
}
