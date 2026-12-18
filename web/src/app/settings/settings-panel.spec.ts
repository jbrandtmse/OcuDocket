import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { ApiError, Decision, Job, PressAnswer, Setting } from '../../generated/api';
import { viewEntries } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { decisionAnswers, exampleOf, readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { ApprovePress } from '../decisions/approve-press';
import { Guide } from '../guide/guide-state';
import { AreaViewEntry, VIEW_ENTRY_ORDER, entriesOf, sortEntries } from '../shell/area';
import { ChangedFigures } from '../shell/changed-figures';
import { Frame } from '../shell/frame';
import { PRESS_LIMIT_MS, PressLock } from '../shell/press-lock';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { Session } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { fill } from '../shell/text.pipe';
import { ConfirmPress } from '../strip/confirm-press';
import { area } from './area';
import { routes } from './routes';
import { SettingsPanelComponent } from './settings-panel.component';

// Tier 1 of the settings view: the rows as the API serves them, the control of the minimum days, the one change and each way it
// ends, the lock against Approve and Confirm, the 65 s limit, changes stopped and the status regions, under jsdom, which applies no
// component stylesheet; how it looks is the gallery's check in Chromium (web/components/settings.spec.ts). The API and the frame are
// stubs and the answers are the contract's examples. Every name, value and figure is the API's as served; the screen's own words are
// read from the generated catalog strings.

const contract = readContract('settings');
const SOFT = new Set(['soft-goods-categories', 'unreliable-share']);
const served = (): Setting[] => (exampleOf<{ data: Setting[] }>(contract, 'listSettings', 'seven').data).filter((setting) => !SOFT.has(setting.id));
const applied = (): PressAnswer => ({ ...exampleOf<{ data: PressAnswer }>(contract, 'changeMinimumDays', 'applied').data, sentence: 'The minimum days are 14 now.', moved: [{ id: 'OcuShippableUnits', figure: { text: 'a moved figure', value: '1' } }] });

/** The served list with `days` as the current choice. */
function withCurrent(days: number): Setting[] {
  const list = served();
  for (const choice of list[0].choices ?? []) choice.current = choice.days === days;
  return list;
}

const stubs = {
  frame: {
    version: signal<string | null>('1-0'),
    features: signal<readonly string[]>(['settings', 'log']),
    changesStopped: signal(false),
    guideOn: signal(false),
    pressStarted: vi.fn(),
    refresh: vi.fn(),
  },
  listSettings: vi.fn(),
  changeMinimumDays: vi.fn(),
  approveDecision: vi.fn(),
  confirmJob: vi.fn(),
};

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
  stubs.frame.version.set('1-0');
  stubs.frame.features.set(['settings', 'log']);
  stubs.frame.changesStopped.set(false);
  for (const stub of [stubs.frame.pressStarted, stubs.frame.refresh, stubs.listSettings, stubs.changeMinimumDays, stubs.approveDecision, stubs.confirmJob]) stub.mockReset();
  stubs.frame.refresh.mockImplementation(() => Promise.resolve());
  stubs.listSettings.mockImplementation(() => Promise.resolve({ data: served() }));
  TestBed.configureTestingModule({
    providers: [
      provideRouter([], withHashLocation()),
      { provide: Frame, useValue: stubs.frame },
      { provide: Session, useValue: { status: signal(null) } },
      { provide: Guide, useValue: { report: vi.fn() } },
      { provide: ScrollKeeper, useValue: { toHome: vi.fn(() => Promise.resolve()) } },
      {
        provide: ShellApi,
        useValue: { listSettings: stubs.listSettings, changeMinimumDays: stubs.changeMinimumDays, approveDecision: stubs.approveDecision, confirmJob: stubs.confirmJob },
      },
    ],
  });
});

afterEach(() => {
  vi.useRealTimers();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found;
};

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  for (let turn = 0; turn < 6; turn += 1) {
    await vi.advanceTimersByTimeAsync(0);
    fixture.detectChanges();
  }
}

