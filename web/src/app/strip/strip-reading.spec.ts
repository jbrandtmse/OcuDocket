import { ApplicationRef } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { describe, expect, it } from 'vitest';

import { Humidity, Job, Reading } from '../../generated/api';
import { homeSlots } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { HOME_SLOT_ORDER } from '../shell/area';
import { formatInstant } from '../shell/clock-time';
import { HomeComponent } from '../shell/home.component';
import { NEXT_STEP_UID } from '../shell/next-step';
import { area } from './area';
import { JobRowComponent } from './job-row.component';
import { TodoStripComponent } from './todo-strip.component';
import { JOB, LIST, Served, all, confirmOf, deferred, jobRow, linkOf, one, rowByTitle, served, settle, stripWith, strips, stubs, tones, useStripHooks, words } from './strip.spec-setup';

// Tier 1 of the "To do and watch" strip as read: the slot through the real home view, a fresh strip, the live warning, the soft goods
// block, the failure notices, the Next step marker, Confirm's seam and the load. The shared stubs and helpers are in
// strip.spec-setup.ts. Under jsdom, which applies no component stylesheet; how it looks is the gallery's check in Chromium
// (web/components/strip.spec.ts).

const RELATIVE = /\b(today|tomorrow|now)\b/i;
const SAMPLE = 'This warning comes from a recorded sample and shows how a storm warning reads, not a storm ahead.';
const LIVE: Reading = { humidity: { text: '81%', value: '81' }, at: '2026-12-11T04:30:00Z', dataTime: '2026-12-11T04:30:00Z', source: 'weather-source' };
const humidity = (overrides: Partial<Humidity> = {}): { data: Humidity } => ({ data: { live: null, peak: null, recorded: null, stale: false, warnings: [], ...overrides } });
const DATE_TIME = /^[A-Z][a-z]+day, [A-Z][a-z]+ \d{1,2}, \d{4}, \d{1,2}:\d{2} [AP]M \S+$/;

useStripHooks();

describe('the strip area', () => {
  it('is the strip feature in the todo slot, between the decision list and the KPIs', () => {
    expect(area.feature).toBe('strip');
    expect(area.slot?.order).toBe(HOME_SLOT_ORDER.todo);
    expect(HOME_SLOT_ORDER.decisionList).toBeLessThan(HOME_SLOT_ORDER.todo);
    expect(HOME_SLOT_ORDER.todo).toBeLessThan(HOME_SLOT_ORDER.kpis);
  });

  it('is in the generated home slots, which the real home view reads', () => {
    expect(homeSlots.filter((slot) => slot.feature === 'strip').map((slot) => [slot.folder, slot.order])).toEqual([['strip', HOME_SLOT_ORDER.todo]]);
  });

  it('says its fixed words with the catalog', () => {
    expect(strings['strip.todo.title']).toBe('To do and watch');
    expect([strings['strip.pill.job'], strings['strip.pill.list'], strings['strip.pill.warning'], strings['strip.pill.recorded']]).toEqual(['Job', 'List', 'Warning', 'recorded']);
    expect([strings['strip.warning.starts'], strings['strip.warning.recorded'], strings['strip.warning.recorded-sample'], strings['strip.warning.weather-source']]).toEqual(['Starts', 'Recorded', 'Recorded sample', 'Weather source']);
    expect(strings['strip.warning.failed']).toBe('This warning could not be made ready.');
    expect(strings['strip.job.confirm']).toBe('Confirm');
    expect(strings['strip.pill.confirmed']).toBe('confirmed');
  });
});

