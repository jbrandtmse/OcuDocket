import { InjectionToken, Injector, Signal, computed, effect, inject, linkedSignal, untracked } from '@angular/core';

import type { DecisionList, Strip } from '../../generated/api';
import { DecisionListAnswer } from '../decisions/decision-list-answer';
import { Frame } from '../shell/frame';
import { NEXT_STEP_UID } from '../shell/next-step';
import { Session } from '../shell/session';
import { StripAnswer } from '../strip/strip-answer';
import { Guide } from './guide-state';
import { NamedItem, namedItem, nothingOpenLine } from './part1-order';
import type { GuideDetail, GuideLine } from './steps';

/** The first and the last Part 1 step that the "Next step" marker is shown for. */
const MARKED_FROM = 1;
const MARKED_TO = 3;

/** The answers a pick is made from: the status's features and the two loads' latest answers. */
interface AnswersNow {
  readonly features: readonly string[];
  readonly list: DecisionList | undefined;
  readonly strip: Strip | undefined;
}

/** What the pick reads: the answers once every load that is present is ready (else null), and the status's reset number now. */
interface PickSource {
  readonly answers: AnswersNow | null;
  readonly resetNumber: number | null;
}

/** A pick, with the reset number that stood when it was made. */
interface Pick {
  readonly item: NamedItem | null | undefined;
  readonly resetNumber: number | null;
}

/**
 * The root's one pick, so that every Part 1 file reads the same item. `undefined` until a pick has been made. A new pick is made only
 * when every load whose feature is present is ready, so that an answer still loading, a failed one, or one that has left the screen
 * (the view is not open) keeps the last pick. The one exception is a fresh list: when the status's reset number has moved since that
 * pick and no new pick is ready, the kept pick, an item or "nothing open", is dropped to `undefined`, so that Part 1 goes on at its
 * step with the file's own line (at step 1 it names stop buying, which is open on every fresh list) until the answers come.
 */
const PICK = new InjectionToken<Signal<NamedItem | null | undefined>>('PART_ONE_PICK', {
  providedIn: 'root',
  factory: () => {
    const frame = inject(Frame);
    const lists = inject(DecisionListAnswer);
    const strips = inject(StripAnswer);
    const session = inject(Session);
    const source = computed<PickSource>(() => {
      const resetNumber = session.status()?.data?.resetNumber ?? null;
      const features = frame.features();
      const decisions = features.includes('decisions') ? lists.current() : undefined;
      const strip = features.includes('strip') ? strips.current() : undefined;
      const present = [...(features.includes('decisions') ? [decisions] : []), ...(features.includes('strip') ? [strip] : [])];
      if (present.length === 0 || !present.every((load) => load !== undefined && load.state() === 'ready')) return { answers: null, resetNumber };
      return { answers: { features, list: decisions?.value(), strip: strip?.value() }, resetNumber };
    });
    const pick = linkedSignal<PickSource, Pick>({
      source,
      computation: (now, previous) => {
        if (now.answers !== null) return { item: namedItem(now.answers.list, now.answers.strip, now.answers.features), resetNumber: now.resetNumber };
        const last = previous?.value;
        if (last === undefined) return { item: undefined, resetNumber: now.resetNumber };
        const moved = typeof last.resetNumber === 'number' && typeof now.resetNumber === 'number' && last.resetNumber !== now.resetNumber;
        return moved ? { item: undefined, resetNumber: now.resetNumber } : last;
      },
    });
    const same = (a: NamedItem | null | undefined, b: NamedItem | null | undefined): boolean =>
      a === b || (!!a && !!b && a.uid === b.uid && a.title === b.title && a.job === b.job && a.first === b.first);
    return computed(() => pick().item, { equal: same });
  },
});

/**
 * The item Part 1 names now, from the answers the screen already holds: the decision list's and the strip's shared loads, and the
 * status's features. `undefined` until a pick has been made, `null` when no item of the order is open. Call it in an injection
 * context. It reads only root signals, starts no load and calls no API.
 */
export function namedItemNow(): Signal<NamedItem | null | undefined> {
  return inject(PICK);
}

/**
 * The "Next" line for nothing open: the demo's, the local install's or that of an install with no saved copy, while the pick is `null`; null while an item is open and
 * while no answer has been seen yet. Call it in an injection context.
 */
export function nothingOpenNow(): Signal<GuideLine | null> {
  const named = namedItemNow();
  const frame = inject(Frame);
  return computed(() => (named() === null ? nothingOpenLine(frame.demo(), frame.savedCopy()) : null));
}

/**
 * The detail that the done step `stepId` recorded, or null while it is not done. The guide is read lazily, when the signal is first
 * read, because a live hook runs while the guide is being made. Call it in an injection context.
 */
export function recordOf(stepId: string): Signal<GuideDetail | null> {
  const injector = inject(Injector);
  return computed(() => {
    try {
      return injector.get(Guide).done()[stepId]?.detail ?? null;
    } catch {
      return null;
    }
  });
}

/**
 * Writes the root marker: the named item's uid while the guide's current step is 1, 2 or 3, else null. It writes untracked, so only
 * the named item and the current step move it. Call it in an injection context.
 */
export function markNamedItem(named: Signal<NamedItem | null | undefined>): void {
  const injector = inject(Injector);
  const marker = inject(NEXT_STEP_UID);
  const currentNumber = (): number | undefined => {
    try {
      return injector.get(Guide).current()?.number;
    } catch {
      return undefined;
    }
  };
  effect(() => {
    const uid = named()?.uid ?? null;
    const number = currentNumber();
    const shown = uid !== null && number !== undefined && number >= MARKED_FROM && number <= MARKED_TO ? uid : null;
    untracked(() => marker.set(shown));
  });
}
