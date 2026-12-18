import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { ApiError, Decision, Job } from '../../generated/api';
import { strings } from '../../generated/strings';
import { confirmAnswers, decisionAnswers, pressAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { ApprovePress } from '../decisions/approve-press';
import { DecisionViewComponent } from '../decisions/decision-view.component';
import { HomeNotice } from '../decisions/home-notice';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { StripStep } from '../guide/steps';
import { KpiGridComponent } from '../kpi/kpi-grid.component';
import { ChangedFigures } from '../shell/changed-figures';
import { PressLock } from '../shell/press-lock';
import { ConfirmPress } from './confirm-press';
import { JobRowComponent } from './job-row.component';
import { TodoStripComponent } from './todo-strip.component';
import { JOB, LIST, all, appliedStep, confirmOf, deferred, jobRow, linkOf, one, pressedStep, rowByTitle, served, settle, stripWith, strips, stubs, tones, useStripHooks, words } from './strip.spec-setup';

// Tier 1 of Confirm on the strip, from the first press to the last answer, and of a job row with a press. The shared stubs and helpers
// are in strip.spec-setup.ts. Under jsdom, which applies no component stylesheet; how it looks is the gallery's check in Chromium
// (web/components/strip.spec.ts).

useStripHooks();

// Confirm from the first press to the last answer: the real strip, ConfirmPress, PressLock, ChangedFigures, HomeNotice and Guide, with
// the stub ShellApi held at a gate so that every state between the press and the answer can be read. The strip's answers after the
// press are the fixtures `confirmed`, `jobLeft`, `failedConfirm` and `noAsk`; the Confirm answers are `confirmAnswers`.

describe('Confirm, the press', () => {
  const confirms = confirmAnswers(readContract('strip'));
  const presses = pressAnswers(readContract('decisions'));
  const decisions = decisionAnswers(readContract('decisions'));
  const requestExample = readContract('strip').paths['/v1/strip/{uid}/confirm'].post.requestBody.content['application/json'].examples['expired-stock'].value;
  const TITLE = 'Remove expired stock';
  const EXPIRED = 'OcuExpiredUnits';
  let releases: Array<ReturnType<typeof vi.fn>> = [];
  type Opened = { fixture: ComponentFixture<TodoStripComponent>; host: HTMLElement };
  type Name = keyof typeof confirms;

  beforeEach(() => {
    releases = [];
    stubs.frame.features.set(['decisions', 'strip', 'log']);
    stubs.frame.pause.mockImplementation(() => {
      const release = vi.fn();
      releases.push(release);
      return release;
    });
    vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
  });

  const dialogOf = (host: HTMLElement): HTMLDialogElement | null => host.querySelector('ocu-large-amount-step dialog');
  const confirmButtons = (host: HTMLElement): HTMLElement[] => all(host, 'ocu-button-secondary.side button');
  const approveButtons = (host: HTMLElement): HTMLElement[] => all(host, 'ocu-button-primary button');
  const noticeOf = (row: ParentNode): HTMLElement | null => row.querySelector('ocu-confirm-notice');
  const sideOf = (row: HTMLElement): HTMLElement | null => row.querySelector('.side');
  const gate = (): ReturnType<typeof deferred<{ data: unknown }>> => {
    const held = deferred<{ data: unknown }>();
    stubs.confirmJob.mockImplementation(() => held.promise);
    return held;
  };
  const answer = (name: Name): { data: unknown } => structuredClone(confirms[name]);
  const error = (name: 'refused' | 'notReady' | 'stopped' | 'noOutcome' | 'gone'): ApiError => new ApiError(presses.errorStatus[name], presses[name].code);
  const guideRecord = (step: StripStep): unknown => TestBed.inject(Guide).done()[step.id]?.detail;
  const stripNow = (name: keyof typeof strips): void => {
    stubs.getStrip.mockImplementation(() => Promise.resolve(served(name)));
  };
  const moveVersion = async (opened: Opened, version: string): Promise<void> => {
    stubs.frame.version.set(version);
    await settle(opened.fixture);
  };
  /** Presses Confirm on `uid`, focused as a reader's press would leave it. */
  const pressConfirm = async (opened: Opened, uid = JOB): Promise<HTMLElement> => {
    const button = confirmOf(jobRow(opened.host, uid))!;
    button.focus();
    button.click();
    await settle(opened.fixture);
    return button;
  };
  const agree = async (opened: Opened): Promise<void> => {
    one(dialogOf(opened.host) as HTMLElement, 'ocu-button-primary button').click();
    await settle(opened.fixture);
  };
  /** Opens the strip, presses Confirm, agrees and holds the answer. */
  const confirmHeld = async (name: keyof typeof strips = 'mustShip'): Promise<{ opened: Opened; held: ReturnType<typeof gate> }> => {
    const held = gate();
    const opened = await stripWith(served(name));
    await pressConfirm(opened);
    if (dialogOf(opened.host) !== null) await agree(opened);
    return { opened, held };
  };
  /** Confirms the job and settles with the answer `name`, or with the failure. */
  const confirmAnswered = async (outcome: Name | ApiError, name: keyof typeof strips = 'mustShip'): Promise<Opened> => {
    const { opened, held } = await confirmHeld(name);
    if (outcome instanceof ApiError) held.reject(outcome);
    else held.resolve(answer(outcome));
    await settle(opened.fixture);
    return opened;
  };

  describe('the step', () => {
    it('shows the Job pill, the title, the amount, the rule and the two buttons in order, takes focus and makes no call', async () => {
      const opened = await stripWith();
      const button = await pressConfirm(opened);
      const dialog = dialogOf(opened.host) as HTMLDialogElement;
      expect(dialog.hasAttribute('open')).toBe(true);
      expect(Array.from(dialog.children).map((child) => child.className.split(' ')[0])).toEqual(['pills', 'name', 'amount', 'rule', 'buttons']);
      expect(Array.from(dialog.children).slice(0, 4).map(words)).toEqual([strings['strip.pill.job'], TITLE, '$19,302.50', strings['press.step.rule']]);
      expect(tones(one(dialog, '.pills'))).toEqual([[strings['strip.pill.job'], 'neutral']]);
      expect(all(dialog, 'button').map(words)).toEqual([strings['press.step.back'], 'Agree to remove $19,302.50']);
      expect(dialog.contains(document.activeElement)).toBe(true);
      expect(document.activeElement).not.toBe(button);
      expect(stubs.confirmJob).not.toHaveBeenCalled();
      expect(stubs.frame.pressStarted).not.toHaveBeenCalled();
      expect(stubs.frame.pause).toHaveBeenCalledTimes(1);
    });

    it('leaves the rows as they were, closed or open', async () => {
      const opened = await stripWith();
      const row = jobRow(opened.host, JOB);
      await pressConfirm(opened);
      expect(linkOf(row).getAttribute('aria-expanded')).toBe('false');
      TestBed.inject(ConfirmPress).back();
      await settle(opened.fixture);
      linkOf(row).click();
      await settle(opened.fixture);
      await pressConfirm(opened);
      expect(dialogOf(opened.host)).not.toBeNull();
      expect(linkOf(row).getAttribute('aria-expanded')).toBe('true');
      expect(row.querySelector('table')).not.toBeNull();
    });

    it('closes on "Go back" and on Escape with focus on Confirm again, no call and no guide event', async () => {
      const opened = await stripWith();
      const button = await pressConfirm(opened);
      one(dialogOf(opened.host) as HTMLElement, 'ocu-button-secondary button').click();
      await settle(opened.fixture);
      expect(dialogOf(opened.host)).toBeNull();
      expect(document.activeElement).toBe(button);
      await pressConfirm(opened);
      dialogOf(opened.host)?.dispatchEvent(new Event('cancel', { cancelable: true }));
      await settle(opened.fixture);
      expect(dialogOf(opened.host)).toBeNull();
      expect(document.activeElement).toBe(button);
      expect(stubs.confirmJob).not.toHaveBeenCalled();
      expect(stubs.frame.pressStarted).not.toHaveBeenCalled();
      expect(guideRecord(pressedStep)).toBeUndefined();
      expect(releases.map((release) => release.mock.calls.length)).toEqual([1, 1]);
    });

    it('gives focus back to Confirm when the press itself left it unfocused, as a click does in Safari', async () => {
      const opened = await stripWith();
      const button = confirmOf(jobRow(opened.host, JOB))!;
      expect(document.activeElement).not.toBe(button);
      button.click();
      await settle(opened.fixture);
      one(dialogOf(opened.host) as HTMLElement, 'ocu-button-secondary button').click();
      await settle(opened.fixture);
      expect(document.activeElement).toBe(button);
    });

    it('closes with nothing sent when changes stop while it is open', async () => {
      const opened = await stripWith();
      await pressConfirm(opened);
      expect(dialogOf(opened.host)).not.toBeNull();
      stubs.frame.changesStopped.set(true);
      await settle(opened.fixture);
      expect(dialogOf(opened.host)).toBeNull();
      expect(TestBed.inject(ConfirmPress).asking()).toBeNull();
      expect(releases[0]).toHaveBeenCalledTimes(1);
      expect(stubs.confirmJob).not.toHaveBeenCalled();
      expect(stubs.frame.pressStarted).not.toHaveBeenCalled();
    });

    it('is gone, with nothing sent and the hold released, when the strip is destroyed while it is open, and does not come back', async () => {
      const opened = await stripWith();
      await pressConfirm(opened);
      opened.fixture.destroy();
      expect(TestBed.inject(ConfirmPress).asking()).toBeNull();
      expect(releases[0]).toHaveBeenCalledTimes(1);
      const again = await stripWith();
      expect(dialogOf(again.host)).toBeNull();
      expect(stubs.confirmJob).not.toHaveBeenCalled();
    });
  });

  describe('the call', () => {
    it('sends nothing without an ask for a job that does not ask first, once, with the amount it showed', async () => {
      const held = gate();
      const opened = await stripWith(served('noAsk'));
      await pressConfirm(opened);
      expect(dialogOf(opened.host)).toBeNull();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(stubs.confirmJob).toHaveBeenCalledWith(JOB, { amountShown: '19302.50' });
      held.resolve(answer('applied'));
      await settle(opened.fixture);
    });

    it('sends the contract example\'s body once on agree, with the amount of the job it was pressed on, and a second agree sends nothing', async () => {
      const { opened, held } = await confirmHeld();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(stubs.confirmJob).toHaveBeenCalledWith(JOB, requestExample);
      expect(requestExample).toEqual({ amountShown: '19302.50' });
      const press = TestBed.inject(ConfirmPress);
      press.agree();
      press.confirm(strips.mustShip.data.jobs[0], false, 0);
      press.agree();
      await settle(opened.fixture);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(stubs.frame.pressStarted).toHaveBeenCalledTimes(1);
      held.resolve(answer('applied'));
      await settle(opened.fixture);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('sends a null amount for a job that served none', async () => {
      const answerNoAmount = served('noAsk');
      answerNoAmount.data.jobs[0].amount = null;
      const held = gate();
      const opened = await stripWith(answerNoAmount);
      await pressConfirm(opened);
      expect(stubs.confirmJob).toHaveBeenCalledWith(JOB, { amountShown: null });
      held.resolve(answer('applied'));
      await settle(opened.fixture);
    });
  });

  describe('in progress', () => {
    it('shows the served words in place of the action line in the same render, keeps open rows open and offers Confirm and Approve nowhere', async () => {
      const opened = await stripWith();
      const row = jobRow(opened.host, JOB);
      linkOf(row).click();
      await settle(opened.fixture);
      const held = gate();
      await pressConfirm(opened);
      await agree(opened);
      expect(words(one(row, 'ocu-confirm-notice ocu-progress-line'))).toBe('Removing 7 lots\u2026');
      expect(row.querySelector('.action-line')).toBeNull();
      expect(one(row, 'ocu-confirm-notice').classList.contains('press')).toBe(true);
      expect(row.querySelector('table')).not.toBeNull();
      expect(row.querySelector('ocu-figure-rows')?.classList.contains('open')).toBe(true);
      expect(confirmButtons(opened.host)).toHaveLength(0);
      expect(sideOf(row)).toBeNull();
      expect(TestBed.inject(PressLock).busy()).toBe(true);
      expect(TestBed.inject(ApprovePress).busy()).toBe(true);
      expect(all(jobRow(opened.host, LIST), '.action-line')).toHaveLength(1);
      expect(stubs.frame.pressStarted).toHaveBeenCalledTimes(1);
      expect(guideRecord(pressedStep)).toEqual({ uid: JOB, title: TITLE, rowsOpen: true });
      held.resolve(answer('applied'));
      await settle(opened.fixture);
      expect(row.querySelector('ocu-progress-line')).toBeNull();
    });

    it('reports the press with the rows closed, once, when the call is sent and not before', async () => {
      const opened = await stripWith();
      const held = gate();
      const report = vi.spyOn(TestBed.inject(Guide), 'report');
      await pressConfirm(opened);
      expect(report).not.toHaveBeenCalled();
      await agree(opened);
      expect(report.mock.calls.filter(([event]) => event === GUIDE_EVENT.confirmPressed)).toEqual([[GUIDE_EVENT.confirmPressed, { uid: JOB, title: TITLE, rowsOpen: false }]]);
      expect(guideRecord(pressedStep)).toEqual({ uid: JOB, title: TITLE, rowsOpen: false });
      held.resolve(answer('applied'));
      await settle(opened.fixture);
    });

    it('rewords the line once after ten seconds, to "Still working", and never again', async () => {
      const opened = await stripWith(served('noAsk'));
      const held = gate();
      vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
      confirmOf(jobRow(opened.host, JOB))!.click();
      opened.fixture.detectChanges();
      const line = (): string => {
        opened.fixture.detectChanges();
        return words(one(opened.host, 'ocu-job-row ocu-progress-line'));
      };
      expect(line()).toBe('Removing 7 lots\u2026');
      vi.advanceTimersByTime(9_999);
      expect(line()).toBe('Removing 7 lots\u2026');
      vi.advanceTimersByTime(1);
      expect(line()).toBe(strings['press.progress.later']);
      vi.advanceTimersByTime(120_000);
      expect(line()).toBe(strings['press.progress.later']);
      vi.useRealTimers();
      held.resolve(answer('applied'));
      await settle(opened.fixture);
    });

    it('says the catalog\'s words when the job served none', async () => {
      const unworded = served('noAsk');
      unworded.data.jobs[0].progressText = null;
      const held = gate();
      const opened = await stripWith(unworded);
      await pressConfirm(opened);
      expect(words(one(opened.host, 'ocu-job-row ocu-progress-line'))).toBe(strings['press.progress.later']);
      held.resolve(answer('applied'));
      await settle(opened.fixture);
    });
  });

  describe('done', () => {
    it('stands in the row above the action line, with the confirmed pill in Confirm\'s place, the figures marked and the guide told', async () => {
      const opened = await confirmAnswered('withMoved');
      const row = jobRow(opened.host, JOB);
      const notice = one(row, 'ocu-confirm-notice ocu-result-notice');
      expect(notice.getAttribute('data-tone')).toBe('success');
      expect(words(one(notice, '[lead]'))).toBe(strings['press.notice.done']);
      expect(words(one(notice, '.sentence'))).toBe('You confirmed "Remove expired stock".');
      expect(words(one(notice, '.shown'))).toBe('Expired stock: 5,091 units \u2192 1,766 units.');
      expect(words(one(notice, '.spoken'))).toBe('Expired stock: from 5,091 units to 1,766 units.');
      expect(words(one(notice, 'a'))).toBe(strings['press.notice.log']);
      expect(noticeOf(row)!.compareDocumentPosition(one(row, '.action-line')) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
      expect(tones(one(row, '.action-line'))).toEqual([[strings['strip.pill.confirmed'], 'success']]);
      expect(one(row, '.side ocu-icon')).toBeTruthy();
      expect(confirmButtons(opened.host)).toHaveLength(0);
      const changed = TestBed.inject(ChangedFigures);
      expect([...changed.kpis()]).toEqual([EXPIRED]);
      expect(changed.count()).toBe(false);
      expect(guideRecord(appliedStep)).toEqual({ uid: JOB, title: TITLE, action: 'confirm', sentence: confirms.withMoved.data.sentence, figure: 'Expired stock', before: '5,091 units', after: '1,766 units' });
      expect(stubs.frame.refresh).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(PressLock).busy()).toBe(false);
    });

    it('stays, with the figures as the strip now serves them and the pill, after the version moves and the strip answers confirmed', async () => {
      const opened = await confirmAnswered('withMoved');
      stripNow('confirmed');
      await moveVersion(opened, '2-0');
      const row = jobRow(opened.host, JOB);
      expect(words(one(row, '.figures'))).toBe('0 lots \u00b7 0 units \u00b7 $0.00');
      expect(words(one(row, 'ocu-confirm-notice .sentence'))).toBe('You confirmed "Remove expired stock".');
      expect(tones(one(row, '.action-line'))).toEqual([[strings['strip.pill.confirmed'], 'success']]);
      expect(confirmButtons(opened.host)).toHaveLength(0);
      expect(stubs.getStrip).toHaveBeenCalledTimes(2);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('reads as served: a job served confirmed shows the pill with no notice, even while changes are stopped', async () => {
      stubs.frame.changesStopped.set(true);
      const opened = await stripWith(served('confirmed'));
      const row = jobRow(opened.host, JOB);
      expect(tones(one(row, '.action-line'))).toEqual([[strings['strip.pill.confirmed'], 'success']]);
      expect(noticeOf(row)).toBeNull();
      expect(confirmButtons(opened.host)).toHaveLength(0);
    });

    it('reads the contract\'s own example as served and marks nothing when it moved nothing', async () => {
      const opened = await confirmAnswered('applied');
      const row = jobRow(opened.host, JOB);
      expect(words(one(row, 'ocu-confirm-notice .shown'))).toBe('Expired stock: 8 lots \u2192 1 lot.');
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([]);
      expect(TestBed.inject(ChangedFigures).count()).toBe(false);
    });

    it('marks the KPI tile of the moved figure in Epic 4\'s grid and no other tile, and never the decision count', async () => {
      const definition = { counted: 'Counted here.', against: 'The as-of date.', leftOut: 'Left out here.' };
      stubs.listKpis.mockResolvedValue({
        data: [
          { id: EXPIRED, name: 'Expired units', figure: { text: '1,766 units', value: '1766' }, units: '', definition },
          { id: 'OcuLateOrders', name: 'Late sales orders', figure: { text: '1,234', value: '1234' }, units: 'orders', definition },
        ],
      });
      const grid = TestBed.createComponent(KpiGridComponent);
      await settle(grid);
      const gridHost = grid.nativeElement as HTMLElement;
      expect(all(gridHost, 'ocu-status-pill')).toHaveLength(0);
      await confirmAnswered('withMoved');
      grid.detectChanges();
      await settle(grid);
      const pills = all(gridHost, 'ocu-status-pill');
      expect(pills.map(words)).toEqual([strings['kpis.tile.changed']]);
      const tiles = all(gridHost, 'ocu-kpi-tile');
      expect(words(tiles.find((tile) => words(tile).includes('Expired units'))!)).toContain(strings['kpis.tile.changed']);
      expect(words(tiles.find((tile) => words(tile).includes('Late sales orders'))!)).not.toContain(strings['kpis.tile.changed']);
      expect(TestBed.inject(ChangedFigures).count()).toBe(false);
    });
  });

  describe('left the strip', () => {
    it('stands alone in the row\'s place, before the list row, with a row\'s divider, and stays', async () => {
      const opened = await confirmAnswered('withMoved');
      stripNow('jobLeft');
      await moveVersion(opened, '2-0');
      const rows = Array.from(one(opened.host, '.rows').children).map((child) => child.tagName.toLowerCase());
      expect(rows).toEqual(['ocu-status', 'ocu-confirm-notice', 'ocu-job-row', 'ocu-warning-row']);
      expect(all(opened.host, 'ocu-job-row')).toHaveLength(1);
      const alone = one(opened.host, 'ocu-confirm-notice.alone');
      expect(words(alone)).toContain('You confirmed "Remove expired stock".');
      expect(alone.querySelector('ocu-result-notice')).not.toBeNull();
      await moveVersion(opened, '3-0');
      expect(noticeOf(opened.host)).not.toBeNull();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('stands after the last job, before the warnings, when the job stood past the end', async () => {
      const opened = await confirmAnswered('withMoved');
      const jobsGone = served('jobLeft');
      jobsGone.data.jobs = [];
      stubs.getStrip.mockImplementation(() => Promise.resolve(structuredClone(jobsGone)));
      await moveVersion(opened, '2-0');
      expect(Array.from(one(opened.host, '.rows').children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-status', 'ocu-confirm-notice', 'ocu-warning-row']);
    });

    it('goes when the next action starts', async () => {
      const opened = await confirmAnswered('withMoved');
      stripNow('jobLeft');
      await moveVersion(opened, '2-0');
      TestBed.inject(ChangedFigures).actionStarted();
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
    });
  });

  describe('failed', () => {
    it('shows the failure notice with no log pointer and the Failed pill in Confirm\'s place, and Confirm never returns', async () => {
      const opened = await confirmAnswered('failed');
      const row = jobRow(opened.host, JOB);
      expect(one(row, 'ocu-confirm-notice ocu-failure-notice').textContent).toContain(strings['shell.failure.message']);
      expect(row.querySelector('ocu-confirm-notice a')).toBeNull();
      expect(row.querySelector('ocu-confirm-notice ocu-result-notice')?.getAttribute('data-tone')).toBe('warning');
      expect(tones(one(row, '.action-line'))).toEqual([[strings['decision-list.pill.failed'], 'warning']]);
      expect(confirmButtons(opened.host)).toHaveLength(0);
      expect(stubs.frame.refresh).toHaveBeenCalledTimes(1);
      expect(guideRecord(appliedStep)).toBeUndefined();
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([]);
      stripNow('failedConfirm');
      await moveVersion(opened, '2-0');
      expect(words(one(row, '.action-line'))).toContain('This job failed when it was confirmed.');
      expect(noticeOf(row)).not.toBeNull();
      expect(confirmButtons(opened.host)).toHaveLength(0);
    });

    it('marks the KPI tiles that a failed answer moved, and never the decision count', async () => {
      const moved = answer('failed') as { data: { moved: unknown[] } };
      moved.data.moved = structuredClone(confirms.withMoved.data.moved);
      const { opened, held } = await confirmHeld();
      held.resolve(moved);
      await settle(opened.fixture);
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([EXPIRED]);
      expect(TestBed.inject(ChangedFigures).count()).toBe(false);
      expect(tones(one(jobRow(opened.host, JOB), '.action-line'))).toEqual([[strings['decision-list.pill.failed'], 'warning']]);
    });

    it('reads the strip once on "Try again", never calls Confirm, and the row then reads as served', async () => {
      const opened = await confirmAnswered('failed');
      stripNow('failedConfirm');
      await moveVersion(opened, '2-0');
      const calls = stubs.getStrip.mock.calls.length;
      one(rowByTitle(opened.host, TITLE), 'ocu-confirm-notice button').click();
      await settle(opened.fixture);
      expect(stubs.getStrip).toHaveBeenCalledTimes(calls + 1);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      const row = rowByTitle(opened.host, TITLE);
      expect(noticeOf(row)).toBeNull();
      expect(tones(one(row, '.action-line'))).toEqual([[strings['decision-list.pill.failed'], 'warning']]);
      expect(words(one(row, '.action-line'))).toContain('This job failed when it was confirmed.');
    });
  });

  describe('no answer', () => {
    // DW-683: a 2xx with an empty body reaches the press as `undefined` (or a JSON `null`), or as an envelope with no `data` object.
    const cases: Array<[string, (held: ReturnType<typeof gate>) => void]> = [
      ['500 internal', (held) => held.reject(new ApiError(500, 'internal'))],
      ['504 from the gateway', (held) => held.reject(new ApiError(504, null))],
      ['a refused connection', (held) => held.reject(new TypeError('Failed to fetch'))],
      ['an empty answer (undefined)', (held) => held.resolve(undefined as never)],
      ['an empty answer (null)', (held) => held.resolve(null as never)],
      ['an envelope without data', (held) => held.resolve({ asOf: '2026-12-11', stateVersion: '1-1' } as never)],
      ['an envelope with null data', (held) => held.resolve({ asOf: '2026-12-11', stateVersion: '1-1', data: null } as never)],
    ];
    for (const [name, end] of cases) {
      it(`shows the failure notice with the log pointer and claims nothing, after ${name}`, async () => {
        const { opened, held } = await confirmHeld();
        end(held);
        await settle(opened.fixture);
        const row = jobRow(opened.host, JOB);
        const notice = one(row, 'ocu-confirm-notice');
        expect(words(notice)).toContain(strings['shell.failure.message']);
        expect(words(notice)).toContain(strings['shell.failure.no-answer']);
        expect(words(one(notice, 'a'))).toBe(strings['shell.failure.open-log']);
        expect(one(notice, 'a').getAttribute('href')).toContain('/log');
        expect(sideOf(row)).toBeNull();
        expect(tones(row).map(([, tone]) => tone)).not.toContain('warning');
        expect(tones(row).map(([word]) => word)).not.toContain(strings['strip.pill.confirmed']);
        expect(confirmButtons(opened.host)).toHaveLength(0);
        expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
        expect(guideRecord(appliedStep)).toBeUndefined();
        expect(TestBed.inject(PressLock).busy()).toBe(false);
      });
    }

    it('calls getStrip once on "Try again" and never Confirm, and then draws the job as it now stands', async () => {
      const { opened, held } = await confirmHeld();
      held.reject(new ApiError(500, 'internal'));
      await settle(opened.fixture);
      stripNow('confirmed');
      const calls = stubs.getStrip.mock.calls.length;
      one(jobRow(opened.host, JOB), 'ocu-confirm-notice button').click();
      await settle(opened.fixture);
      expect(stubs.getStrip).toHaveBeenCalledTimes(calls + 1);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      const row = jobRow(opened.host, JOB);
      expect(noticeOf(row)).toBeNull();
      expect(tones(one(row, '.action-line'))).toEqual([[strings['strip.pill.confirmed'], 'success']]);
    });

    it('keeps the press when the strip cannot be read again, and shows its notice again once the strip answers', async () => {
      const { opened, held } = await confirmHeld();
      held.reject(new ApiError(500, 'internal'));
      await settle(opened.fixture);
      stubs.getStrip.mockImplementation(() => Promise.reject(new Error('down')));
      one(jobRow(opened.host, JOB), 'ocu-confirm-notice button').click();
      await settle(opened.fixture);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(ConfirmPress).viewFor(JOB)?.kind).toBe('no-answer');
      stripNow('mustShip');
      one(opened.host, '.state button').click();
      await settle(opened.fixture);
      const row = jobRow(opened.host, JOB);
      expect(words(one(row, 'ocu-confirm-notice'))).toContain(strings['shell.failure.no-answer']);
      expect(sideOf(row)).toBeNull();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });
  });

  describe('no outcome', () => {
    // A 503 `no-outcome`: the command was not sent, or had not finished, when the press deadline passed. It may still be applied (DW-757), so the
    // row says the outcome is not known yet, offers Confirm again, and shows the job as the strip serves it once it reads confirmed or failed.
    const pressed = async (): Promise<Opened> => {
      const { opened, held } = await confirmHeld();
      held.reject(error('noOutcome'));
      await settle(opened.fixture);
      return opened;
    };

    it('shows the warning notice with the decision log sentence and link in the row, no failure notice, and Confirm offered again', async () => {
      const opened = await pressed();
      const row = jobRow(opened.host, JOB);
      const notice = one(row, 'ocu-confirm-notice ocu-result-notice');
      expect(notice.getAttribute('data-tone')).toBe('warning');
      expect(all(notice, 'p.sentence').map(words)).toEqual([strings['press.notice.no-outcome'], strings['shell.failure.no-answer']]);
      expect(words(one(notice, 'a'))).toBe(strings['shell.failure.open-log']);
      expect(one(notice, 'a').getAttribute('href')).toContain('/log');
      expect(row.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(row)).not.toContain(strings['shell.failure.message']);
      expect(confirmButtons(opened.host)).toHaveLength(1);
      expect(tones(row).map(([word]) => word)).not.toContain(strings['strip.pill.confirmed']);
      expect(guideRecord(appliedStep)).toBeUndefined();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(PressLock).busy()).toBe(false);
    });

    it('shows the notice without the log sentence and link while the status does not list the log', async () => {
      stubs.frame.features.set(['decisions', 'strip']);
      const opened = await pressed();
      const notice = one(jobRow(opened.host, JOB), 'ocu-confirm-notice ocu-result-notice');
      expect(all(notice, 'p.sentence').map(words)).toEqual([strings['press.notice.no-outcome']]);
      expect(notice.querySelector('a')).toBeNull();
      expect(confirmButtons(opened.host)).toHaveLength(1);
    });

    it('shows the confirmed pill with the notice gone when the strip refetch reads the job confirmed', async () => {
      const opened = await pressed();
      stripNow('confirmed');
      await moveVersion(opened, '2-0');
      const row = jobRow(opened.host, JOB);
      expect(noticeOf(row)).toBeNull();
      expect(words(row)).not.toContain(strings['press.notice.no-outcome']);
      expect(tones(one(row, '.action-line'))).toEqual([[strings['strip.pill.confirmed'], 'success']]);
      expect(confirmButtons(opened.host)).toHaveLength(0);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('does not bring the notice back alone when the job, once read confirmed, then leaves the strip', async () => {
      const opened = await pressed();
      stripNow('confirmed');
      await moveVersion(opened, '2-0');
      expect(noticeOf(jobRow(opened.host, JOB))).toBeNull();
      stripNow('jobLeft');
      await moveVersion(opened, '3-0');
      expect(noticeOf(opened.host)).toBeNull();
      expect(words(opened.host)).not.toContain(strings['press.notice.no-outcome']);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('shows the Failed pill and its failure sentence with the notice gone when the strip refetch reads the job failed', async () => {
      const opened = await pressed();
      stripNow('failedConfirm');
      await moveVersion(opened, '2-0');
      const row = rowByTitle(opened.host, TITLE);
      expect(noticeOf(row)).toBeNull();
      expect(words(row)).not.toContain(strings['press.notice.no-outcome']);
      expect(tones(one(row, '.action-line'))).toEqual([[strings['decision-list.pill.failed'], 'warning']]);
      expect(words(one(row, '.action-line'))).toContain('This job failed when it was confirmed.');
      expect(confirmButtons(opened.host)).toHaveLength(0);
    });

    it('keeps the notice and Confirm when the strip refetch still reads the job open', async () => {
      const opened = await pressed();
      const calls = stubs.getStrip.mock.calls.length;
      await moveVersion(opened, '2-0');
      expect(stubs.getStrip.mock.calls.length).toBeGreaterThan(calls);
      const row = jobRow(opened.host, JOB);
      expect(words(one(row, 'ocu-confirm-notice'))).toContain(strings['press.notice.no-outcome']);
      expect(confirmButtons(opened.host)).toHaveLength(1);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('sends Confirm once more when it is pressed under the notice, and the progress line replaces the notice', async () => {
      const opened = await pressed();
      const held = gate();
      await pressConfirm(opened);
      if (dialogOf(opened.host) !== null) await agree(opened);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(2);
      const row = rowByTitle(opened.host, TITLE);
      expect(row.querySelector('ocu-confirm-notice ocu-result-notice')).toBeNull();
      expect(row.querySelector('ocu-confirm-notice ocu-progress-line')).not.toBeNull();
      held.resolve(answer('withMoved'));
      await settle(opened.fixture);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(2);
    });
  });

  describe('refused', () => {
    for (const name of ['refused', 'gone'] as const) {
      it(`shows the one refusal message for a ${presses[name].code} and the row as it now stands, with nothing marked`, async () => {
        const { opened, held } = await confirmHeld();
        held.reject(error(name));
        await settle(opened.fixture);
        const row = jobRow(opened.host, JOB);
        const notice = one(row, 'ocu-confirm-notice ocu-result-notice');
        expect(notice.getAttribute('data-tone')).toBe('warning');
        expect(words(notice)).toBe(strings['common.error.not-open']);
        expect(stubs.frame.refresh).toHaveBeenCalledTimes(1);
        stripNow('confirmed');
        await moveVersion(opened, '2-0');
        expect(tones(one(jobRow(opened.host, JOB), '.action-line'))).toEqual([[strings['strip.pill.confirmed'], 'success']]);
        expect(noticeOf(jobRow(opened.host, JOB))).not.toBeNull();
        expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([]);
        expect(guideRecord(appliedStep)).toBeUndefined();
        expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      });
    }

    it('shows the not-ready message, in place of the refusal message, for a 409 not-ready, and refreshes the frame', async () => {
      const { opened, held } = await confirmHeld();
      held.reject(error('notReady'));
      await settle(opened.fixture);
      const row = jobRow(opened.host, JOB);
      const notice = one(row, 'ocu-confirm-notice ocu-result-notice');
      expect(notice.getAttribute('data-tone')).toBe('warning');
      expect(words(notice)).toBe(strings['common.error.not-ready']);
      expect(words(notice)).not.toBe(strings['common.error.not-open']);
      expect(stubs.frame.refresh).toHaveBeenCalledTimes(1);
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([]);
      expect(guideRecord(appliedStep)).toBeUndefined();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      // The job is still open, so its row still offers Confirm for the press the message asks for again.
      expect(all(row, 'ocu-button-secondary.side button')).toHaveLength(1);
    });

    it('stands alone in the row\'s place when the strip answers that the job has left', async () => {
      const { opened, held } = await confirmHeld();
      held.reject(error('refused'));
      await settle(opened.fixture);
      stripNow('jobLeft');
      await moveVersion(opened, '2-0');
      expect(one(opened.host, 'ocu-confirm-notice.alone').textContent).toContain(strings['common.error.not-open']);
      expect(all(opened.host, 'ocu-job-row')).toHaveLength(1);
    });
  });

  describe('changes stopped', () => {
    it('shows no notice, refreshes the frame, and holds Confirm nowhere with nothing in its place and the rows still open', async () => {
      const opened = await stripWith();
      const row = jobRow(opened.host, JOB);
      linkOf(row).click();
      await settle(opened.fixture);
      const held = gate();
      await pressConfirm(opened);
      await agree(opened);
      held.reject(error('stopped'));
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
      expect(stubs.frame.refresh).toHaveBeenCalledTimes(1);
      stubs.frame.changesStopped.set(true);
      await settle(opened.fixture);
      expect(confirmButtons(opened.host)).toHaveLength(0);
      expect(all(opened.host, '.side')).toHaveLength(0);
      expect(linkOf(row).getAttribute('aria-expanded')).toBe('true');
      expect(row.querySelector('table')).not.toBeNull();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('sends nothing for a Confirm called while changes are stopped', async () => {
      stubs.frame.changesStopped.set(true);
      const opened = await stripWith();
      TestBed.inject(ConfirmPress).confirm(strips.mustShip.data.jobs[0], false, 0);
      await settle(opened.fixture);
      expect(stubs.confirmJob).not.toHaveBeenCalled();
      expect(TestBed.inject(ConfirmPress).asking()).toBeNull();
    });

    it('sends nothing for a job that has no Confirm', async () => {
      const opened = await stripWith();
      TestBed.inject(ConfirmPress).confirm(strips.mustShip.data.jobs[1], false, 1);
      await settle(opened.fixture);
      expect(stubs.confirmJob).not.toHaveBeenCalled();
      expect(TestBed.inject(ConfirmPress).asking()).toBeNull();
    });
  });

  describe('one press of the screen at a time (DW-345)', () => {
    const approvable = (): Decision => structuredClone(decisions.open.data);

    it('offers no Confirm while an Approve is in flight, sends nothing for a direct call, and still shows the Approve answer in full', async () => {
      const opened = await stripWith();
      const record = TestBed.inject(ChangedFigures);
      const held = deferred<{ data: unknown }>();
      stubs.approveDecision.mockImplementation(() => held.promise);
      const report = vi.spyOn(TestBed.inject(Guide), 'report');
      TestBed.inject(ApprovePress).approve(approvable(), 'keep');
      await settle(opened.fixture);
      expect(stubs.approveDecision).toHaveBeenCalledTimes(1);
      expect(confirmButtons(opened.host)).toHaveLength(0);
      expect(all(opened.host, '.side')).toHaveLength(0);
      const epoch = record.epoch();
      TestBed.inject(ConfirmPress).confirm(strips.mustShip.data.jobs[0], false, 0);
      expect(TestBed.inject(ConfirmPress).asking()).toBeNull();
      await settle(opened.fixture);
      expect(dialogOf(opened.host)).toBeNull();
      TestBed.inject(ConfirmPress).agree();
      await settle(opened.fixture);
      expect(stubs.confirmJob).not.toHaveBeenCalled();
      expect(record.epoch()).toBe(epoch);
      held.resolve(structuredClone(presses.withMoved));
      await settle(opened.fixture);
      expect(TestBed.inject(HomeNotice).notice()?.kind).toBe('applied');
      expect(record.count()).toBe(true);
      expect([...record.kpis()]).toEqual([EXPIRED]);
      expect(report.mock.calls.map(([event]) => event)).toContain(GUIDE_EVENT.approveApplied);
      expect(confirmOf(jobRow(opened.host, JOB))).not.toBeNull();
    });

    it('offers no Approve while a Confirm is in flight, sends nothing for a direct call, and then shows the Confirm answer in its row', async () => {
      const { opened, held } = await confirmHeld();
      vi.mocked(TestBed.inject(Router).navigateByUrl).mockRestore();
      const harness = await RouterTestingHarness.create();
      TestBed.inject(Router).resetConfig([{ path: 'decisions/:uid', component: DecisionViewComponent }]);
      stubs.getDecision.mockImplementation(() => Promise.resolve(structuredClone(decisions.open)));
      await harness.navigateByUrl('/decisions/stop-buying__all');
      await settle(harness.fixture);
      const view = harness.fixture.nativeElement as HTMLElement;
      expect(view.querySelector('ocu-decision-detail')).not.toBeNull();
      expect(all(view, 'ocu-option-block')).toHaveLength(3);
      expect(approveButtons(view)).toHaveLength(0);
      TestBed.inject(ApprovePress).approve(approvable(), 'keep');
      expect(stubs.approveDecision).not.toHaveBeenCalled();
      held.resolve(answer('withMoved'));
      await settle(opened.fixture);
      expect(words(one(jobRow(opened.host, JOB), 'ocu-confirm-notice'))).toContain('You confirmed "Remove expired stock".');
      await settle(harness.fixture);
      expect(approveButtons(view).length).toBeGreaterThan(0);
    });

    it('releases the lock when the call ends with no answer', async () => {
      await confirmAnswered(error('noOutcome'));
      expect(TestBed.inject(PressLock).busy()).toBe(false);
      expect(TestBed.inject(ApprovePress).busy()).toBe(false);
    });
  });

  describe('what the rows keep while a press runs and after it (QA)', () => {
    it('draws no "See the lots" link while the progress line stands, and a press on the row still opens and closes its rows', async () => {
      const opened = await stripWith();
      const held = gate();
      await pressConfirm(opened);
      await agree(opened);
      const row = rowByTitle(opened.host, TITLE);
      expect(row.querySelector('ocu-figure-link')).toBeNull();
      expect(row.querySelector('ocu-figure-rows')?.classList.contains('open')).toBe(false);
      one(row, '.title').click();
      await settle(opened.fixture);
      expect(row.querySelector('ocu-figure-rows')?.classList.contains('open')).toBe(true);
      expect(row.querySelector('table')).not.toBeNull();
      one(row, '.figures').click();
      await settle(opened.fixture);
      expect(row.querySelector('ocu-figure-rows')?.classList.contains('open')).toBe(false);
      expect(words(one(row, 'ocu-progress-line'))).toBe('Removing 7 lots\u2026');
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      held.resolve(answer('applied'));
      await settle(opened.fixture);
    });

    it('keeps Confirm in a refused job\'s row while the strip still serves the job open, beside the refusal, and sends nothing more', async () => {
      const { opened, held } = await confirmHeld();
      held.reject(error('refused'));
      await settle(opened.fixture);
      const row = jobRow(opened.host, JOB);
      expect(words(one(row, 'ocu-confirm-notice'))).toBe(strings['common.error.not-open']);
      expect(confirmOf(row)).not.toBeNull();
      expect(tones(one(row, '.action-line'))).toEqual([]);
      expect(TestBed.inject(PressLock).busy()).toBe(false);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(ConfirmPress).asking()).toBeNull();
    });

    it('takes the notice away from the row when the next action starts, and the row reads as the strip serves it', async () => {
      const opened = await confirmAnswered('withMoved');
      const row = jobRow(opened.host, JOB);
      expect(noticeOf(row)).not.toBeNull();
      expect(confirmOf(row)).toBeNull();
      TestBed.inject(ChangedFigures).actionStarted();
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
      expect(tones(one(row, '.action-line'))).toEqual([]);
      expect(confirmOf(row)).not.toBeNull();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });

    it('takes the notice and the marks away from the row when a reset is seen after the answer', async () => {
      stubs.status.set({ data: { resetNumber: 1 } });
      const opened = await confirmAnswered('withMoved');
      expect(noticeOf(opened.host)).not.toBeNull();
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([EXPIRED]);
      stubs.status.set({ data: { resetNumber: 2 } });
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([]);
      expect(confirmOf(jobRow(opened.host, JOB))).not.toBeNull();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });
  });

  describe('a reset or a leave while the call runs', () => {
    it('drops the answer after a reset: no notice and no mark, the call made once', async () => {
      stubs.status.set({ data: { resetNumber: 1 } });
      const { opened, held } = await confirmHeld();
      stubs.status.set({ data: { resetNumber: 2 } });
      await settle(opened.fixture);
      held.resolve(answer('withMoved'));
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([]);
      expect(guideRecord(appliedStep)).toBeUndefined();
      expect(stubs.frame.refresh).not.toHaveBeenCalled();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(PressLock).busy()).toBe(false);
    });

    it('drops a refusal after a reset: no notice and no refresh, the call made once', async () => {
      stubs.status.set({ data: { resetNumber: 1 } });
      const { opened, held } = await confirmHeld();
      stubs.status.set({ data: { resetNumber: 2 } });
      await settle(opened.fixture);
      held.reject(error('refused'));
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
      expect(stubs.frame.refresh).not.toHaveBeenCalled();
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(PressLock).busy()).toBe(false);
    });

    it('still refreshes the frame for a stop answered after a reset, with no notice, the call made once', async () => {
      stubs.status.set({ data: { resetNumber: 1 } });
      const { opened, held } = await confirmHeld();
      stubs.status.set({ data: { resetNumber: 2 } });
      await settle(opened.fixture);
      held.reject(error('stopped'));
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
      expect(stubs.frame.refresh).toHaveBeenCalledTimes(1);
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(PressLock).busy()).toBe(false);
    });

    it('lets the press outlive the strip: its answer stands in the row when the strip is drawn again', async () => {
      const { opened, held } = await confirmHeld();
      opened.fixture.destroy();
      held.resolve(answer('withMoved'));
      await settle(opened.fixture);
      const again = await stripWith();
      expect(words(one(jobRow(again.host, JOB), 'ocu-confirm-notice'))).toContain('You confirmed "Remove expired stock".');
      expect(stubs.confirmJob).toHaveBeenCalledTimes(1);
    });
  });

  describe('the guide', () => {
    it('hears the press with the rows open and the applied answer with the first effect, and nothing for a "Go back"', async () => {
      const opened = await stripWith();
      linkOf(jobRow(opened.host, JOB)).click();
      await settle(opened.fixture);
      await pressConfirm(opened);
      one(dialogOf(opened.host) as HTMLElement, 'ocu-button-secondary button').click();
      await settle(opened.fixture);
      expect(guideRecord(pressedStep)).toBeUndefined();
      const held = gate();
      await pressConfirm(opened);
      await agree(opened);
      expect(guideRecord(pressedStep)).toEqual({ uid: JOB, title: TITLE, rowsOpen: true });
      held.resolve(answer('withMoved'));
      await settle(opened.fixture);
      expect(guideRecord(appliedStep)).toEqual({ uid: JOB, title: TITLE, action: 'confirm', sentence: confirms.withMoved.data.sentence, figure: 'Expired stock', before: '5,091 units', after: '1,766 units' });
    });

    it('reports null figures for an applied answer with no effect line', async () => {
      const bare = answer('applied') as { data: { effect: unknown[] } };
      bare.data.effect = [];
      const { opened, held } = await confirmHeld();
      held.resolve(bare);
      await settle(opened.fixture);
      expect(guideRecord(appliedStep)).toEqual({ uid: JOB, title: TITLE, action: 'confirm', sentence: confirms.applied.data.sentence, figure: null, before: null, after: null });
    });
  });
});

describe('a job row with a press', () => {
  const rowWith = async (job: Job, inputs: Record<string, unknown>): Promise<HTMLElement> => {
    const fixture = TestBed.createComponent(JobRowComponent);
    fixture.componentRef.setInput('job', job);
    for (const [name, value] of Object.entries(inputs)) fixture.componentRef.setInput(name, value);
    await settle(fixture);
    return fixture.nativeElement as HTMLElement;
  };
  const open = (): Job => structuredClone(strips.mustShip.data.jobs[0]);

  it('holds no Confirm and nothing in its place while a press of the screen is in flight', async () => {
    const host = await rowWith(open(), { busy: true });
    expect(host.querySelector('.side')).toBeNull();
    expect(host.querySelector('.action-line')).not.toBeNull();
  });

  it('stands the notice above the action line for a view that is not progress, and in the action line\'s place for progress', async () => {
    const view = { kind: 'progress', served: 'Removing 7 lots\u2026' } as const;
    const progress = await rowWith(open(), { press: view });
    expect(progress.querySelector('.action-line')).toBeNull();
    expect(words(one(progress, 'ocu-confirm-notice'))).toBe('Removing 7 lots\u2026');
    const refused = await rowWith(open(), { press: { kind: 'refused' } });
    expect(refused.querySelector('.action-line')).not.toBeNull();
    expect(refused.querySelector('ocu-confirm-notice')!.compareDocumentPosition(one(refused, '.action-line')) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('puts the confirmed pill, the Failed pill, nothing or Confirm in Confirm\'s place by the press and the state', async () => {
    const applied = { kind: 'applied', notice: { kind: 'refused' } } as const;
    expect(tones(await rowWith(open(), { press: applied }))).toContainEqual([strings['strip.pill.confirmed'], 'success']);
    expect(tones(await rowWith(open(), { press: { kind: 'failed' } }))).toContainEqual([strings['decision-list.pill.failed'], 'warning']);
    expect((await rowWith(open(), { press: { kind: 'no-answer' } })).querySelector('.side')).toBeNull();
    expect((await rowWith(open(), { press: { kind: 'refused' } })).querySelector('.side button')).not.toBeNull();
    const failedFirst = { ...open(), state: 'failed' as const, confirm: false };
    expect(tones(await rowWith(failedFirst, { press: applied }))).toContainEqual([strings['decision-list.pill.failed'], 'warning']);
  });

  it('ignores a press on its notice for opening and closing the rows, while a press on its title still opens them', async () => {
    const fixture = TestBed.createComponent(JobRowComponent);
    fixture.componentRef.setInput('job', open());
    fixture.componentRef.setInput('press', { kind: 'refused' });
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    one(host, 'ocu-confirm-notice').click();
    await settle(fixture);
    expect(linkOf(host).getAttribute('aria-expanded')).toBe('false');
    one(host, '.title').click();
    await settle(fixture);
    expect(linkOf(host).getAttribute('aria-expanded')).toBe('true');
  });
});
