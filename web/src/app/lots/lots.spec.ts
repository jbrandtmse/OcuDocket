import { Component, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { ApiError, type Envelope, type NextExpiringLot, type TaskCheck } from '../../generated/api';
import { nextExpiringExample } from '../../generated/examples';
import { strings } from '../../generated/strings';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { checksLine, finishLines } from '../guide/progress';
import { stripSteps, taskSteps } from '../guide/steps';
import { AreaGuideStep, guideOf } from '../shell/area';
import { Frame } from '../shell/frame';
import { Session } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { fill } from '../shell/text.pipe';
import { area } from './area';
import { OPENS, guide } from './guide';
import { NextExpiringCheckComponent } from './next-expiring-check.component';
import { routes } from './routes';

// Tier 1 of the next-expiring-lot area: the view of task check 2 before a run, its address and copy control, the run (the progress
// line, the API's sentence, the row with its mark, the full response, the report to the guide), a failed call, the online demo's
// variant, and the area's guide file, under jsdom, which applies no component stylesheet; how it looks is the stack's browser check
// (web/browser/next-expiring.spec.ts). The API, the session, the frame and the guide are stubs. The words are read from the
// generated strings and the API's own answer, never pinned word for word (AD-22).

const frame = { demo: signal(false), guideOn: signal(true) };
const api = { getNextExpiringLot: vi.fn(), getNextExpiringTaskCheck: vi.fn() };
const session = { signInFile: vi.fn() };
const guideService = { report: vi.fn() };
const writeText = vi.fn();

@Component({ selector: 'ocu-spec-page', template: '' })
class PageComponent {}

beforeEach(() => {
  frame.demo.set(false);
  frame.guideOn.set(true);
  for (const call of [...Object.values(api), session.signInFile, guideService.report, writeText]) call.mockReset();
  session.signInFile.mockResolvedValue({ demo: false });
  writeText.mockResolvedValue(undefined);
  Object.defineProperty(navigator, 'clipboard', { value: { writeText }, configurable: true });
  TestBed.configureTestingModule({
    providers: [
      provideRouter(
        [
          { path: '', component: PageComponent },
          { path: 'next-expiring-lot', component: PageComponent },
        ],
        withHashLocation(),
      ),
      { provide: Frame, useValue: frame },
      { provide: ShellApi, useValue: api },
      { provide: Session, useValue: session },
      { provide: Guide, useValue: guideService },
    ],
  });
});

afterEach(() => {
  vi.restoreAllMocks();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found;
};

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void; reject: (reason: unknown) => void } {
  let resolve!: (value: T) => void;
  let reject!: (reason: unknown) => void;
  const promise = new Promise<T>((done, fail) => {
    resolve = done;
    reject = fail;
  });
  return { promise, resolve, reject };
}

const UID = 'lot-uid-from-the-api';
const ADDRESS = `${location.origin}${strings['calls.next-expiring.path']}?${strings['calls.next-expiring.part']}=${nextExpiringExample.part}`;

const envelope = <T>(data: T): Envelope & { data: T } => ({ asOf: '2026-12-11', asOfText: 'as-of text', dataset: 'd', stateVersion: '1-0', data });

const lot = (): NextExpiringLot => ({
  asOf: '2026-12-11',
  cutoff: '2027-01-01',
  lot: { uid: UID, units: 10, expiry: '2028-01-14' },
  minimumDays: 21,
  part: nextExpiringExample.part,
  sentence: 'The API\'s own sentence for the call.',
  skipped: { expired: 0, tooSoon: 0, empty: 1 },
  skippedLots: [],
});

const figure = (text: string): { text: string; value: string } => ({ text, value: UID });

const check = (compared = true): TaskCheck =>
  compared
    ? { task: 2, compared: true, rows: [{ checked: strings['lots.task.checked'], expected: figure('The API\'s README text'), now: figure('The API\'s now text'), mark: 'matches' }] }
    : { task: 2, compared: false, notCompared: 'The API says nothing is compared.', rows: [{ checked: strings['lots.task.checked'], now: figure('The API\'s now text') }] };

async function open(): Promise<{ fixture: ComponentFixture<NextExpiringCheckComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(NextExpiringCheckComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

const press = async (fixture: ComponentFixture<unknown>, node: HTMLElement): Promise<void> => {
  node.click();
  await settle(fixture);
};

const run = (host: HTMLElement): HTMLElement => one(host, 'ocu-button-primary button');
const copyButton = (host: HTMLElement): HTMLElement => one(host, 'ocu-copy-box button');

describe('task check 2 before a run', () => {
  it('shows the title, the contest line, the request line, the address, the copy control, the refusal line and the run control, in that order', async () => {
    const { host } = await open();
    const lines = all(host, 'h1, .blocks > p, ocu-copy-box .code-box, ocu-copy-box button, .call .muted, ocu-button-primary button').map(words);
    expect(lines).toEqual([
      strings['lots.task.title'],
      strings['lots.task.contest'],
      strings['lots.task.request'],
      ADDRESS,
      strings['lots.task.copy-address'],
      strings['lots.task.refused'],
      strings['lots.task.run'],
    ]);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(host.querySelector('ocu-task-check-table')).toBeNull();
    expect(api.getNextExpiringLot).not.toHaveBeenCalled();
  });

  it('shows the address as code text that ends with the generated part, and as no link', async () => {
    const { host } = await open();
    const box = one(host, 'ocu-copy-box .code-box');
    expect(words(box)).toBe(ADDRESS);
    expect(words(box).endsWith(`=${nextExpiringExample.part}`)).toBe(true);
    expect(box.classList.contains('type-code')).toBe(true);
    expect(all(host, 'ocu-copy-box a')).toHaveLength(0);
    expect(box.querySelector('a')).toBeNull();
  });

  it('copies the address, after which the label reads "Copied"', async () => {
    const { fixture, host } = await open();
    await press(fixture, copyButton(host));
    expect(writeText).toHaveBeenCalledExactlyOnceWith(ADDRESS);
    expect(words(copyButton(host))).toBe(strings['lots.task.copied']);
  });

  it('keeps the label when the clipboard refuses', async () => {
    writeText.mockRejectedValue(new Error('refused'));
    const { fixture, host } = await open();
    await press(fixture, copyButton(host));
    expect(writeText).toHaveBeenCalledTimes(1);
    expect(words(copyButton(host))).toBe(strings['lots.task.copy-address']);
  });
});

describe('the run', () => {
  it('shows the progress line at once, then the API\'s sentence, the row with its mark and the full response, keeps the button, and reports once', async () => {
    const called = deferred<Envelope & { data: NextExpiringLot }>();
    api.getNextExpiringLot.mockReturnValue(called.promise);
    api.getNextExpiringTaskCheck.mockResolvedValue(envelope(check()));
    const { fixture, host } = await open();

    await press(fixture, run(host));
    expect(api.getNextExpiringLot).toHaveBeenCalledExactlyOnceWith({ part: nextExpiringExample.part });
    expect(words(one(host, 'ocu-progress-line'))).toBe(strings['lots.task.calling']);
    expect(host.querySelector('ocu-button-primary button')).toBeNull();
    expect(guideService.report).not.toHaveBeenCalled();

    called.resolve(envelope(lot()));
    await settle(fixture);
    expect(api.getNextExpiringTaskCheck).toHaveBeenCalledTimes(1);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
    expect(words(run(host))).toBe(strings['lots.task.run']);
    expect(words(one(host, '.api-sentence'))).toBe(lot().sentence);
    const rows = all(host, 'ocu-task-check-table .check');
    expect(rows).toHaveLength(1);
    expect(all(rows[0], '[role="cell"]:not(.mark)').map(words)).toEqual([strings['lots.task.checked'], 'The API\'s README text', 'The API\'s now text']);
    expect(words(one(rows[0], 'ocu-status-pill'))).toBe(strings['checks.mark.matches']);
    expect(words(one(host, 'ocu-task-check-table .head [role="columnheader"]'))).toBe(strings['lots.task.heading']);
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith(GUIDE_EVENT.taskTwoAnswered, { compared: true, matches: true });
  });

  it('shows the full response of the call on "Show the full response", with the lot\'s uid, and hides it again', async () => {
    api.getNextExpiringLot.mockResolvedValue(envelope(lot()));
    api.getNextExpiringTaskCheck.mockResolvedValue(envelope(check()));
    const { fixture, host } = await open();
    await press(fixture, run(host));
    const toggle = one(host, 'ocu-in-place button');
    expect(words(toggle)).toBe(strings['lots.task.show']);
    expect(host.querySelector('ocu-in-place pre')).toBeNull();
    await press(fixture, toggle);
    await settle(fixture);
    expect(words(toggle)).toBe(strings['lots.task.hide']);
    const shown = one(host, 'ocu-in-place pre');
    expect(JSON.parse(shown.textContent ?? '')).toEqual(envelope(lot()));
    expect(words(shown)).toContain(UID);
    expect(shown.classList.contains('type-code')).toBe(true);
    await press(fixture, toggle);
    expect(words(toggle)).toBe(strings['lots.task.show']);
    expect(host.querySelector('ocu-in-place pre')).toBeNull();
    expect(words(run(host))).toBe(strings['lots.task.run']);
  });

  it('runs the example again on a new press and replaces the earlier answer', async () => {
    api.getNextExpiringLot.mockResolvedValueOnce(envelope(lot())).mockResolvedValueOnce(envelope({ ...lot(), sentence: 'The second sentence.' }));
    api.getNextExpiringTaskCheck.mockResolvedValue(envelope(check()));
    const { fixture, host } = await open();
    await press(fixture, run(host));
    await press(fixture, run(host));
    expect(api.getNextExpiringLot).toHaveBeenCalledTimes(2);
    expect(all(host, '.api-sentence').map(words)).toEqual(['The second sentence.']);
    expect(all(host, 'ocu-task-check-table')).toHaveLength(1);
  });

  it('reports compared false when the check compared nothing', async () => {
    api.getNextExpiringLot.mockResolvedValue(envelope(lot()));
    api.getNextExpiringTaskCheck.mockResolvedValue(envelope(check(false)));
    const { fixture, host } = await open();
    await press(fixture, run(host));
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith(GUIDE_EVENT.taskTwoAnswered, { compared: false, matches: false });
  });

  it('shows the check and reports taskTwoAnswered once, with no sentence and no failure notice, when the call answers 404 unknown-part (DW-167)', async () => {
    api.getNextExpiringLot.mockRejectedValue(new ApiError(404, 'unknown-part'));
    api.getNextExpiringTaskCheck.mockResolvedValue(envelope(check()));
    const { fixture, host } = await open();
    await press(fixture, run(host));
    expect(api.getNextExpiringTaskCheck).toHaveBeenCalledTimes(1);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(host.querySelector('.api-sentence')).toBeNull();
    expect(host.querySelector('ocu-in-place')).toBeNull();
    const table = one(host, 'ocu-task-check-table');
    expect(words(table)).toContain(strings['lots.task.checked']);
    expect(words(table)).toContain("The API's now text");
    expect(words(run(host))).toBe(strings['lots.task.run']);
    expect(guideService.report).toHaveBeenCalledExactlyOnceWith(GUIDE_EVENT.taskTwoAnswered, { compared: true, matches: true });
  });

  it('still shows the failure notice when the call answers another error, or 404 with another code or none', async () => {
    for (const error of [new ApiError(500, 'internal'), new ApiError(404, 'not-found'), new ApiError(404, null)]) {
      api.getNextExpiringLot.mockReset();
      api.getNextExpiringTaskCheck.mockReset();
      api.getNextExpiringLot.mockRejectedValue(error);
      api.getNextExpiringTaskCheck.mockResolvedValue(envelope(check()));
      const { fixture, host } = await open();
      await press(fixture, run(host));
      expect(host.querySelector('ocu-failure-notice'), `${error.status} ${error.code}`).not.toBeNull();
      expect(host.querySelector('ocu-task-check-table')).toBeNull();
      fixture.destroy();
    }
    expect(guideService.report).not.toHaveBeenCalled();
  });

  for (const failing of ['the call', 'the check'] as const) {
    it(`shows the failure notice when ${failing} fails, keeps the button, shows no answer and reports nothing, and "Try again" runs the example again`, async () => {
      if (failing === 'the call') api.getNextExpiringLot.mockRejectedValueOnce(new Error('down'));
      else api.getNextExpiringTaskCheck.mockRejectedValueOnce(new Error('down'));
      api.getNextExpiringLot.mockResolvedValue(envelope(lot()));
      api.getNextExpiringTaskCheck.mockResolvedValue(envelope(check()));
      const { fixture, host } = await open();
      await press(fixture, run(host));
      expect(host.querySelector('ocu-failure-notice')).not.toBeNull();
      expect(words(run(host))).toBe(strings['lots.task.run']);
      expect(host.querySelector('.api-sentence')).toBeNull();
      expect(host.querySelector('ocu-task-check-table')).toBeNull();
      expect(guideService.report).not.toHaveBeenCalled();

      await press(fixture, one(host, 'ocu-failure-notice button'));
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(one(host, '.api-sentence'))).toBe(lot().sentence);
      expect(guideService.report).toHaveBeenCalledExactlyOnceWith(GUIDE_EVENT.taskTwoAnswered, { compared: true, matches: true });
    });
  }
});

describe('the online demo', () => {
  const account = { demo: true, name: 'a-name', password: 'a-password' };
  const command = fill(strings['lots.task.command'], { name: account.name, password: account.password, address: ADDRESS });

  it('shows the whole command with the shared account, "Copy the command" and the demo\'s line, and copies the command', async () => {
    frame.demo.set(true);
    session.signInFile.mockResolvedValue(account);
    const { fixture, host } = await open();
    expect(words(one(host, 'ocu-copy-box .code-box'))).toBe(command);
    expect(one(host, 'ocu-copy-box .code-box').classList.contains('tall')).toBe(true);
    expect(words(copyButton(host))).toBe(strings['lots.task.copy-command']);
    expect(words(one(host, '.call .muted'))).toBe(strings['lots.task.command-line']);
    await press(fixture, copyButton(host));
    expect(writeText).toHaveBeenCalledExactlyOnceWith(command);
    expect(words(copyButton(host))).toBe(strings['lots.task.copied']);
  });

  it('shows the local variant when the frame is not the demo, whatever sign-in.json says', async () => {
    session.signInFile.mockResolvedValue(account);
    const { host } = await open();
    expect(words(one(host, 'ocu-copy-box .code-box'))).toBe(ADDRESS);
    expect(one(host, 'ocu-copy-box .code-box').classList.contains('tall')).toBe(false);
    expect(words(copyButton(host))).toBe(strings['lots.task.copy-address']);
  });

  it('shows the local variant when the frame is the demo but sign-in.json does not say so', async () => {
    frame.demo.set(true);
    session.signInFile.mockResolvedValue({ demo: false });
    const { host } = await open();
    expect(words(one(host, 'ocu-copy-box .code-box'))).toBe(ADDRESS);
    expect(one(host, 'ocu-copy-box .code-box').classList.contains('tall')).toBe(false);
    expect(words(copyButton(host))).toBe(strings['lots.task.copy-address']);
    expect(words(one(host, '.call .muted'))).toBe(strings['lots.task.refused']);
  });

  it('reads "Copied" only for the text that was copied: a copy before sign-in.json arrives does not stand for the command', async () => {
    frame.demo.set(true);
    const file = deferred<typeof account>();
    session.signInFile.mockReturnValue(file.promise);
    const { fixture, host } = await open();
    await press(fixture, copyButton(host));
    expect(writeText).toHaveBeenCalledExactlyOnceWith(ADDRESS);
    expect(words(copyButton(host))).toBe(strings['lots.task.copied']);
    file.resolve(account);
    await settle(fixture);
    expect(words(one(host, 'ocu-copy-box .code-box'))).toBe(command);
    expect(words(copyButton(host))).toBe(strings['lots.task.copy-command']);
  });

  it('shows the local variant when sign-in.json cannot be read', async () => {
    frame.demo.set(true);
    session.signInFile.mockRejectedValue(new Error('no file'));
    const { host } = await open();
    expect(words(one(host, 'ocu-copy-box .code-box'))).toBe(ADDRESS);
    expect(words(copyButton(host))).toBe(strings['lots.task.copy-address']);
  });
});

describe('the area', () => {
  it('lists the lots/next-expiring feature and routes the way to task check 2 only while the guide is on', () => {
    expect(area.feature).toBe('lots/next-expiring');
    expect(routes).toHaveLength(1);
    expect(routes[0].path).toBe(OPENS.slice(1));
    expect(routes[0].data).toEqual({ guideOnly: true });
    expect(routes[0].canMatch).toHaveLength(1);
  });

  const steps = (): AreaGuideStep[] => [guideOf('lots', area, guide)];

  it('has a guide file that the strip and the four ways both keep (F-3)', () => {
    expect(stripSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(taskSteps(steps(), ['status', area.feature]).map((step) => step.id)).toEqual([guide.id]);
    expect(stripSteps(steps(), ['status'])).toEqual([]);
    expect(guide).toMatchObject({ number: 6, task: 2, opens: OPENS, event: GUIDE_EVENT.taskTwoAnswered, label: 'lots.guide.label', next: 'lots.guide.next' });
  });

  it('says the run line only while the router is on the view', async () => {
    const router = TestBed.inject(Router);
    expect(guide.live).toBeTypeOf('function');
    const line = TestBed.runInInjectionContext(guide.live as NonNullable<typeof guide.live>);
    expect(line()).toBeNull();
    await router.navigateByUrl(OPENS);
    expect(line()).toEqual({ next: { key: 'lots.guide.run' } });
    await router.navigateByUrl('/');
    expect(line()).toBeNull();
  });

  it('counts the task as matching in the finish when the example matched, and as not compared on other data', () => {
    const [step] = stripSteps(steps(), [area.feature]);
    const matched = { [step.id]: { detail: { compared: true, matches: true }, resetNumber: null } };
    expect(checksLine([step], matched)).toEqual({ key: 'guide.finish.checks', params: { n: 1, total: 1 } });
    const other = { [step.id]: { detail: { compared: false, matches: false }, resetNumber: null } };
    expect(checksLine([step], other)).toEqual({ key: 'guide.finish.other-data', params: { total: 1 } });
    const bare = { [step.id]: { detail: null, resetNumber: null } };
    expect(checksLine([step], bare)).toEqual({ key: 'guide.finish.checks', params: { n: 0, total: 1 } });
    // Step 6 words no finish line of its own, so the finish keeps the guide's own closing line.
    expect(finishLines([step], matched, null)).toEqual([{ key: 'guide.finish.part-two' }]);
  });
});
