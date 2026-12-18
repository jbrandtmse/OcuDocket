import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { ApiError } from '../../generated/api';
import { strings } from '../../generated/strings';
import { decisionLists, pressAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { area as countArea } from '../decision-count/area';
import { GUIDE_EVENT } from '../guide/events';
import { slotsOf } from '../shell/area';
import { ChangedFigures } from '../shell/changed-figures';
import { HOME_SLOTS } from '../shell/home.component';
import { Session } from '../shell/session';
import { area as listArea } from './area';
import { ApprovePress } from './approve-press';
import { HomeNotice } from './home-notice';
import { Opened, all, api, approveButtons, blocks, deferred, frame, guide, one, open, openAt, radios, served, settle, useDecisionDetailHooks, words } from './decision-detail.spec-setup';

// Tier 1 of Approve from the opened decision: the press, the answer and every state between, through the real ApprovePress, HomeNotice
// and ChangedFigures. The shared stubs and helpers are in decision-detail.spec-setup.ts. Under jsdom, which applies no component
// stylesheet; how it looks is the gallery's check in Chromium (web/components/decision-detail.spec.ts).

useDecisionDetailHooks();

// Approve: the press from the opened decision to its answer, through the real ApprovePress, HomeNotice and ChangedFigures with the
// stub ShellApi held at a gate, so that every state between the press and the answer can be read. A native dialog is not in jsdom,
// so its two methods are stood in for here; the dialog's own look and keys are the gallery's check in Chromium.

describe('Approve', () => {
  const presses = pressAnswers(readContract('decisions'));
  const lists = decisionLists(readContract('decisions'));
  const prototype = HTMLDialogElement.prototype as unknown as Record<string, unknown>;
  const keep = { showModal: prototype['showModal'], close: prototype['close'] };
  let releases: Array<ReturnType<typeof vi.fn>> = [];
  let scrolled: ReturnType<typeof vi.spyOn>;

  beforeEach(() => {
    releases = [];
    frame.pause.mockImplementation(() => {
      const release = vi.fn();
      releases.push(release);
      return release;
    });
    frame.features.set(['decisions', 'log']);
    prototype['showModal'] = function (this: HTMLDialogElement): void {
      this.setAttribute('open', '');
    };
    prototype['close'] = function (this: HTMLDialogElement): void {
      this.removeAttribute('open');
    };
    scrolled = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    api.listDecisions.mockImplementation(() => Promise.resolve(structuredClone(lists.oneDecision)));
    TestBed.overrideProvider(HOME_SLOTS, { useValue: [...slotsOf('decision-count', countArea), ...slotsOf('decisions', listArea)] });
  });

  afterEach(() => {
    prototype['showModal'] = keep.showModal;
    prototype['close'] = keep.close;
    vi.useRealTimers();
  });

  const settleAll = async (fixture: ComponentFixture<unknown>): Promise<void> => {
    for (let round = 0; round < 4; round += 1) await settle(fixture);
  };
  const dialogOf = (host: HTMLElement): HTMLDialogElement | null => host.querySelector('ocu-large-amount-step dialog');
  const selectOption = async (opened: Opened, id: string): Promise<void> => {
    one(opened.host, `input[type="radio"][value="${id}"]`).click();
    await settle(opened.fixture);
  };
  /** Presses the one Approve button there is, focused as a reader's press would leave it. */
  const pressApprove = async (opened: Opened): Promise<HTMLElement> => {
    const button = approveButtons(opened.host)[0];
    button.focus();
    button.click();
    await settle(opened.fixture);
    return button;
  };
  const agree = async (opened: Opened): Promise<void> => {
    one(dialogOf(opened.host) as HTMLElement, 'ocu-button-primary button').click();
    await settle(opened.fixture);
  };
  const gate = (): ReturnType<typeof deferred<{ data: unknown }>> => {
    const held = deferred<{ data: unknown }>();
    api.approveDecision.mockImplementation(() => held.promise);
    return held;
  };
  const answer = (name: 'applied' | 'recorded' | 'withMoved' | 'failed'): { data: unknown } => structuredClone(presses[name]);
  const failure = (...rest: [number, string | null]): ApiError => new ApiError(...rest);
  const noticeOf = (host: HTMLElement): HTMLElement | null => host.querySelector('ocu-approve-notice ocu-result-notice');
  const progressOf = (host: HTMLElement): string[] => all(host, 'ocu-option-block ocu-progress-line').map(words);

  describe('a press that asks first', () => {
    it('opens the step on the recommended option with its pill, name, amount, rule and the two buttons, and calls nothing', async () => {
      const opened = await open('open');
      await pressApprove(opened);
      const dialog = dialogOf(opened.host) as HTMLDialogElement;
      expect(dialog.hasAttribute('open')).toBe(true);
      expect(Array.from(dialog.children).map((child) => child.className.split(' ')[0])).toEqual(['pills', 'name', 'amount', 'rule', 'buttons']);
      expect(Array.from(dialog.children).slice(0, 4).map((child) => words(child))).toEqual([
        strings['decision-list.row.recommended'],
        served('open').data.options[0].name,
        '$343,457.50',
        strings['press.step.rule'],
      ]);
      expect(all(dialog, 'button').map(words)).toEqual([strings['press.step.back'], 'Agree to cancel 172 lines worth $343,457.50']);
      expect(api.approveDecision).not.toHaveBeenCalled();
      expect(frame.pressStarted).not.toHaveBeenCalled();
      expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approvePressed, expect.anything());
      expect(frame.pause).toHaveBeenCalledTimes(1);
      expect(releases[0]).not.toHaveBeenCalled();
    });

    it('goes back with "Go back": the step closes, the hold is let go, focus returns to Approve and nothing is sent or reported', async () => {
      const opened = await open('open');
      const approve = await pressApprove(opened);
      one(dialogOf(opened.host) as HTMLElement, 'ocu-button-secondary button').click();
      await settle(opened.fixture);
      expect(opened.host.querySelector('ocu-large-amount-step')).toBeNull();
      expect(releases[0]).toHaveBeenCalledTimes(1);
      expect(document.activeElement).toBe(approve);
      expect(api.approveDecision).not.toHaveBeenCalled();
      expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approvePressed, expect.anything());
      expect(frame.pressStarted).not.toHaveBeenCalled();
      expect(approveButtons(opened.host)).toHaveLength(1);
    });

    it('goes back with Escape the same way', async () => {
      const opened = await open('open');
      const approve = await pressApprove(opened);
      dialogOf(opened.host)?.dispatchEvent(new Event('cancel', { cancelable: true }));
      await settle(opened.fixture);
      expect(opened.host.querySelector('ocu-large-amount-step')).toBeNull();
      expect(releases[0]).toHaveBeenCalledTimes(1);
      expect(document.activeElement).toBe(approve);
      expect(api.approveDecision).not.toHaveBeenCalled();
    });

    it('holds the frame while the step is open and lets go when the view is left with the step still open, and the step is gone for good', async () => {
      const opened = await open('open');
      await pressApprove(opened);
      expect(frame.pause).toHaveBeenCalledTimes(1);
      await opened.router.navigateByUrl('/');
      await settleAll(opened.fixture);
      expect(releases[0]).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(ApprovePress).asking()).toBeNull();
      expect(TestBed.inject(ChangedFigures).epoch()).toBe(0);
    });

    it('closes with nothing sent when changes stop while it is open, and no block holds Approve', async () => {
      const opened = await open('open');
      await pressApprove(opened);
      expect(dialogOf(opened.host)).not.toBeNull();
      frame.changesStopped.set(true);
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('ocu-large-amount-step')).toBeNull();
      expect(releases[0]).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(ApprovePress).asking()).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(api.approveDecision).not.toHaveBeenCalled();
    });

    it('closes with nothing sent when the address names another decision while it is open', async () => {
      const opened = await open('open');
      await pressApprove(opened);
      await opened.router.navigateByUrl('/decisions/another__all');
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('ocu-large-amount-step')).toBeNull();
      expect(releases[0]).toHaveBeenCalledTimes(1);
      expect(TestBed.inject(ApprovePress).asking()).toBeNull();
      expect(api.approveDecision).not.toHaveBeenCalled();
    });

    it('gives focus back to Approve after "Go back" when the press itself left Approve unfocused, as a click does in Safari', async () => {
      const opened = await open('open');
      const approve = approveButtons(opened.host)[0];
      expect(document.activeElement).not.toBe(approve);
      approve.click();
      await settle(opened.fixture);
      one(dialogOf(opened.host) as HTMLElement, 'ocu-button-secondary button').click();
      await settle(opened.fixture);
      expect(document.activeElement).toBe(approve);
      expect(api.approveDecision).not.toHaveBeenCalled();
    });

    it('sends the press once, with the option and the amount shown, when the reader agrees, even on a second click', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      const button = one(dialogOf(opened.host) as HTMLElement, 'ocu-button-primary button');
      button.click();
      button.click();
      await settle(opened.fixture);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
      expect(api.approveDecision).toHaveBeenCalledWith('stop-buying__all', { optionId: 'cancel', amountShown: '343457.50' });
      expect(opened.host.querySelector('ocu-large-amount-step')).toBeNull();
      expect(releases[0]).toHaveBeenCalledTimes(1);
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
    });

    it('sends the amount shown as the value of the amount, never its text', async () => {
      const held = gate();
      const opened = await open('open');
      await selectOption(opened, 'defer');
      await pressApprove(opened);
      await agree(opened);
      const body = api.approveDecision.mock.calls[0][1] as { optionId: string; amountShown: string };
      expect(body).toEqual({ optionId: 'defer', amountShown: '343457.50' });
      expect(body.amountShown).not.toContain('$');
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
    });
  });

  describe('a press that asks first, with a settled decision opened from the log', () => {
    const settled = (): { data: { uid: string } } => served('settled');
    const asksFirst = (): string => served('open').data.options.find((option) => option.asksFirst)?.id ?? '';
    /** Opens the read-only view of a settled decision at `/log/decisions/<uid>` the way the log's entry does, and waits for what is under way. */
    const openLogged = async (uid: string): Promise<Opened> => {
      const harness = await RouterTestingHarness.create();
      const router = TestBed.inject(Router);
      await router.navigateByUrl(`/log/decisions/${uid}`);
      await settle(harness.fixture);
      return { fixture: harness.fixture, host: harness.fixture.nativeElement as HTMLElement, router };
    };
    const serveBoth = (): void => {
      api.getDecision.mockImplementation((uid: string) => Promise.resolve(structuredClone(uid === settled().data.uid ? served('settled') : served('open'))));
    };

    it('draws no step when the view is left for the settled copy with the step open: the copy is drawn, nothing is asked and nothing is sent', async () => {
      const opened = await open('open');
      serveBoth();
      await pressApprove(opened);
      expect(dialogOf(opened.host)).not.toBeNull();
      await opened.router.navigateByUrl(`/log/decisions/${settled().data.uid}`);
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('.approved-line')).not.toBeNull();
      expect(opened.host.querySelector('ocu-large-amount-step')).toBeNull();
      expect(TestBed.inject(ApprovePress).asking()).toBeNull();
      expect(api.approveDecision).not.toHaveBeenCalled();
    });

    it('draws no step on the settled copy even when the root press holds a step that no view opened (a state made by hand: the app has one outlet)', async () => {
      serveBoth();
      TestBed.inject(ApprovePress).approve(served('open').data, asksFirst());
      expect(TestBed.inject(ApprovePress).asking()).not.toBeNull();
      const opened = await openLogged(settled().data.uid);
      expect(opened.host.querySelector('.approved-line')).not.toBeNull();
      expect(opened.host.querySelector('ocu-large-amount-step')).toBeNull();
      expect(api.approveDecision).not.toHaveBeenCalled();
    });

    it('control for the case above: the same state on the open decision draws the step', async () => {
      serveBoth();
      TestBed.inject(ApprovePress).approve(served('open').data, asksFirst());
      expect(TestBed.inject(ApprovePress).asking()).not.toBeNull();
      const opened = await open('open');
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('ocu-large-amount-step')).not.toBeNull();
      expect(api.approveDecision).not.toHaveBeenCalled();
    });
  });

  describe('a press that does not ask', () => {
    it('is sent at once with no amount and shows its progress words where Approve was', async () => {
      const held = gate();
      const opened = await open('open');
      await selectOption(opened, 'keep');
      await pressApprove(opened);
      expect(dialogOf(opened.host)).toBeNull();
      expect(frame.pause).not.toHaveBeenCalled();
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
      expect(api.approveDecision).toHaveBeenCalledWith('stop-buying__all', { optionId: 'keep', amountShown: null });
      expect(progressOf(opened.host)).toEqual(['Recording your choice\u2026']);
      expect(approveButtons(opened.host)).toHaveLength(0);
      held.resolve(answer('recorded'));
      await settleAll(opened.fixture);
    });

    it('asks first by asksFirst alone: an option with an amount that does not ask first is sent at once with the amount shown', async () => {
      const held = gate();
      const notAsking = served('open');
      notAsking.data.options = notAsking.data.options.map((option) => (option.id === 'cancel' ? { ...option, asksFirst: false } : option));
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(notAsking)));
      const opened = await openAt(notAsking.data.uid, null);
      await pressApprove(opened);
      expect(dialogOf(opened.host)).toBeNull();
      expect(frame.pause).not.toHaveBeenCalled();
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
      expect(api.approveDecision).toHaveBeenCalledWith('stop-buying__all', { optionId: 'cancel', amountShown: '343457.50' });
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
    });
  });

  describe('while the call runs', () => {
    it('turns Approve into the served progress line in the pressed block, holds Approve nowhere, reports the press once and clears banner 2', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      expect(progressOf(opened.host)).toEqual(['Canceling 172 purchase order lines\u2026']);
      expect(blocks(opened.host)[0].contains(one(opened.host, 'ocu-progress-line'))).toBe(true);
      expect(approveButtons(opened.host)).toHaveLength(0);
      await selectOption(opened, 'defer');
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(progressOf(opened.host)).toHaveLength(1);
      expect(frame.pressStarted).toHaveBeenCalledTimes(1);
      expect(guide.report.mock.calls.filter(([event]) => event === GUIDE_EVENT.approvePressed)).toEqual([
        [GUIDE_EVENT.approvePressed, { uid: 'stop-buying__all', title: 'Stop buying parts that are already covered', option: 'cancel' }],
      ]);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
    });

    it('rewords the line once after ten seconds, to "Still working", and never again', async () => {
      const held = gate();
      const opened = await open('open');
      await selectOption(opened, 'keep');
      vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
      approveButtons(opened.host)[0].click();
      opened.fixture.detectChanges();
      const line = (): string => {
        opened.fixture.detectChanges();
        return progressOf(opened.host)[0];
      };
      expect(line()).toBe('Recording your choice\u2026');
      vi.advanceTimersByTime(9_999);
      expect(line()).toBe('Recording your choice\u2026');
      vi.advanceTimersByTime(1);
      expect(line()).toBe(strings['press.progress.later']);
      expect(strings['press.progress.later']).toBe('Still working. This can take up to a minute.');
      vi.advanceTimersByTime(120_000);
      expect(line()).toBe(strings['press.progress.later']);
      vi.useRealTimers();
      held.resolve(answer('recorded'));
      await settleAll(opened.fixture);
    });

    it('keeps the press when the reader goes back, and the answer applies on the home view with nothing sent again', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      one(opened.host, 'ocu-back-link a').click();
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/');
      expect(noticeOf(opened.host)).toBeNull();
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/');
      expect(words(one(opened.host, 'ocu-approve-notice'))).toContain(strings['press.notice.done']);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('keeps a press with no answer on its decision when the reader went back: home shows nothing, and the decision opened again shows the failure notice, with nothing sent again', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      one(opened.host, 'ocu-back-link a').click();
      await settleAll(opened.fixture);
      held.reject(failure(500, 'internal'));
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/');
      expect(opened.host.querySelector('ocu-approve-notice')).toBeNull();
      await opened.router.navigateByUrl('/decisions/stop-buying__all');
      await settleAll(opened.fixture);
      const notice = one(blocks(opened.host)[0], '.actions ocu-failure-notice');
      expect(words(notice)).toContain(strings['shell.failure.no-answer']);
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });
  });

  describe('an answer that took effect', () => {
    it('opens the home view at the top with the success notice above the count, and the count marked', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      api.listDecisions.mockClear();
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/');
      expect(scrolled).toHaveBeenCalledWith(0, 0);
      const notice = one(opened.host, 'ocu-approve-notice ocu-result-notice');
      expect(notice.getAttribute('data-tone')).toBe('success');
      expect(words(one(notice, '.lead'))).toBe(strings['press.notice.done']);
      expect(words(one(notice, '.sentence'))).toBe('You canceled 172 purchase order lines.');
      expect(words(one(notice, '.shown'))).toBe('Value on order for covered parts: $415,894.50 \u2192 $72,437.00.');
      expect(words(one(notice, '.spoken'))).toBe('Value on order for covered parts: from $415,894.50 to $72,437.00.');
      expect(one(notice, '.shown').getAttribute('aria-hidden')).toBe('true');
      expect(all(notice, '.sentence').map(words)).toEqual(['You canceled 172 purchase order lines.', '1 decision left.']);
      expect(one(notice, 'a').getAttribute('href')).toBe('#/log');
      expect(words(one(notice, 'a'))).toBe(strings['press.notice.log']);
      // The notice's words are the root's main region's; this harness has no root, and the notice stands in no live region.
      expect(notice.closest('[role="status"], [aria-live]')).toBeNull();
      const count = one(opened.host, 'ocu-decision-count');
      expect(opened.host.querySelector('ocu-approve-notice')?.compareDocumentPosition(one(count, '.count'))).toBe(Node.DOCUMENT_POSITION_FOLLOWING);
      expect(words(one(count, '.figure'))).toBe('1 decision');
      expect(one(count, '.figure').classList.contains('changed')).toBe(true);
      expect(words(one(count, 'ocu-status-pill'))).toBe(strings['kpis.tile.changed']);
      expect(api.listDecisions).toHaveBeenCalledTimes(1);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('reports approve-applied with the title and the first effect line', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      expect(guide.report.mock.calls.filter(([event]) => event === GUIDE_EVENT.approveApplied)).toEqual([
        [
          GUIDE_EVENT.approveApplied,
          {
            uid: 'stop-buying__all',
            title: 'Stop buying parts that are already covered',
            action: 'approve',
            leaveAsIs: false,
            sentence: presses.applied.data.sentence,
            figure: 'Value on order for covered parts',
            before: '$415,894.50',
            after: '$72,437.00',
          },
        ],
      ]);
    });

    it('shows no link to the decision log while the status does not list it', async () => {
      frame.features.set(['decisions']);
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      expect(noticeOf(opened.host)).not.toBeNull();
      expect(one(opened.host, 'ocu-approve-notice').querySelector('a')).toBeNull();
    });

    it('says "Recorded." for a choice that changes nothing, with the served sentence and no effect line', async () => {
      const held = gate();
      const opened = await open('open');
      await selectOption(opened, 'keep');
      await pressApprove(opened);
      held.resolve(answer('recorded'));
      await settleAll(opened.fixture);
      const notice = one(opened.host, 'ocu-approve-notice ocu-result-notice');
      expect(words(one(notice, '.lead'))).toBe(strings['press.notice.recorded']);
      expect(words(one(notice, '.sentence'))).toBe('You kept the 3-week rule. Nothing was changed.');
      expect(notice.querySelector('.shown, .spoken')).toBeNull();
      expect(guide.report).toHaveBeenCalledWith(GUIDE_EVENT.approveApplied, {
        uid: 'stop-buying__all',
        title: 'Stop buying parts that are already covered',
        action: 'approve',
        leaveAsIs: true,
        sentence: presses.recorded.data.sentence,
        figure: null,
        before: null,
        after: null,
      });
    });

    it('says "Done." for an option that is not leave-as-is, even when the answer states no effect line', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('recorded'));
      await settleAll(opened.fixture);
      expect(words(one(opened.host, 'ocu-approve-notice ocu-result-notice .lead'))).toBe(strings['press.notice.done']);
    });

    it('marks the moved KPI and the count in the record, and the notice goes with the next action and with a reset', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('withMoved'));
      await settleAll(opened.fixture);
      const record = TestBed.inject(ChangedFigures);
      expect([...record.kpis()]).toEqual(['OcuExpiredUnits']);
      expect(record.count()).toBe(true);
      expect(noticeOf(opened.host)).not.toBeNull();
      record.actionStarted();
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
    });

    it('takes the notice away on a reset, and marks nothing for the figure inside it', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      const set = (resetNumber: number): void => {
        TestBed.inject(Session).status.set({ asOf: '2026-12-11', asOfText: 'x', dataset: 'supplied', stateVersion: '1-0', data: { resetNumber } } as never);
        TestBed.tick();
      };
      set(1);
      expect(noticeOf(opened.host)).not.toBeNull();
      expect(opened.host.querySelector('ocu-decision-count ocu-status-pill')).not.toBeNull();
      expect(opened.host.querySelector('ocu-approve-notice .changed, ocu-approve-notice ocu-status-pill')).toBeNull();
      set(2);
      await settle(opened.fixture);
      expect(noticeOf(opened.host)).toBeNull();
      expect(TestBed.inject(ChangedFigures).count()).toBe(false);
    });
  });

  describe('a failed outcome', () => {
    it('leaves the failure notice where Approve was, with no pointer to the log, marks no count, and never gives Approve back', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('failed'));
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/decisions/stop-buying__all');
      const block = blocks(opened.host)[0];
      const notice = one(block, '.actions ocu-failure-notice');
      expect(words(notice)).toContain(strings['shell.failure.message']);
      expect(words(notice)).not.toContain(strings['shell.failure.no-answer']);
      expect(notice.querySelector('a')).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(0);
      await selectOption(opened, 'keep');
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(TestBed.inject(ChangedFigures).count()).toBe(false);
      expect(TestBed.inject(HomeNotice).notice()).toBeNull();
      expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approveApplied, expect.anything());
    });

    it('keeps its notice when the refetch turns the decision failed, and "Try again" reads the decision once and presses nothing', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('failed'));
      await settleAll(opened.fixture);
      const failed = served('failed');
      failed.data.uid = 'stop-buying__all';
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(failed)));
      frame.version.set('1-5');
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('.failed')).not.toBeNull();
      expect(radios(opened.host)).toHaveLength(0);
      expect(opened.host.querySelectorAll('ocu-failure-notice')).toHaveLength(1);
      expect(blocks(opened.host)[0].querySelector('.actions ocu-failure-notice')).not.toBeNull();
      const reads = api.getDecision.mock.calls.length;
      one(opened.host, 'ocu-failure-notice button').click();
      await settleAll(opened.fixture);
      expect(api.getDecision).toHaveBeenCalledTimes(reads + 1);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(0);
    });
  });

  describe('no answer', () => {
    // DW-683: a 2xx with an empty body reaches the press as `undefined` (or a JSON `null`), or as an envelope with no `data` object.
    const cases: Array<[string, () => Promise<never>]> = [
      ['a 500 internal', () => Promise.reject(failure(500, 'internal'))],
      ['a 503 with another code', () => Promise.reject(failure(503, 'internal'))],
      ['a 400', () => Promise.reject(failure(400, 'invalid-request'))],
      ['a refused connection', () => Promise.reject(new TypeError('Failed to fetch'))],
      ['an empty answer (undefined)', () => Promise.resolve(undefined as never)],
      ['an empty answer (null)', () => Promise.resolve(null as never)],
      ['an envelope without data', () => Promise.resolve({ asOf: '2026-12-11', stateVersion: '1-1' } as never)],
      ['an envelope with null data', () => Promise.resolve({ asOf: '2026-12-11', stateVersion: '1-1', data: null } as never)],
    ];

    for (const [name, answer] of cases) {
      it(`leaves the failure notice with the pointer to the decision log after ${name}, and "Try again" only reads the decision`, async () => {
        api.approveDecision.mockImplementation(answer);
        const opened = await open('open');
        await pressApprove(opened);
        await agree(opened);
        await settleAll(opened.fixture);
        expect(opened.router.url).toBe('/decisions/stop-buying__all');
        const notice = one(blocks(opened.host)[0], '.actions ocu-failure-notice');
        expect(words(notice)).toContain(strings['shell.failure.message']);
        expect(words(notice)).toContain(strings['shell.failure.no-answer']);
        expect(one(notice, 'a').getAttribute('href')).toBe('#/log');
        expect(words(one(notice, 'a'))).toBe(strings['shell.failure.open-log']);
        expect(approveButtons(opened.host)).toHaveLength(0);
        expect(progressOf(opened.host)).toEqual([]);
        expect(TestBed.inject(ChangedFigures).count()).toBe(false);
        expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approveApplied, expect.anything());
        const reads = api.getDecision.mock.calls.length;
        one(notice, 'button').click();
        await settleAll(opened.fixture);
        expect(api.getDecision).toHaveBeenCalledTimes(reads + 1);
        expect(api.approveDecision).toHaveBeenCalledTimes(1);
        expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
        expect(approveButtons(opened.host)).toHaveLength(1);
      });
    }

    it('shows no pointer to the decision log while the status does not list it', async () => {
      frame.features.set(['decisions']);
      api.approveDecision.mockImplementation(() => Promise.reject(failure(500, 'internal')));
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      await settleAll(opened.fixture);
      const notice = one(blocks(opened.host)[0], '.actions ocu-failure-notice');
      expect(words(notice)).toContain(strings['shell.failure.message']);
      expect(words(notice)).not.toContain(strings['shell.failure.no-answer']);
      expect(notice.querySelector('a')).toBeNull();
    });

    it('does not send again when the decision is read again and the failure notice is still there', async () => {
      api.approveDecision.mockImplementation(() => Promise.reject(failure(500, 'internal')));
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      await settleAll(opened.fixture);
      frame.version.set('1-9');
      await settleAll(opened.fixture);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(opened.host.querySelector('ocu-failure-notice')).not.toBeNull();
    });
  });

  describe('no outcome', () => {
    // A 503 `no-outcome`: its command was not sent, or had not finished, when the press deadline passed. It may still be applied (DW-757), so the
    // screen says the outcome is not known yet, offers the press again, and shows the true result once the decision reads settled.
    const pressed = async (): Promise<Opened> => {
      api.approveDecision.mockImplementation(() => Promise.reject(failure(503, 'no-outcome')));
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      await settleAll(opened.fixture);
      return opened;
    };
    const blockNotice = (opened: Opened): HTMLElement => one(blocks(opened.host)[0], '.actions ocu-result-notice');

    it('stays on the decision and shows the warning notice with the decision log sentence and link, no failure notice and Approve again', async () => {
      const opened = await pressed();
      expect(opened.router.url).toBe('/decisions/stop-buying__all');
      const notice = blockNotice(opened);
      expect(notice.getAttribute('data-tone')).toBe('warning');
      expect(all(notice, 'p.sentence').map(words)).toEqual([strings['press.notice.no-outcome'], strings['shell.failure.no-answer']]);
      expect(one(notice, 'a').getAttribute('href')).toBe('#/log');
      expect(words(one(notice, 'a'))).toBe(strings['shell.failure.open-log']);
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(opened.host)).not.toContain(strings['shell.failure.message']);
      expect(approveButtons(opened.host)).toHaveLength(1);
      expect(progressOf(opened.host)).toEqual([]);
      expect(TestBed.inject(ChangedFigures).count()).toBe(false);
      expect(TestBed.inject(HomeNotice).notice()).toBeNull();
      expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approveApplied, expect.anything());
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('shows the notice with no log sentence and no link while the status does not list the log', async () => {
      frame.features.set(['decisions']);
      const opened = await pressed();
      const notice = blockNotice(opened);
      expect(all(notice, 'p.sentence').map(words)).toEqual([strings['press.notice.no-outcome']]);
      expect(words(notice)).not.toContain(strings['shell.failure.no-answer']);
      expect(notice.querySelector('a')).toBeNull();
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(1);
    });

    it('shows the approved line and the Chosen pill with the notice gone when the refetch reads the decision settled', async () => {
      const opened = await pressed();
      // The decision as it reads once the press applied: the opened decision with the settled example's approval fields, on the option pressed.
      const settled = structuredClone({ ...served('open').data, ...served('settled').data, uid: 'stop-buying__all', options: served('open').data.options, chosenOption: 'cancel' });
      api.getDecision.mockImplementation(() => Promise.resolve({ data: structuredClone(settled) }));
      frame.version.set('1-5');
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('.approved-line')).not.toBeNull();
      expect(opened.host.querySelector('ocu-result-notice')).toBeNull();
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(opened.host)).not.toContain(strings['press.notice.no-outcome']);
      expect(words(opened.host)).toContain(strings['decision-detail.option.chosen']);
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(radios(opened.host)).toHaveLength(0);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('shows the Failed pill and the served failure sentence with the notice gone when the refetch reads the decision failed', async () => {
      const opened = await pressed();
      const failed = served('failed');
      failed.data.uid = 'stop-buying__all';
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(failed)));
      frame.version.set('1-5');
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('.failed')).not.toBeNull();
      expect(words(one(opened.host, '.failed .failure'))).toBe((failed.data as unknown as { failure: string }).failure);
      expect(words(one(opened.host, '.failed'))).toContain(strings['decision-list.pill.failed']);
      expect(opened.host.querySelector('ocu-result-notice')).toBeNull();
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(opened.host)).not.toContain(strings['press.notice.no-outcome']);
      expect(approveButtons(opened.host)).toHaveLength(0);
    });

    it('keeps the notice and offers Approve when the refetch still reads the decision open', async () => {
      const opened = await pressed();
      const reads = api.getDecision.mock.calls.length;
      frame.version.set('1-5');
      await settleAll(opened.fixture);
      expect(api.getDecision.mock.calls.length).toBeGreaterThan(reads);
      expect(words(blockNotice(opened))).toContain(strings['press.notice.no-outcome']);
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(1);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('sends once more when Approve is pressed under the notice: the progress line replaces the notice', async () => {
      const opened = await pressed();
      const held = gate();
      await pressApprove(opened);
      await agree(opened);
      await settleAll(opened.fixture);
      expect(api.approveDecision).toHaveBeenCalledTimes(2);
      expect(opened.host.querySelector('ocu-result-notice')).toBeNull();
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(progressOf(opened.host)).toHaveLength(1);
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/');
      expect(api.approveDecision).toHaveBeenCalledTimes(2);
    });

    it('keeps the notice on its decision when the reader went back, and the decision opened again shows it with Approve', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      one(opened.host, 'ocu-back-link a').click();
      await settleAll(opened.fixture);
      held.reject(failure(503, 'no-outcome'));
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/');
      expect(opened.host.querySelector('ocu-approve-notice')).toBeNull();
      await opened.router.navigateByUrl('/decisions/stop-buying__all');
      await settleAll(opened.fixture);
      expect(words(blockNotice(opened))).toContain(strings['press.notice.no-outcome']);
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(1);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('selects the pressed option when the decision is opened again, so that Approve stands in the block that holds the notice', async () => {
      const held = gate();
      const opened = await open('open');
      await selectOption(opened, 'keep');
      await pressApprove(opened);
      one(opened.host, 'ocu-back-link a').click();
      await settleAll(opened.fixture);
      held.reject(failure(503, 'no-outcome'));
      await settleAll(opened.fixture);
      await opened.router.navigateByUrl('/decisions/stop-buying__all');
      await settleAll(opened.fixture);
      const block = blocks(opened.host).find((candidate) => candidate.querySelector('input[type="radio"][value="keep"]') !== null) as HTMLElement;
      expect((one(block, 'input[type="radio"]') as HTMLInputElement).checked).toBe(true);
      expect(words(one(block, '.actions ocu-result-notice'))).toContain(strings['press.notice.no-outcome']);
      expect(block.querySelectorAll('ocu-button-primary button')).toHaveLength(1);
      expect(approveButtons(opened.host)).toHaveLength(1);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });
  });

  describe('a refused press', () => {
    for (const [name, error] of [
      ['409 not-open', () => failure(409, 'not-open')],
      ['404 not-found', () => failure(404, 'not-found')],
    ] as const) {
      it(`opens the home view at the top with the warning, the list loaded again and nothing marked, for a ${name}`, async () => {
        api.approveDecision.mockImplementation(() => Promise.reject(error()));
        const opened = await open('open');
        await pressApprove(opened);
        api.listDecisions.mockClear();
        await agree(opened);
        await settleAll(opened.fixture);
        expect(opened.router.url).toBe('/');
        expect(scrolled).toHaveBeenCalledWith(0, 0);
        const notice = one(opened.host, 'ocu-approve-notice ocu-result-notice');
        expect(notice.getAttribute('data-tone')).toBe('warning');
        expect(words(notice)).toBe(strings['common.error.not-open']);
        expect(words(notice)).toBe(presses.refused.message);
        expect(api.listDecisions).toHaveBeenCalledTimes(1);
        const record = TestBed.inject(ChangedFigures);
        expect([...record.kpis()]).toEqual([]);
        expect(record.count()).toBe(false);
        expect(opened.host.querySelector('ocu-decision-count .changed, ocu-decision-count ocu-status-pill')).toBeNull();
        expect(api.approveDecision).toHaveBeenCalledTimes(1);
        expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approveApplied, expect.anything());
      });
    }
  });

  describe('a press while the instance is not ready', () => {
    it('opens the home view at the top with the warning that reads the not-ready message, the list loaded again and nothing marked', async () => {
      api.approveDecision.mockImplementation(() => Promise.reject(failure(409, 'not-ready')));
      const opened = await open('open');
      await pressApprove(opened);
      api.listDecisions.mockClear();
      await agree(opened);
      await settleAll(opened.fixture);
      expect(opened.router.url).toBe('/');
      expect(scrolled).toHaveBeenCalledWith(0, 0);
      const notice = one(opened.host, 'ocu-approve-notice ocu-result-notice');
      expect(notice.getAttribute('data-tone')).toBe('warning');
      expect(words(notice)).toBe(strings['common.error.not-ready']);
      expect(words(notice)).toBe(presses.notReady.message);
      expect(words(notice)).not.toBe(strings['common.error.not-open']);
      expect(api.listDecisions).toHaveBeenCalledTimes(1);
      const record = TestBed.inject(ChangedFigures);
      expect([...record.kpis()]).toEqual([]);
      expect(record.count()).toBe(false);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
      expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approveApplied, expect.anything());
    });
  });

  describe('a press while changes are stopped', () => {
    it('shows no notice and refreshes the frame; with the banner up no block holds Approve and nothing stands in its place', async () => {
      api.approveDecision.mockImplementation(() => Promise.reject(failure(409, 'changes-stopped')));
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      await settleAll(opened.fixture);
      frame.changesStopped.set(true);
      await settle(opened.fixture);
      expect(frame.refresh).toHaveBeenCalledTimes(1);
      expect(opened.router.url).toBe('/decisions/stop-buying__all');
      expect(TestBed.inject(HomeNotice).notice()).toBeNull();
      expect(opened.host.querySelector('ocu-result-notice, ocu-failure-notice, ocu-progress-line')).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(opened.host.querySelector('.actions')).toBeNull();
      expect(radios(opened.host)).toHaveLength(3);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });
  });

  describe('a second press', () => {
    it('is not offered while the first is in flight', async () => {
      const held = gate();
      const opened = await open('open');
      await selectOption(opened, 'keep');
      await pressApprove(opened);
      expect(approveButtons(opened.host)).toHaveLength(0);
      held.resolve(answer('recorded'));
      await settleAll(opened.fixture);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('takes the failure notice of a press with no answer away when the next action starts, and offers Approve again', async () => {
      api.approveDecision.mockImplementation(() => Promise.reject(failure(500, 'internal')));
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('ocu-failure-notice')).not.toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(0);
      TestBed.inject(ChangedFigures).actionStarted();
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('ocu-failure-notice')).toBeNull();
      expect(approveButtons(opened.host)).toHaveLength(1);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('drops an answer that arrives after a reset: no notice, no mark, no guide event and no move home', async () => {
      const held = gate();
      const session = TestBed.inject(Session);
      const reset = (resetNumber: number): void => {
        session.status.set({ asOf: '2026-12-11', asOfText: 'x', dataset: 'supplied', stateVersion: '1-0', data: { resetNumber } } as never);
        TestBed.tick();
      };
      TestBed.inject(ChangedFigures);
      reset(1);
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      reset(2);
      held.resolve(answer('withMoved'));
      await settleAll(opened.fixture);
      expect(TestBed.inject(HomeNotice).notice()).toBeNull();
      expect(TestBed.inject(ChangedFigures).count()).toBe(false);
      expect([...TestBed.inject(ChangedFigures).kpis()]).toEqual([]);
      expect(opened.router.url).toBe('/decisions/stop-buying__all');
      expect(guide.report).not.toHaveBeenCalledWith(GUIDE_EVENT.approveApplied, expect.anything());
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });
  });

  describe('the result on the home view (QA)', () => {
    const homeCount = (host: HTMLElement): string => words(one(host, 'ocu-decision-count h1'));
    const countPill = (host: HTMLElement): Element | null => host.querySelector('ocu-decision-count ocu-status-pill');
    const appliedHome = async (name: 'applied' | 'withMoved' = 'applied'): Promise<Opened> => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer(name));
      await settleAll(opened.fixture);
      return opened;
    };

    it('takes no focus for the notice: it is a polite status region with nothing to focus, and focus is not inside it', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      const notice = one(opened.host, 'ocu-approve-notice ocu-result-notice');
      expect(notice.closest('[role="status"], [aria-live]')).toBeNull();
      expect(notice.matches('[tabindex]') || notice.querySelector('[tabindex]') !== null).toBe(false);
      expect(notice.contains(document.activeElement)).toBe(false);
      expect(document.activeElement).not.toBe(opened.host.querySelector('ocu-approve-notice'));
    });

    it('shows the notice above the count slot while the list is still loading, and after the list fails to load', async () => {
      const list = deferred<unknown>();
      api.listDecisions.mockImplementation(() => list.promise);
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      held.resolve(answer('applied'));
      // The list holds the application unstable until it answers, so this waits by turns rather than for stability.
      for (let round = 0; round < 6; round += 1) {
        await new Promise((done) => setTimeout(done, 0));
        opened.fixture.detectChanges();
      }
      expect(opened.router.url).toBe('/');
      expect(opened.host.querySelector('ocu-decision-count h1')).toBeNull();
      expect(noticeOf(opened.host)).not.toBeNull();
      list.reject(failure(500, 'internal'));
      await settleAll(opened.fixture);
      expect(opened.host.querySelector('ocu-decision-count h1')).toBeNull();
      expect(noticeOf(opened.host)).not.toBeNull();
    });

    it('keeps the notice and the mark while the list loads again for a version move, and the count changes in place', async () => {
      const opened = await appliedHome();
      expect(homeCount(opened.host)).toBe('1 decision');
      api.listDecisions.mockClear();
      api.listDecisions.mockImplementation(() => Promise.resolve(structuredClone(lists.mustShip)));
      frame.version.set('1-1');
      await settleAll(opened.fixture);
      expect(api.listDecisions).toHaveBeenCalledTimes(1);
      expect(opened.router.url).toBe('/');
      expect(homeCount(opened.host)).toBe('2 decisions');
      expect(words(one(opened.host, 'ocu-approve-notice ocu-result-notice .lead'))).toBe(strings['press.notice.done']);
      expect(one(opened.host, 'ocu-decision-count h1').classList.contains('changed')).toBe(true);
      expect(countPill(opened.host)).not.toBeNull();
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });

    it('marks nothing when the count changes for a version move that no press of this screen made', async () => {
      const opened = await open('open');
      await opened.router.navigateByUrl('/');
      await settleAll(opened.fixture);
      expect(homeCount(opened.host)).toBe('1 decision');
      api.listDecisions.mockImplementation(() => Promise.resolve(structuredClone(lists.mustShip)));
      frame.version.set('1-1');
      await settleAll(opened.fixture);
      expect(homeCount(opened.host)).toBe('2 decisions');
      expect(one(opened.host, 'ocu-decision-count h1').classList.contains('changed')).toBe(false);
      expect(countPill(opened.host)).toBeNull();
      expect(opened.host.querySelector('ocu-approve-notice')).toBeNull();
      const record = TestBed.inject(ChangedFigures);
      expect(record.count()).toBe(false);
      expect([...record.kpis()]).toEqual([]);
      expect(api.approveDecision).not.toHaveBeenCalled();
    });

    it('keeps the Changed pill on the count until the next action and ten seconds, whichever is later, and then draws it plain', async () => {
      const opened = await appliedHome('withMoved');
      const record = TestBed.inject(ChangedFigures);
      vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'Date'], now: Date.now() });
      const draw = (): void => {
        TestBed.tick();
        opened.fixture.detectChanges();
      };
      draw();
      expect(countPill(opened.host)).not.toBeNull();
      vi.advanceTimersByTime(3_000);
      record.actionStarted();
      draw();
      expect(opened.host.querySelector('ocu-approve-notice')).toBeNull();
      expect(countPill(opened.host)).not.toBeNull();
      expect(one(opened.host, 'ocu-decision-count h1').classList.contains('changed')).toBe(true);
      vi.advanceTimersByTime(6_000);
      draw();
      expect(countPill(opened.host)).not.toBeNull();
      expect([...record.kpis()]).toEqual(['OcuExpiredUnits']);
      vi.advanceTimersByTime(1_000);
      draw();
      expect(countPill(opened.host)).toBeNull();
      expect(one(opened.host, 'ocu-decision-count h1').classList.contains('changed')).toBe(false);
      expect([...record.kpis()]).toEqual([]);
    });

    it('offers Approve nowhere while a press is in flight, on another decision as well, and again once the answer is in', async () => {
      const held = gate();
      const opened = await open('open');
      await pressApprove(opened);
      await agree(opened);
      const other = served('open');
      other.data.uid = 'short-today__candy-canes';
      other.data.title = 'Candy canes are short today';
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(other)));
      await opened.router.navigateByUrl('/decisions/short-today__candy-canes');
      await settleAll(opened.fixture);
      expect(words(one(opened.host, 'ocu-decision-view h1'))).toBe('Candy canes are short today');
      expect(radios(opened.host)).toHaveLength(3);
      expect(approveButtons(opened.host)).toHaveLength(0);
      expect(opened.host.querySelector('ocu-progress-line')).toBeNull();
      held.resolve(answer('applied'));
      await settleAll(opened.fixture);
      await opened.router.navigateByUrl('/decisions/short-today__candy-canes');
      await settleAll(opened.fixture);
      expect(approveButtons(opened.host)).toHaveLength(1);
      expect(api.approveDecision).toHaveBeenCalledTimes(1);
    });
  });
});
