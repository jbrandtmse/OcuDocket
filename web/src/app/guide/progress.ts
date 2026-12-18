import { GuideLine, GuideRecord, StripStep, partOf } from './steps';

/** The done steps, by step id, each with its record. */
export type GuideDone = Readonly<Record<string, GuideRecord>>;

const names = (step: StripStep): readonly string[] => (typeof step.event === 'string' ? [step.event] : step.event);

/**
 * The done steps after an event. Every present step, in step-number order, that is not done and whose `event` names the event is
 * marked done with the record; the first record a step gets is kept. A Part 1 step completes only while every present lower Part 1
 * step is done, the ones this event has just completed included, so one event can complete steps 1 and 2 together. Part 2 steps
 * complete in any order. The same object comes back when nothing changed.
 */
export function applyEvent(steps: readonly StripStep[], done: GuideDone, event: string, record: GuideRecord): GuideDone {
  const next: Record<string, GuideRecord> = { ...done };
  let changed = false;
  for (const step of steps) {
    if (Object.hasOwn(next, step.id) || !names(step).includes(event)) continue;
    if (partOf(step.number) === 1 && steps.some((lower) => lower.number < step.number && partOf(lower.number) === 1 && !Object.hasOwn(next, lower.id))) continue;
    next[step.id] = record;
    changed = true;
  }
  return changed ? next : done;
}

/** Whether the step is done. */
const isDone = (done: GuideDone, step: StripStep): boolean => Object.hasOwn(done, step.id);

/**
 * The waiting steps: the ones whose live hook says they wait, and, because Part 1 runs in order, every Part 1 step that is not done
 * and stands after the first Part 1 step that is not done and waits. With nothing open, Part 1 waits as a whole and the current step
 * is the first Part 2 step that is not done; when the waiting step can go on, Part 1 goes on from the step it had reached.
 */
export function waitingSteps(steps: readonly StripStep[], done: GuideDone, waiting: ReadonlySet<string>): ReadonlySet<string> {
  const held = new Set(waiting);
  let partOneWaits = false;
  for (const step of steps) {
    if (partOf(step.number) !== 1 || Object.hasOwn(done, step.id)) continue;
    if (partOneWaits) held.add(step.id);
    else if (waiting.has(step.id)) partOneWaits = true;
  }
  return held;
}

/** The current step: the first present step by number that is neither done nor waiting; null when there is none. */
export function currentStep(steps: readonly StripStep[], done: GuideDone, waiting: ReadonlySet<string>): StripStep | null {
  return steps.find((step) => !isDone(done, step) && !waiting.has(step.id)) ?? null;
}

/** The first waiting step that stands before the current one, or the first waiting step when there is no current one. */
export function waitingBefore(steps: readonly StripStep[], done: GuideDone, waiting: ReadonlySet<string>): StripStep | null {
  const current = currentStep(steps, done, waiting);
  return steps.find((step) => !isDone(done, step) && waiting.has(step.id) && (current === null || step.number < current.number)) ?? null;
}

/** The guide is finished when at least one step is present and every present step is done or waiting. */
export function isFinished(steps: readonly StripStep[], done: GuideDone, waiting: ReadonlySet<string>): boolean {
  return steps.length > 0 && steps.every((step) => isDone(done, step) || waiting.has(step.id));
}

/**
 * The finish lines of the done steps, by step number, each from the step's own `finish` with its record and the status's reset
 * number now; "No decision was open to try on this visit. You checked the four tasks." when there are none. A `finish` that throws
 * gives no line.
 */
export function finishLines(steps: readonly StripStep[], done: GuideDone, resetNumber: number | null): GuideLine[] {
  const lines: GuideLine[] = [];
  for (const step of steps) {
    const record = done[step.id];
    if (record === undefined || typeof step.finish !== 'function') continue;
    try {
      lines.push(...step.finish(record, { resetNumber }));
    } catch {
      // A guide file that cannot word its step leaves the step out of the finish.
    }
  }
  return lines.length > 0 ? lines : [{ key: 'guide.finish.part-two' }];
}

/**
 * The task-checks line: "{total} seen" when every record of a done task step says nothing was compared, else "{n} of {total} match
 * the README", where n counts the records that compared and matched, and, when some records compared and have no data, ", and
 * {none} have no data" with their count. `total` is the number of present task steps. A record with no detail counts as no match.
 * Null when no present step declares a task.
 */
export function checksLine(steps: readonly StripStep[], done: GuideDone): GuideLine | null {
  const tasks = steps.filter((step) => typeof step.task === 'number');
  if (tasks.length === 0) return null;
  const records = tasks.flatMap((step) => (isDone(done, step) ? [done[step.id]] : []));
  const total = tasks.length;
  if (records.length > 0 && records.every((record) => record.detail?.['compared'] === false)) return { key: 'guide.finish.other-data', params: { total } };
  const n = records.filter((record) => record.detail?.['compared'] === true && record.detail['matches'] === true).length;
  const none = records.filter((record) => record.detail?.['noData'] === true).length;
  if (none > 0) return { key: 'guide.finish.checks-no-data', params: { n, total, none } };
  return { key: 'guide.finish.checks', params: { n, total } };
}