async function opened(): Promise<{ fixture: ComponentFixture<SettingsPanelComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(SettingsPanelComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

const rowOf = (host: HTMLElement): HTMLElement => all(host, '.box > .row')[0];
const buttonOf = (host: HTMLElement): HTMLButtonElement => one(host, 'ocu-button-primary button') as HTMLButtonElement;
const choose = async (fixture: ComponentFixture<unknown>, host: HTMLElement, days: number): Promise<void> => {
  const radio = all(host, 'input[type="radio"]').find((input) => (input as HTMLInputElement).value === String(days)) as HTMLInputElement;
  radio.click();
  await settle(fixture);
};
const label = (days: number): string => fill(strings['log.setting.choice'], { days });
const answered = (value: PressAnswer): Promise<unknown> => Promise.resolve({ data: value });

describe('the settings view', () => {
  it('shows the title and one row per served setting, in the served order, each with the name, the affects line and the value', async () => {
    const { host } = await opened();
    const list = served();
    expect(words(one(host, 'h1'))).toBe(strings['settings.view.title']);
    expect(host.querySelector('ocu-back-link')).not.toBeNull();
    expect(all(host, '.box')).toHaveLength(1);
    expect(all(host, '.box > .row')).toHaveLength(list.length);
    expect(all(host, '.box > .row .name').map(words)).toEqual(list.map((setting) => setting.name));
    expect(all(host, '.box > .row .affects').map(words)).toEqual(list.map((setting) => setting.affects));
    expect(all(host, '.box > .row .value').map(words)).toEqual(list.map((setting) => setting.value));
    expect(all(host, '.box > .row .name').every((name) => name.classList.contains('type-body-strong'))).toBe(true);
    expect(all(host, '.box > .row .value').every((value) => value.classList.contains('type-title'))).toBe(true);
    expect(stubs.listSettings).toHaveBeenCalledTimes(1);
  });

  it('says "Set at install" on each row that cannot change, with no control and no chevron, and on no other', async () => {
    const { host } = await opened();
    const rows = all(host, '.box > .row');
    const fixed = served().map((setting) => !setting.changeable);
    expect(rows.map((row) => row.querySelector('.fixed') !== null)).toEqual(fixed);
    for (const row of rows.filter((_, index) => fixed[index])) {
      expect(words(one(row, '.fixed'))).toBe(strings['settings.row.fixed']);
      expect(row.querySelector('input, button, fieldset, ocu-icon, a')).toBeNull();
    }
  });

  it('shows the loading line until the first answer and the failure notice when the load fails, whose Try again reads the list and nothing else', async () => {
    let answer: (value: unknown) => void = () => undefined;
    stubs.listSettings.mockImplementationOnce(() => new Promise((resolve) => (answer = resolve)));
    const fixture = TestBed.createComponent(SettingsPanelComponent);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(words(one(host, 'ocu-progress-line'))).toBe(strings['shell.in-place.loading']);
    // The view's own status region stands from the first render and holds the loading line, then the failure notice.
    const first = all(host, '[role="status"]');
    expect(first).toHaveLength(1);
    expect(one(host, 'ocu-progress-line').closest('[role="status"]')).toBe(first[0]);
    answer(Promise.reject(new Error('down')));
    await settle(fixture);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
    expect(host.querySelector('.box')).toBeNull();
    expect(one(host, 'ocu-failure-notice').closest('[role="status"]')).toBe(first[0]);
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.listSettings).toHaveBeenCalledTimes(2);
    expect(all(host, '.box > .row')).toHaveLength(served().length);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(first[0].isConnected).toBe(true);
    expect(all(host, '[role="status"]')[0]).toBe(first[0]);
    expect(stubs.changeMinimumDays).not.toHaveBeenCalled();
  });
});

describe('the minimum days control', () => {
  it('is one native radio group of the served choices in the served order, the current one checked, each with its text and its two readings', async () => {
    const { host } = await opened();
    const choices = served()[0].choices ?? [];
    const group = one(host, 'fieldset');
    expect(words(one(group, 'legend'))).toBe(served()[0].name);
    const radios = all(group, 'input[type="radio"]') as HTMLInputElement[];
    expect(radios).toHaveLength(4);
    expect(new Set(radios.map((radio) => radio.name)).size).toBe(1);
    expect(radios.map((radio) => radio.value)).toEqual(choices.map((choice) => String(choice.days)));
    expect(radios.map((radio) => radio.checked)).toEqual(choices.map((choice) => choice.current));
    expect(all(group, '.segment .text-label').map(words)).toEqual(choices.map((choice) => choice.text));
    expect(all(group, '.under').map((under) => all(under, 'dt').map(words))).toEqual(choices.map(() => [strings['settings.panel.saves'], strings['settings.panel.shelf-life']]));
    expect(all(group, '.under').map((under) => all(under, 'dd').map(words))).toEqual(choices.map((choice) => [choice.saves, choice.shelfLifeLeft]));
    // Each radio is described by the readings under its own segment.
    all(group, 'input[type="radio"]').forEach((radio, index) => expect(group.querySelector(`#${radio.getAttribute('aria-describedby')}`)).toBe(all(group, '.under')[index]));
    expect(all(group, '.segment.chosen')).toHaveLength(1);
    expect(all(group, '.segment.chosen ocu-icon')).toHaveLength(1);
  });

  it('holds the button unavailable with "Choose another value." while the chosen value is the current one', async () => {
    const { host } = await opened();
    const button = buttonOf(host);
    expect(words(button)).toBe(label(21));
    expect(button.disabled).toBe(true);
    expect(words(one(host, 'ocu-button-primary .reason'))).toBe(strings['settings.panel.same']);
    expect(button.getAttribute('aria-describedby')).toBe(one(host, 'ocu-button-primary .reason').id);
  });

  it('sends nothing when a value is chosen: the button names it and is available', async () => {
    const { fixture, host } = await opened();
    await choose(fixture, host, 14);
    expect(words(buttonOf(host))).toBe(label(14));
    expect(buttonOf(host).disabled).toBe(false);
    expect(host.querySelector('ocu-button-primary .reason')).toBeNull();
    expect(stubs.changeMinimumDays).not.toHaveBeenCalled();
    expect(stubs.frame.pressStarted).not.toHaveBeenCalled();
    expect((all(host, 'input[type="radio"]') as HTMLInputElement[]).map((radio) => radio.checked)).toEqual([false, true, false, false]);
    await choose(fixture, host, 21);
    expect(buttonOf(host).disabled).toBe(true);
  });

  it('shows the value only, with no group, no button and no "Set at install", while changes are stopped', async () => {
    stubs.frame.changesStopped.set(true);
    const { host } = await opened();
    const row = rowOf(host);
    expect(words(one(row, '.value'))).toBe(served()[0].value);
    expect(row.querySelector('fieldset, input, button, ocu-button-primary, .fixed')).toBeNull();
    expect(all(host, '.fixed')).toHaveLength(served().length - 1);
  });
});

describe('the change', () => {
  it('sends one change with the old and the new value, behind a progress line, takes the lock, then shows "Done." and the served sentence', async () => {
    let answer: (value: unknown) => void = () => undefined;
    stubs.changeMinimumDays.mockImplementation(() => new Promise((resolve) => (answer = resolve)));
    const { fixture, host } = await opened();
    const lock = TestBed.inject(PressLock);
    await choose(fixture, host, 14);
    buttonOf(host).click();
    fixture.detectChanges();
    expect(document.querySelector('dialog[open]')).toBeNull();
    expect(lock.busy()).toBe(true);
    expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
    expect(stubs.changeMinimumDays).toHaveBeenCalledWith({ oldValue: 21, newValue: 14 });
    const line = one(host, 'ocu-button-primary ocu-progress-line');
    expect(words(line)).toBe(fill(strings['settings.panel.changing'], { days: 14 }));
    expect(host.querySelector('ocu-button-primary button')).toBeNull();
    await vi.advanceTimersByTimeAsync(10_000);
    fixture.detectChanges();
    expect(words(line)).toBe(strings['press.progress.later']);
    stubs.listSettings.mockImplementation(() => Promise.resolve({ data: withCurrent(14) }));
    answer(answered(applied()));
    await settle(fixture);
    expect(lock.busy()).toBe(false);
    const notice = one(rowOf(host), 'ocu-approve-notice ocu-result-notice');
    expect(words(one(notice, '.lead'))).toBe(strings['press.notice.done']);
    expect(words(notice)).toContain(applied().sentence);
    expect(words(notice).startsWith(`${strings['press.notice.done']} ${applied().sentence}`)).toBe(true);
    expect(notice.querySelector('.shown, .spoken')).toBeNull();
    expect(TestBed.inject(ChangedFigures).kpis().has('OcuShippableUnits')).toBe(true);
    expect(stubs.frame.refresh).toHaveBeenCalled();
    expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
  });

  it('shows the refetched value as current and the button unavailable again once the list moves', async () => {
    stubs.changeMinimumDays.mockImplementation(() => answered(applied()));
    const { fixture, host } = await opened();
    await choose(fixture, host, 14);
    buttonOf(host).click();
    await settle(fixture);
    stubs.listSettings.mockImplementation(() => Promise.resolve({ data: withCurrent(14) }));
    stubs.frame.version.set('1-6');
    await settle(fixture);
    expect((all(host, 'input[type="radio"]') as HTMLInputElement[]).map((radio) => radio.checked)).toEqual([false, true, false, false]);
    expect(buttonOf(host).disabled).toBe(true);
    expect(words(one(host, 'ocu-button-primary .reason'))).toBe(strings['settings.panel.same']);
    expect(words(buttonOf(host))).toBe(label(14));
  });

  it('shows the failure notice for a failed outcome, refreshes, leaves the value, and Try again reads the list and never sends the change again', async () => {
    stubs.changeMinimumDays.mockImplementation(() => answered({ ...applied(), outcome: 'failed', moved: [] }));
    const { fixture, host } = await opened();
    await choose(fixture, host, 14);
    buttonOf(host).click();
    await settle(fixture);
    expect(host.querySelector('ocu-failure-notice')).not.toBeNull();
    expect(host.querySelector('ocu-approve-notice')).toBeNull();
    expect(stubs.frame.refresh).toHaveBeenCalled();
    expect(words(one(rowOf(host), '.value'))).toBe(served()[0].value);
    one(host, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.listSettings).toHaveBeenCalledTimes(2);
    expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
    // Once the list has answered, the notice the change left is gone.
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
  });

  for (const code of ['not-open', 'not-found']) {
    it(`shows the one refusal message in the row and refreshes for a ${code}`, async () => {
      stubs.changeMinimumDays.mockImplementation(() => Promise.reject(new ApiError(code === 'not-open' ? 409 : 404, code)));
      const { fixture, host } = await opened();
      await choose(fixture, host, 14);
      buttonOf(host).click();
      await settle(fixture);
      const notice = one(rowOf(host), 'ocu-approve-notice ocu-result-notice');
      expect(notice.getAttribute('data-tone')).toBe('warning');
      expect(words(notice)).toBe(strings['common.error.not-open']);
      expect(stubs.frame.refresh).toHaveBeenCalled();
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
    });
  }

  it('shows the not-ready message in the row and refreshes for a 409 not-ready', async () => {
    stubs.changeMinimumDays.mockImplementation(() => Promise.reject(new ApiError(409, 'not-ready')));
    const { fixture, host } = await opened();
    await choose(fixture, host, 14);
    buttonOf(host).click();
    await settle(fixture);
    const notice = one(rowOf(host), 'ocu-approve-notice ocu-result-notice');
    expect(notice.getAttribute('data-tone')).toBe('warning');
    expect(words(notice)).toBe(strings['common.error.not-ready']);
    expect(words(notice)).not.toBe(strings['common.error.not-open']);
    expect(stubs.frame.refresh).toHaveBeenCalled();
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    // The row still offers the change, for the press the message asks for again.
    await choose(fixture, host, 7);
    expect(buttonOf(host).disabled).toBe(false);
  });

  it('shows no notice for a press that changes-stopped refuses, and refreshes the frame so its banner explains', async () => {
    stubs.changeMinimumDays.mockImplementation(() => Promise.reject(new ApiError(409, 'changes-stopped')));
    const { fixture, host } = await opened();
    await choose(fixture, host, 14);
    buttonOf(host).click();
    await settle(fixture);
    expect(host.querySelector('ocu-result-notice, ocu-failure-notice, ocu-progress-line')).toBeNull();
    expect(stubs.frame.refresh).toHaveBeenCalled();
  });

  const noAnswers: ReadonlyArray<readonly [string, () => Promise<unknown>]> = [
    ['a 500 internal', () => Promise.reject(new ApiError(500, 'internal'))],
    ['an empty 2xx answer that resolves undefined (DW-698)', () => Promise.resolve(undefined)],
    ['an empty 2xx answer that resolves null (DW-698)', () => Promise.resolve(null)],
    ['an envelope with no data (DW-698)', () => Promise.resolve({ asOf: '2026-12-11', stateVersion: '1-1' })],
    ['an envelope whose data is null (DW-698)', () => Promise.resolve({ asOf: '2026-12-11', stateVersion: '1-1', data: null })],
  ];
  for (const [named, answer] of noAnswers) {
    it(`shows the failure notice with the decision-log pointer for ${named}, and claims no outcome`, async () => {
      stubs.changeMinimumDays.mockImplementation(answer);
      const { fixture, host } = await opened();
      await choose(fixture, host, 14);
      buttonOf(host).click();
      await settle(fixture);
      const notice = one(rowOf(host), 'ocu-failure-notice');
      expect(words(notice)).toContain(strings['shell.failure.no-answer']);
      expect(one(notice, 'a.link').getAttribute('href')).toBe('#/log');
      expect(host.querySelector('ocu-progress-line')).toBeNull();
      expect(TestBed.inject(PressLock).busy()).toBe(false);
      expect(stubs.frame.refresh).not.toHaveBeenCalled();
      expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(ChangedFigures).kpis().size).toBe(0);
      // Its "Try again" reads the list once more and never sends the change again, whose outcome is not known.
      one(notice, 'ocu-button-secondary button').click();
      await settle(fixture);
      expect(stubs.listSettings).toHaveBeenCalledTimes(2);
      expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
    });
  }

  describe('no outcome', () => {
    // A 503 `no-outcome`: the change was not sent, or had not finished, when the press deadline passed. It may still be applied (DW-757), so the row
    // says the outcome is not known yet, offers the button again, and shows the value as the list now reads it. The minimum days have no
    // state field of their own: the notice goes only when the list reads the pressed value as current.
    const pressed = async (): Promise<{ fixture: ComponentFixture<SettingsPanelComponent>; host: HTMLElement }> => {
      stubs.changeMinimumDays.mockImplementation(() => Promise.reject(new ApiError(503, 'no-outcome')));
      const { fixture, host } = await opened();
      await choose(fixture, host, 14);
      buttonOf(host).click();
      await settle(fixture);
      return { fixture, host };
    };

    it('shows the warning notice with the decision log sentence and link in the row, no failure notice, and the button again', async () => {
      const { host } = await pressed();
      const notice = one(rowOf(host), 'ocu-result-notice');
      expect(notice.getAttribute('data-tone')).toBe('warning');
      expect(all(notice, 'p.sentence').map(words)).toEqual([strings['press.notice.no-outcome'], strings['shell.failure.no-answer']]);
      expect(one(notice, 'a.link').getAttribute('href')).toBe('#/log');
      expect(words(one(notice, 'a.link'))).toBe(strings['shell.failure.open-log']);
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(host)).not.toContain(strings['shell.failure.message']);
      expect(host.querySelector('ocu-progress-line')).toBeNull();
      expect(buttonOf(host).disabled).toBe(false);
      expect(words(buttonOf(host))).toBe(label(14));
      expect(TestBed.inject(PressLock).busy()).toBe(false);
      expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(ChangedFigures).kpis().size).toBe(0);
    });

    it('shows the notice without the log sentence and link while the status does not list the log', async () => {
      stubs.frame.features.set(['settings']);
      const { host } = await pressed();
      const notice = one(rowOf(host), 'ocu-result-notice');
      expect(all(notice, 'p.sentence').map(words)).toEqual([strings['press.notice.no-outcome']]);
      expect(notice.querySelector('a')).toBeNull();
    });

    it('drops the notice and shows the pressed value as current when the list reads it as current after the version moves', async () => {
      const { fixture, host } = await pressed();
      stubs.listSettings.mockImplementation(() => Promise.resolve({ data: withCurrent(14) }));
      stubs.frame.version.set('1-6');
      await settle(fixture);
      expect(host.querySelector('ocu-result-notice')).toBeNull();
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(host)).not.toContain(strings['press.notice.no-outcome']);
      expect((all(host, 'input[type="radio"]') as HTMLInputElement[]).map((radio) => radio.checked)).toEqual([false, true, false, false]);
      expect(buttonOf(host).disabled).toBe(true);
      expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
    });

    it('does not bring the notice back when the list, once read at the pressed value, later reads another value', async () => {
      const { fixture, host } = await pressed();
      stubs.listSettings.mockImplementation(() => Promise.resolve({ data: withCurrent(14) }));
      stubs.frame.version.set('1-6');
      await settle(fixture);
      expect(host.querySelector('ocu-result-notice')).toBeNull();
      stubs.listSettings.mockImplementation(() => Promise.resolve({ data: withCurrent(21) }));
      stubs.frame.version.set('1-7');
      await settle(fixture);
      expect(host.querySelector('ocu-result-notice')).toBeNull();
      expect(words(host)).not.toContain(strings['press.notice.no-outcome']);
      expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
    });

    it('drops the notice while changes are stopped, once the list reads the pressed value as current', async () => {
      const { fixture, host } = await pressed();
      stubs.frame.changesStopped.set(true);
      stubs.listSettings.mockImplementation(() => Promise.resolve({ data: withCurrent(14) }));
      stubs.frame.version.set('1-6');
      await settle(fixture);
      expect(host.querySelector('ocu-result-notice')).toBeNull();
      expect(words(host)).not.toContain(strings['press.notice.no-outcome']);
    });

    it('keeps the notice when the list still reads the old value after the version moves', async () => {
      const { fixture, host } = await pressed();
      const reads = stubs.listSettings.mock.calls.length;
      stubs.frame.version.set('1-6');
      await settle(fixture);
      expect(stubs.listSettings.mock.calls.length).toBeGreaterThan(reads);
      expect(words(one(rowOf(host), 'ocu-result-notice'))).toContain(strings['press.notice.no-outcome']);
      expect(buttonOf(host).disabled).toBe(false);
    });

    it('sends the change once more when the button is pressed under the notice, and the progress line replaces the notice', async () => {
      const { fixture, host } = await pressed();
      stubs.changeMinimumDays.mockImplementation(() => new Promise(() => undefined));
      buttonOf(host).click();
      await settle(fixture);
      expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(2);
      expect(host.querySelector('ocu-result-notice')).toBeNull();
      expect(host.querySelector('ocu-button-primary ocu-progress-line')).not.toBeNull();
    });
  });

  it('gives up on a call that never answers at 65 s, sends once, shows the no-answer-yet notice and offers the button again', async () => {
    let answer: (value: unknown) => void = () => undefined;
    stubs.changeMinimumDays.mockImplementation(() => new Promise((resolve) => (answer = resolve)));
    const { fixture, host } = await opened();
    const lock = TestBed.inject(PressLock);
    await choose(fixture, host, 14);
    buttonOf(host).click();
    await vi.advanceTimersByTimeAsync(PRESS_LIMIT_MS - 1);
    fixture.detectChanges();
    expect(lock.busy()).toBe(true);
    expect(host.querySelector('ocu-result-notice')).toBeNull();
    await vi.advanceTimersByTimeAsync(1);
    await settle(fixture);
    expect(lock.busy()).toBe(false);
    const notice = one(rowOf(host), 'ocu-result-notice');
    expect(notice.getAttribute('data-tone')).toBe('warning');
    expect(words(notice)).toBe(strings['press.notice.no-answer-yet']);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(words(buttonOf(host))).toBe(label(14));
    expect(buttonOf(host).disabled).toBe(false);
    answer(answered(applied()));
    await settle(fixture);
    expect(words(one(rowOf(host), 'ocu-result-notice'))).toBe(strings['press.notice.no-answer-yet']);
    expect(TestBed.inject(ChangedFigures).kpis().size).toBe(0);
    expect(stubs.changeMinimumDays).toHaveBeenCalledTimes(1);
    expect(stubs.frame.refresh).not.toHaveBeenCalled();
  });

  it('keeps the same status node in the row before, while and after each outcome', async () => {
    const outcomes: (() => Promise<unknown>)[] = [() => answered(applied()), () => answered({ ...applied(), outcome: 'failed', moved: [] }), () => Promise.reject(new ApiError(409, 'not-open')), () => Promise.reject(new ApiError(503, 'no-outcome'))];
    const { fixture, host } = await opened();
    const regions = (): Element[] => all(host, '[role="status"]');
    const rowRegion = one(rowOf(host), ':scope > ocu-status');
    const before = regions();
    for (const outcome of outcomes) {
      stubs.changeMinimumDays.mockImplementationOnce(outcome);
      await choose(fixture, host, 14);
      buttonOf(host).click();
      await settle(fixture);
      expect(one(rowOf(host), ':scope > ocu-status')).toBe(rowRegion);
      expect(rowRegion.getAttribute('role')).toBe('status');
      expect(regions()).toHaveLength(before.length);
      regions().forEach((node, index) => expect(node).toBe(before[index]));
      expect(all(host, '[role="status"] [role="status"]')).toHaveLength(0);
      expect(rowRegion.children.length).toBeGreaterThan(0);
      TestBed.inject(ChangedFigures).actionStarted();
      fixture.detectChanges();
      expect(rowRegion.children).toHaveLength(0);
    }
    regions().forEach((node, index) => expect(node).toBe(before[index]));
  });
});