describe('the home view with the strip slot', () => {
  it('stands after the decision list while the status lists strip, with one call of getStrip', async () => {
    const fixture = TestBed.createComponent(HomeComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(all(host, 'ocu-decision-count, ocu-decision-list, ocu-todo-strip').map((element) => element.tagName.toLowerCase())).toEqual(['ocu-decision-count', 'ocu-decision-list', 'ocu-todo-strip']);
    expect(stubs.getStrip).toHaveBeenCalledTimes(1);
    expect(words(one(host, 'ocu-todo-strip h2'))).toBe('To do and watch');
  });

  it('leaves no element and makes no call while the status does not list strip, and takes its place once it does', async () => {
    stubs.frame.features.set(['decisions']);
    const fixture = TestBed.createComponent(HomeComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(host.querySelector('ocu-todo-strip')).toBeNull();
    expect(stubs.getStrip).not.toHaveBeenCalled();
    stubs.frame.features.set(['decisions', 'strip']);
    await settle(fixture);
    expect(all(host, 'ocu-todo-strip')).toHaveLength(1);
    expect(stubs.getStrip).toHaveBeenCalledTimes(1);
  });
});

describe('a fresh strip', () => {
  it('holds the title and one container with the job, the list and the warning in the served order', async () => {
    const { host } = await stripWith();
    expect(all(host, 'h2')).toHaveLength(1);
    expect(one(host, 'h2').classList.contains('type-display')).toBe(true);
    const container = one(host, '.rows');
    expect(Array.from(container.children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-status', 'ocu-job-row', 'ocu-job-row', 'ocu-warning-row']);
    expect(all(host, 'ocu-job-row .title').map(words)).toEqual(['Remove expired stock', 'Pack these lots first this week']);
    expect(words(one(host, 'ocu-warning-row .title'))).toBe('Storm warning: high humidity for 14 hours, up to 93%.');
  });

  it('draws the job row as served: the neutral Job pill, the figures, the muted sentence, the closed link and Confirm', async () => {
    const { host } = await stripWith();
    const row = jobRow(host, JOB);
    expect(tones(row)).toEqual([['Job', 'neutral']]);
    expect(words(one(row, '.figures'))).toBe('7 lots \u00b7 3,325 units \u00b7 $19,302.50');
    expect(words(one(row, '.sentence'))).toBe('1 packaging lot is left out.');
    expect(words(linkOf(row))).toBe('See the lots');
    expect(linkOf(row).getAttribute('aria-expanded')).toBe('false');
    expect(words(confirmOf(row)!)).toBe('Confirm');
    expect(one(row, 'ocu-button-secondary button').classList.contains('action')).toBe(true);
    expect(row.querySelector('ocu-icon[name="chevron-right"]')).toBeNull();
    expect(stubs.getJobRows).not.toHaveBeenCalled();
  });

  it('draws the pack-first list with the neutral List pill, its sentence and link, and no Confirm and nothing in its place', async () => {
    const { host } = await stripWith();
    const row = jobRow(host, LIST);
    expect(tones(row)).toEqual([['List', 'neutral']]);
    expect(words(one(row, '.title'))).toBe('Pack these lots first this week');
    expect(words(one(row, '.figures'))).toBe('5 lots \u00b7 4,457 units \u00b7 $28,178.00');
    expect(words(one(row, '.sentence'))).toBe("This week's need is expected to use 308 of these units.");
    expect(words(linkOf(row))).toBe('See the lots');
    expect(confirmOf(row)).toBeNull();
    expect(row.querySelector('.side')).toBeNull();
  });

  it('keeps the row of an empty list, with its served figures, no sentence element and the link', async () => {
    const { host } = await stripWith(served('emptyList'));
    const row = jobRow(host, LIST);
    expect(words(one(row, '.figures'))).toBe('0 lots \u00b7 0 units \u00b7 $0.00');
    expect(row.querySelector('.sentence')).toBeNull();
    expect(words(linkOf(row))).toBe('See the lots');
  });

  it('draws the recorded warning with its two pills, its start, its source and its assumption, and no control', async () => {
    const { host } = await stripWith();
    const row = one(host, 'ocu-warning-row');
    expect(tones(one(row, '.kind'))).toEqual([
      ['Warning', 'warning'],
      ['recorded', 'neutral'],
    ]);
    expect(one(row, '.kind ocu-status-pill[data-tone="warning"] ocu-icon')).toBeTruthy();
    const fields = all(row, 'ocu-clock-time').map((field) => [words(one(field, '.label')), words(one(field, '.value'))]);
    expect(fields.map(([label]) => label)).toEqual(['Starts', 'Recorded']);
    expect(fields[0][1]).toBe(formatInstant('2025-12-08T06:00:00Z', 'date-time'));
    expect(fields[1][1]).toBe(formatInstant('2025-12-07T18:00:00Z', 'date-time'));
    for (const [, value] of fields) expect(value).toMatch(DATE_TIME);
    expect(words(one(row, '.source'))).toBe('Recorded sample');
    expect(words(one(row, 'ocu-assumption-note'))).toContain('The forecast is for outdoor air. The data has no reading from inside the warehouse.');
    expect(row.querySelector('button, a, ocu-icon[name="chevron-right"]')).toBeNull();
  });

  it('takes Starts from the fact that carries a time, wherever it stands and whatever its name', async () => {
    const answer = served('mustShip');
    const facts = answer.data.warnings[0].facts;
    const timed = facts.findIndex((fact) => fact.at !== undefined);
    const [moved] = facts.splice(timed, 1);
    facts.push({ ...moved, name: 'A later name' });
    const { host } = await stripWith(answer);
    const starts = all(one(host, 'ocu-warning-row'), 'ocu-clock-time').find((field) => words(one(field, '.label')) === 'Starts');
    expect(starts).toBeDefined();
    expect(words(one(starts!, '.value'))).toBe(formatInstant(moved.at!, 'date-time'));
  });

  it('orders the body of the recorded warning: Starts, then the muted source line, then Recorded', async () => {
    const { host } = await stripWith();
    const parts = Array.from(one(host, 'ocu-warning-row .body').children).map((child) => (child.tagName === 'OCU-CLOCK-TIME' ? words(one(child as HTMLElement, '.label')) : words(child)));
    expect(parts).toEqual(['Starts', 'Recorded sample', 'Recorded', SAMPLE]);
  });

  it('says no relative word anywhere in the strip, for every warning fixture', async () => {
    for (const name of ['mustShip', 'withLive', 'withSoftGoods', 'failedWarning'] as const) {
      const { host, fixture } = await stripWith(served(name));
      expect(words(host)).not.toMatch(RELATIVE);
      fixture.destroy();
    }
  });
});

describe('a live warning', () => {
  it('stands first, with no recorded pill and no sample line, and its source field is Weather source over its time', async () => {
    const { host } = await stripWith(served('withLive'));
    const warnings = all(host, 'ocu-warning-row');
    expect(warnings.map((row) => words(one(row, '.title')))).toEqual(['Storm warning: high humidity for 15 hours, up to 95%.', 'Storm warning: high humidity for 14 hours, up to 93%.']);
    const live = warnings[0];
    expect(tones(one(live, '.kind'))).toEqual([['Warning', 'warning']]);
    expect(live.querySelector('.source')).toBeNull();
    const fields = all(live, 'ocu-clock-time').map((field) => [words(one(field, '.label')), words(one(field, '.value'))]);
    expect(fields).toEqual([
      ['Starts', formatInstant('2026-12-12T03:00:00Z', 'date-time')],
      ['Weather source', formatInstant('2026-12-11T12:00:00Z', 'date-time')],
    ]);
  });

  it('draws no live row and no placeholder when the answer has none: the container holds exactly three rows', async () => {
    const { host } = await stripWith();
    expect(one(host, '.rows').querySelectorAll(':scope > :not(ocu-status)')).toHaveLength(3);
    expect(all(host, 'ocu-warning-row')).toHaveLength(1);
  });

  it('appears and leaves on the shell refetch, in place, with an open job row staying open and its rows loading again', async () => {
    const { fixture, host } = await stripWith();
    linkOf(jobRow(host, JOB)).click();
    await settle(fixture);
    expect(stubs.getJobRows).toHaveBeenCalledTimes(1);
    const tableBefore = one(host, 'ocu-job-row table');
    linkOf(jobRow(host, JOB)).focus();
    expect(document.activeElement).toBe(linkOf(jobRow(host, JOB)));
    stubs.getStrip.mockImplementation(() => Promise.resolve(served('withLive')));
    stubs.frame.version.set('2-0');
    await settle(fixture);
    expect(all(host, 'ocu-warning-row')).toHaveLength(2);
    expect(linkOf(jobRow(host, JOB)).getAttribute('aria-expanded')).toBe('true');
    expect(stubs.getJobRows).toHaveBeenCalledTimes(2);
    expect(one(host, 'ocu-job-row table')).toBe(tableBefore);
    expect(document.activeElement).toBe(linkOf(jobRow(host, JOB)));
    stubs.getStrip.mockImplementation(() => Promise.resolve(served('mustShip')));
    stubs.frame.version.set('3-0');
    await settle(fixture);
    expect(all(host, 'ocu-warning-row')).toHaveLength(1);
    expect(linkOf(jobRow(host, JOB)).getAttribute('aria-expanded')).toBe('true');
    expect(stubs.getJobRows).toHaveBeenCalledTimes(3);
    expect(stubs.getStrip).toHaveBeenCalledTimes(3);
  });
});

describe('the soft goods block', () => {
  it('draws its sentence and one joined group line between Starts and the source, as served', async () => {
    const { host } = await stripWith(served('withSoftGoods'));
    const body = one(host, 'ocu-warning-row .body');
    const paragraphs = all(body, 'p').map(words);
    expect(paragraphs).toEqual([
      '16,823 units of Cookies and Candy worth $91,446.00 are exposed.',
      'Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00.',
      'Recorded sample',
      SAMPLE,
    ]);
    const order = Array.from(body.children).map((child) => child.tagName.toLowerCase());
    expect(order).toEqual(['ocu-clock-time', 'p', 'p', 'p', 'ocu-clock-time', 'p']);
  });

  it('puts no element in their place when the answer has no block', async () => {
    const { host } = await stripWith();
    expect(all(one(host, 'ocu-warning-row .body'), 'p').map(words)).toEqual(['Recorded sample', SAMPLE]);
  });
});

describe('a failed job and a failed warning', () => {
  it('shows the job line one as before, its served failure in the link place and the Failed pill in Confirm place, and opens nothing', async () => {
    const { fixture, host } = await stripWith(served('failedJob'));
    const row = jobRow(host, LIST);
    const failed = rowByTitle(host, 'Remove expired stock');
    expect(row).not.toBe(failed);
    expect(tones(failed)).toEqual([
      ['Job', 'neutral'],
      ['Failed', 'warning'],
    ]);
    expect(words(one(failed, '.figures'))).toBe('7 lots \u00b7 3,325 units \u00b7 $19,302.50');
    expect(words(one(failed, '.action-line'))).toBe('This job could not be made ready. It cannot be confirmed before the next reset.Failed');
    expect(failed.querySelector('.sentence, ocu-figure-link, ocu-figure-rows')).toBeNull();
    expect(confirmOf(failed)).toBeNull();
    one(failed, '.title').click();
    one(failed, '.action-line').click();
    await settle(fixture);
    expect(stubs.getJobRows).not.toHaveBeenCalled();
  });

  it('adds the Failed pill and the sentence before Starts to a failed warning, and keeps its start, source and note', async () => {
    const { host } = await stripWith(served('failedWarning'));
    const row = one(host, 'ocu-warning-row');
    expect(tones(one(row, '.kind'))).toEqual([
      ['Warning', 'warning'],
      ['recorded', 'neutral'],
      ['Failed', 'warning'],
    ]);
    const first = one(row, '.body').children[0];
    expect(words(first)).toBe('This warning could not be made ready.');
    expect(all(row, 'ocu-clock-time .label').map(words)).toEqual(['Starts', 'Recorded']);
    expect(row.querySelector('ocu-assumption-note')).not.toBeNull();
  });
});

describe('the Next step marker', () => {
  it('stands after the kind pill and before the title while the guide is on and its uid is the job', async () => {
    const nextStep = TestBed.inject(NEXT_STEP_UID);
    nextStep.set(JOB);
    const { fixture, host } = await stripWith();
    const row = jobRow(host, JOB);
    expect(tones(row)).toEqual([
      ['Job', 'neutral'],
      ['Next step', 'guide'],
    ]);
    expect(words(one(row, '.title'))).toBe('Next stepRemove expired stock');
    expect(all(host, 'ocu-job-row ocu-status-pill[data-tone="guide"]')).toHaveLength(1);
    stubs.frame.guideOn.set(false);
    await settle(fixture);
    expect(host.querySelector('ocu-status-pill[data-tone="guide"]')).toBeNull();
    stubs.frame.guideOn.set(true);
    nextStep.set(LIST);
    await settle(fixture);
    expect(rowByTitle(host, 'Remove expired stock').querySelector('ocu-status-pill[data-tone="guide"]')).toBeNull();
    expect(jobRow(host, LIST).querySelector('ocu-status-pill[data-tone="guide"]')).not.toBeNull();
    expect(one(host, 'ocu-warning-row').querySelector('ocu-status-pill[data-tone="guide"]')).toBeNull();
  });

  it('never marks a warning, even when the marker names its uid', async () => {
    TestBed.inject(NEXT_STEP_UID).set(strips.mustShip.data.warnings[0].uid);
    const { host } = await stripWith();
    expect(host.querySelector('ocu-status-pill[data-tone="guide"]')).toBeNull();
  });
});

describe('Confirm', () => {
  it('emits confirm with the job and the rows\' state once, calls no API and leaves the open state alone', async () => {
    const fixture = TestBed.createComponent(JobRowComponent);
    const job: Job = structuredClone(strips.mustShip.data.jobs[0]);
    fixture.componentRef.setInput('job', job);
    const confirmed: unknown[] = [];
    fixture.componentInstance.confirm.subscribe((value) => confirmed.push(value));
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    confirmOf(host)!.click();
    await settle(fixture);
    expect(confirmed).toEqual([{ job, rowsOpen: false }]);
    expect(stubs.confirmJob).not.toHaveBeenCalled();
    expect(stubs.getJobRows).not.toHaveBeenCalled();
    expect(linkOf(host).getAttribute('aria-expanded')).toBe('false');
  });

  it('shows no Confirm for a job without confirm, and none while changes are stopped, with nothing in its place', async () => {
    stubs.frame.changesStopped.set(true);
    const { fixture, host } = await stripWith();
    expect(host.querySelector('ocu-button-secondary')).toBeNull();
    expect(host.querySelector('.side')).toBeNull();
    linkOf(jobRow(host, JOB)).click();
    await settle(fixture);
    expect(jobRow(host, JOB).querySelector('table')).not.toBeNull();
    stubs.frame.changesStopped.set(false);
    await settle(fixture);
    expect(confirmOf(jobRow(host, JOB))).not.toBeNull();
    expect(confirmOf(jobRow(host, LIST))).toBeNull();
  });
});

describe('the load', () => {
  it('shows the title and the container at once with the progress line inside, and is not stable until the first answer', async () => {
    const pending = deferred<Served>();
    stubs.getStrip.mockReturnValue(pending.promise);
    const fixture = TestBed.createComponent(TodoStripComponent);
    let stable = true;
    TestBed.inject(ApplicationRef).isStable.subscribe((next) => (stable = next));
    await new Promise((done) => setTimeout(done, 0));
    fixture.detectChanges();
    const host = fixture.nativeElement as HTMLElement;
    expect(words(one(host, 'h2'))).toBe('To do and watch');
    expect(all(host, '.rows ocu-progress-line')).toHaveLength(1);
    expect(words(one(host, '.rows'))).toBe(strings['shell.frame.loading']);
    expect(stable).toBe(false);
    pending.resolve(served('mustShip'));
    await settle(fixture);
    expect(stable).toBe(true);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
  });

  it('is stable again when the strip is destroyed while its first load is under way', async () => {
    stubs.getStrip.mockReturnValue(deferred<Served>().promise);
    const fixture = TestBed.createComponent(TodoStripComponent);
    let stable = true;
    TestBed.inject(ApplicationRef).isStable.subscribe((next) => (stable = next));
    await new Promise((done) => setTimeout(done, 0));
    expect(stable).toBe(false);
    fixture.destroy();
    await new Promise((done) => setTimeout(done, 0));
    expect(stable).toBe(true);
  });

  it('keeps the title and the container with the failure notice inside when getStrip fails, and Try again calls getStrip once and nothing else', async () => {
    stubs.getStrip.mockImplementationOnce(() => Promise.reject(new Error('down')));
    const fixture = TestBed.createComponent(TodoStripComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(words(one(host, 'h2'))).toBe('To do and watch');
    expect(all(host, '.rows ocu-failure-notice')).toHaveLength(1);
    expect(stubs.getStrip).toHaveBeenCalledTimes(1);
    one(host, '.rows ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.getStrip).toHaveBeenCalledTimes(2);
    expect(stubs.getJobRows).not.toHaveBeenCalled();
    expect(stubs.confirmJob).not.toHaveBeenCalled();
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(all(host, 'ocu-job-row')).toHaveLength(2);
  });
});

describe('the sentence under the recorded warning', () => {
  const withHumidity = (): void => stubs.frame.features.set(['decisions', 'strip', 'humidity']);
  const sentenceOf = (host: HTMLElement): HTMLElement | null => one(host, 'ocu-warning-row .body').querySelector<HTMLElement>(':scope > p.sample');
  const lastOf = (host: HTMLElement): Element => one(host, 'ocu-warning-row .body').lastElementChild!;

  it('says the one sentence, last in the body, whatever the humidity answer holds, and makes no humidity call', async () => {
    const answers: Record<string, { data: Humidity }> = {
      'a live reading and no live warning': humidity({ live: LIVE, liveWarning: false }),
      'a live reading and no liveWarning field': humidity({ live: LIVE }),
      'a stale live reading': humidity({ live: LIVE, stale: true }),
      'a live warning': humidity({ live: LIVE, liveWarning: true }),
      'no live reading': humidity({ live: null }),
    };
    for (const [name, answer] of Object.entries(answers)) {
      withHumidity();
      stubs.getHumidity.mockImplementation(() => Promise.resolve(answer));
      const { fixture, host } = await stripWith();
      expect(words(sentenceOf(host)!), name).toBe(SAMPLE);
      expect(lastOf(host), name).toBe(sentenceOf(host));
      fixture.destroy();
    }
    expect(stubs.getHumidity).not.toHaveBeenCalled();
  });

  it('says it too while a humidity call would be pending or would fail, with no failure notice in the row, and without the humidity feature', async () => {
    withHumidity();
    stubs.getHumidity.mockImplementation(() => deferred<{ data: Humidity }>().promise);
    const pending = await stripWith();
    expect(words(sentenceOf(pending.host)!)).toBe(SAMPLE);
    pending.fixture.destroy();
    stubs.getHumidity.mockImplementation(() => Promise.reject(new Error('down')));
    const failed = await stripWith();
    expect(words(sentenceOf(failed.host)!)).toBe(SAMPLE);
    expect(one(failed.host, 'ocu-warning-row').querySelector('ocu-failure-notice, [role="alert"]')).toBeNull();
    failed.fixture.destroy();
    stubs.frame.features.set(['decisions', 'strip']);
    const without = await stripWith();
    expect(words(sentenceOf(without.host)!)).toBe(SAMPLE);
    expect(stubs.getHumidity).not.toHaveBeenCalled();
  });

  it('keeps the same sentence after the version moves, and still makes no humidity call', async () => {
    withHumidity();
    stubs.getHumidity.mockImplementation(() => Promise.resolve(humidity({ live: LIVE })));
    const { fixture, host } = await stripWith();
    expect(words(sentenceOf(host)!)).toBe(SAMPLE);
    stubs.frame.version.set('2-0');
    await settle(fixture);
    expect(words(sentenceOf(host)!)).toBe(SAMPLE);
    expect(stubs.getHumidity).not.toHaveBeenCalled();
  });

  it('gives a live warning row no sentence, and the recorded row beside it exactly one', async () => {
    withHumidity();
    const { host } = await stripWith(served('withLive'));
    const rows = all(host, 'ocu-warning-row');
    expect(rows).toHaveLength(2);
    const [live, recorded] = rows;
    expect(live.querySelector('.sample')).toBeNull();
    expect(all(recorded, '.sample').map(words)).toEqual([SAMPLE]);
  });

  it('uses no relative word in the sentence, and the strip holds none with it on screen', async () => {
    expect(strings['strip.warning.sample']).not.toMatch(RELATIVE);
    const { host } = await stripWith();
    expect(words(host)).not.toMatch(RELATIVE);
  });

  it('takes the sentence from the catalog, and the catalog holds no forecast form of it', () => {
    const catalog: Record<string, string | undefined> = strings;
    expect(catalog['strip.warning.sample']).toBe(SAMPLE);
    expect(Object.keys(catalog).filter((key) => key.startsWith('strip.warning.sample'))).toEqual(['strip.warning.sample']);
  });
});
