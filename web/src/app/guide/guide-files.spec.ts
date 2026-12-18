import { describe, expect, it } from 'vitest';

import { guideSteps } from '../../generated/areas';
import { StringKey } from '../../generated/strings';
import { AreaGuideStep, AreaInfo, guideOf } from '../shell/area';
import { GuideField, guideStepFault, malformedGuideSteps, stripSteps } from './steps';

// The guide-file check: every guide file the area folders supply is a well formed step, or this fails and names the folder and the
// field. It runs under `npm test` (the generators, then the component tests), the command CI's static job runs. At run time such a
// step is still absent from the strip, the four ways, the header switch and the finish (guide.spec.ts); this check is what fails
// the tests so the file is fixed before it ships.

const LABEL: StringKey = 'shell.failure.try-again';

/** A well formed guide step of the folder `folder`; the extra fields win, and a field set to undefined is absent. */
function step(folder: string, extra: Record<string, unknown> = {}): AreaGuideStep {
  const made: Record<string, unknown> = { id: `${folder}-step`, feature: 'zz', folder, number: 5, label: LABEL, next: LABEL, event: 'zz-done', ...extra };
  for (const key of Object.keys(made)) if (made[key] === undefined) delete made[key];
  return made as AreaGuideStep;
}

describe('the guide files of the area folders', () => {
  it('are all well formed steps', () => {
    const lines = malformedGuideSteps(guideSteps);
    expect(lines, lines.join('\n')).toEqual([]);
  });
});

describe('guideStepFault', () => {
  it('gives null for a well formed step, whatever optional fields it has', () => {
    expect(guideStepFault(step('a'))).toBeNull();
    expect(guideStepFault(step('a', { event: ['x', 'y'], opens: '/zz/x', task: 1, live: () => null, finish: () => [] }))).toBeNull();
    expect(guideStepFault(step('a', { number: 1 }))).toBeNull();
    expect(guideStepFault(step('a', { number: 8 }))).toBeNull();
  });

  it('keeps a step with a task and no opens well formed: it is a strip step, not a way', () => {
    expect(guideStepFault(step('a', { task: 2 }))).toBeNull();
  });

  const rows: readonly [string, Record<string, unknown>, GuideField][] = [
    ['no id', { id: undefined }, 'id'],
    ['an empty id', { id: '' }, 'id'],
    ['a number id', { id: 3 }, 'id'],
    ['number 0', { number: 0 }, 'number'],
    ['number 9', { number: 9 }, 'number'],
    ['number 5.5', { number: 5.5 }, 'number'],
    ['a text number', { number: '5' }, 'number'],
    ['no number', { number: undefined }, 'number'],
    ['no label', { label: undefined }, 'label'],
    ['a label that is not a key', { label: 'no.such.key' }, 'label'],
    ['no next', { next: undefined }, 'next'],
    ['a next that is not a key', { next: 'no.such.key' }, 'next'],
    ['no event', { event: undefined }, 'event'],
    ['an empty event', { event: '' }, 'event'],
    ['an empty list of events', { event: [] }, 'event'],
    ['a list with an empty event', { event: [''] }, 'event'],
    ['a number event', { event: 7 }, 'event'],
    ['an empty opens', { opens: '' }, 'opens'],
    ['a number opens', { opens: 4 }, 'opens'],
  ];

  it.each(rows)('names the field for %s', (_name, extra, field) => {
    expect(guideStepFault(step('a', extra))).toBe(field);
  });

  it('names the first failing field, in the order id, number, label, next, event, opens', () => {
    const all = { id: '', number: 0, label: 'x', next: 'x', event: '', opens: '' };
    const order: GuideField[] = ['id', 'number', 'label', 'next', 'event', 'opens'];
    for (const [at, field] of order.entries()) {
      const later = Object.fromEntries(order.slice(at).map((name) => [name, all[name]]));
      expect(guideStepFault(step('a', later))).toBe(field);
    }
  });

  it('does not check the task, the event names or whether ids or numbers repeat', () => {
    expect(guideStepFault(step('a', { task: 99, opens: '/zz/x', event: 'any-name-at-all' }))).toBeNull();
    const twins = [step('a-area', { id: 'same-id' }), step('b-area', { id: 'same-id' })];
    expect(malformedGuideSteps(twins)).toEqual([]);
    expect(stripSteps(twins, ['zz'])).toHaveLength(2);
  });
});

describe('malformedGuideSteps', () => {
  it('gives nothing for no steps and for well formed steps', () => {
    expect(malformedGuideSteps([])).toEqual([]);
    expect(malformedGuideSteps([step('a'), step('b')])).toEqual([]);
  });

  it('names only the malformed file of two, by its folder and field', () => {
    expect(malformedGuideSteps([step('a-area'), step('b-area', { event: undefined })])).toEqual(['web/src/app/b-area/guide.ts: event']);
  });

  it('gives one line for each malformed step, ordered by folder, whatever the order given', () => {
    const given = [step('c-area', { opens: '' }), step('a-area', { next: undefined }), step('b-area'), step('d-area', { label: 'x' })];
    expect(malformedGuideSteps(given)).toEqual(['web/src/app/a-area/guide.ts: next', 'web/src/app/c-area/guide.ts: opens', 'web/src/app/d-area/guide.ts: label']);
  });
});

describe('guideOf', () => {
  const info = { feature: 'zz-feature' } as AreaInfo;

  it('carries the area folder and feature on the step, so the check can name the folder (QA)', () => {
    const made = guideOf('b-area', info, { id: 'x', number: 5 });
    expect(made).toMatchObject({ id: 'x', number: 5, feature: 'zz-feature', folder: 'b-area' });
  });

  it('gives the folder of the file that is malformed, not the folder of another file (QA)', () => {
    const good = guideOf('a-area', info, { id: 'a', number: 5, label: LABEL, next: LABEL, event: 'zz-done' });
    const bad = guideOf('b-area', info, { id: 'b', number: 5, label: LABEL, next: LABEL });
    expect(malformedGuideSteps([good, bad])).toEqual(['web/src/app/b-area/guide.ts: event']);
  });
});