describe('the lock', () => {
  const decision: Decision = decisionAnswers(readContract('decisions')).open.data;
  const option = decision.options.find((candidate) => !candidate.asksFirst) ?? decision.options[0];
  const job: Job = (stripAnswers(readContract('strip')).noAsk.data.jobs as Job[])[0];

  for (const which of ['Approve', 'Confirm']) {
    it(`sends nothing while an ${which} is in flight and offers the button with no reason line`, async () => {
      const held = new Promise(() => undefined);
      stubs.approveDecision.mockImplementation(() => held);
      stubs.confirmJob.mockImplementation(() => held);
      const { fixture, host } = await opened();
      await choose(fixture, host, 14);
      if (which === 'Approve') TestBed.inject(ApprovePress).approve(decision, option.id);
      else TestBed.inject(ConfirmPress).confirm(job, false, 0);
      expect(TestBed.inject(PressLock).busy()).toBe(true);
      await settle(fixture);
      expect(buttonOf(host).disabled).toBe(true);
      expect(host.querySelector('ocu-button-primary .reason')).toBeNull();
      buttonOf(host).click();
      await settle(fixture);
      expect(stubs.changeMinimumDays).not.toHaveBeenCalled();
      expect(stubs.frame.pressStarted).toHaveBeenCalledTimes(1);
    });

    it(`offers no ${which} while a settings change is in flight`, async () => {
      stubs.changeMinimumDays.mockImplementation(() => new Promise(() => undefined));
      const { fixture, host } = await opened();
      await choose(fixture, host, 14);
      buttonOf(host).click();
      await settle(fixture);
      expect(TestBed.inject(PressLock).busy()).toBe(true);
      if (which === 'Approve') TestBed.inject(ApprovePress).approve(decision, option.id);
      else TestBed.inject(ConfirmPress).confirm(job, false, 0);
      await settle(fixture);
      expect(stubs.approveDecision).not.toHaveBeenCalled();
      expect(stubs.confirmJob).not.toHaveBeenCalled();
    });
  }
});

