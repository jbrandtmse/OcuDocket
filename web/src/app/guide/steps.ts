import { InjectionToken, Signal } from '@angular/core';

import { guideSteps } from '../../generated/areas';
import { StringKey, strings } from '../../generated/strings';
import { AreaGuideStep, GuideStep } from '../shell/area';

/** The numbers of the steps: 1 to 4 are Part 1 (try a decision), 5 to 8 are Part 2 (check the four tasks). */
export const FIRST_STEP = 1;
export const LAST_PART_ONE_STEP = 4;
export const LAST_STEP = 8;

/** The values a step's record can hold, as the guide keeps them for the session: a flat record of text, numbers and flags. */
export type GuideDetail = Readonly<Record<string, string | number | boolean | null>>;

/** What the guide keeps of a done step: the detail its event carried, and the status's reset number at that moment. */
export interface GuideRecord {
  readonly detail: GuideDetail | null;
  readonly resetNumber: number | null;
}

/** One sentence of the guide: a catalog key with its parameters. `startsFresh` adds the online demo's field after the line. */
export interface GuideLine {
  readonly key: StringKey;
  readonly params?: Readonly<Record<string, string | number>>;
  readonly startsFresh?: boolean;
}

/** What a live hook says about its step now: a "Next" line that replaces the file's, or that the step has nothing to open yet. */
export interface GuideLive {
  readonly next?: GuideLine;
  readonly waiting?: GuideLine;
}

/**
 * The shape of a guide file's step (an area's guide.ts exports one). `number` is the step's place in the route and `label` its name
 * in the catalogs. `next` is the "Next" line while the step is current, and `event` the name or names of the events that complete
 * it; the event of a step that declares a `task` carries `checkSummary(check)` as its detail, so that the finish can count the task.
 * `opens` is the router path of the view the step leads to; a step without it has no link and no "Open it". `task` is the task, 1 to
 * 4, that the step belongs to: a well formed step with a `task` and an `opens` is one of the four ways into the tasks. `live` is
 * called once when the guide starts, in its injection context, and gives the signal of what the step says now. `finish` gives the
 * sentences the finish shows for the step once it is done.
 */
export interface GuideFile extends GuideStep {
  readonly number: number;
  readonly label: StringKey;
  readonly next: StringKey;
  readonly event: string | readonly string[];
  readonly opens?: string;
  readonly task?: number;
  readonly live?: () => Signal<GuideLive | null>;
  readonly finish?: (record: GuideRecord, now: { readonly resetNumber: number | null }) => readonly GuideLine[];
}

/** A way: a step of the strip that declares a task and a view to open. */
export type TaskStep = StripStep & { readonly opens: string; readonly task: number };

/** A well formed step of the strip. */
export type StripStep = AreaGuideStep & GuideFile;

/** The guide steps the guide and the four ways read. Tests provide their own list. */
export const GUIDE_STEPS = new InjectionToken<readonly AreaGuideStep[]>('GUIDE_STEPS', { factory: () => guideSteps });

const isKey = (value: unknown): value is StringKey => typeof value === 'string' && Object.hasOwn(strings, value);

const isEvent = (value: unknown): boolean =>
  typeof value === 'string' ? value !== '' : Array.isArray(value) && value.length > 0 && value.every((name) => typeof name === 'string' && name !== '');

/** The fields a step is checked on, in the order the check looks at them. */
export type GuideField = 'id' | 'number' | 'label' | 'next' | 'event' | 'opens';

/**
 * The first field that makes a step not well formed, or null when it is well formed: `id` a non-empty string; `number` an integer
 * from 1 to 8; `label` and `next` keys of the strings; `event` a non-empty string or a non-empty list of non-empty strings; `opens`
 * absent or a non-empty string. This is the one rule: the strip, the four ways, the header switch and the finish use the steps it
 * passes, and the guide-file check that `npm test` runs names the steps it fails.
 */
export function guideStepFault(step: GuideStep): GuideField | null {
  if (typeof step.id !== 'string' || step.id === '') return 'id';
  const number = step['number'];
  if (typeof number !== 'number' || !Number.isInteger(number) || number < FIRST_STEP || number > LAST_STEP) return 'number';
  if (!isKey(step['label'])) return 'label';
  if (!isKey(step['next'])) return 'next';
  if (!isEvent(step['event'])) return 'event';
  const opens = step['opens'];
  if (opens !== undefined && (typeof opens !== 'string' || opens === '')) return 'opens';
  return null;
}

const isStripStep = (step: AreaGuideStep): step is StripStep => guideStepFault(step) === null;

/** One line for each step that is not well formed, `web/src/app/<folder>/guide.ts: <field>`, by folder name. */
export function malformedGuideSteps(steps: readonly AreaGuideStep[]): string[] {
  return steps
    .map((step) => ({ folder: step.folder, field: guideStepFault(step) }))
    .filter((found): found is { folder: string; field: GuideField } => found.field !== null)
    .sort((a, b) => (a.folder < b.folder ? -1 : a.folder > b.folder ? 1 : 0))
    .map((found) => `web/src/app/${found.folder}/guide.ts: ${found.field}`);
}

/** The ways: the steps of the strip that declare a task and a view to open, in the strip's order. */
export function taskSteps(steps: readonly AreaGuideStep[], features: readonly string[]): TaskStep[] {
  return stripSteps(steps, features).filter((step): step is TaskStep => typeof step['task'] === 'number' && typeof step.opens === 'string');
}

/** The well formed steps whose area's feature the status lists, by step number, then by id. */
export function stripSteps(steps: readonly AreaGuideStep[], features: readonly string[]): StripStep[] {
  return steps
    .filter((step): step is StripStep => isStripStep(step) && features.includes(step.feature))
    .sort((a, b) => a.number - b.number || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
}

/** The part a step number belongs to: 1 for steps 1 to 4, else 2. */
export function partOf(number: number): 1 | 2 {
  return number <= LAST_PART_ONE_STEP ? 1 : 2;
}