describe('the area', () => {
  it('has the "Settings" entry at its own order, opening #/settings, and a route for it behind the settings feature', () => {
    expect(area.feature).toBe('settings');
    expect(area.slot).toBeUndefined();
    expect(area.entry).toEqual({ order: VIEW_ENTRY_ORDER.settings, label: 'settings.view.title', opens: { route: '/settings' } });
    expect(strings['settings.view.title']).toBe('Settings');
    expect(routes.map((route) => route.path)).toEqual(['settings']);
  });

  it('sits after the decision log and before the dashboards, or at its own place while they are absent', () => {
    const entry = (folder: string, order: number): AreaViewEntry => entriesOf(folder, { feature: folder, entry: { order, label: 'settings.view.title', opens: { route: `/${folder}` } } })[0];
    const log = entry('log', VIEW_ENTRY_ORDER.decisionLog);
    const dashboards = entry('dashboards', VIEW_ENTRY_ORDER.dashboards);
    const mine = entriesOf('settings', area)[0];
    expect(sortEntries([dashboards, mine, log]).map((each) => each.folder)).toEqual(['log', 'settings', 'dashboards']);
    expect(sortEntries([dashboards, mine]).map((each) => each.folder)).toEqual(['settings', 'dashboards']);
    expect(sortEntries([mine, log]).map((each) => each.folder)).toEqual(['log', 'settings']);
    expect(viewEntries.find((each) => each.folder === 'settings')?.opens).toEqual({ route: '/settings' });
  });
});
