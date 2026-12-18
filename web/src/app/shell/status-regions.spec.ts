import { Component, WritableSignal, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { Decision, DecisionList, Job } from '../../generated/api';
import { strings } from '../../generated/strings';
import { decisionAnswers, readContract, stripAnswers } from '../../../tools/contract-examples.mjs';
import { DecisionCountComponent } from '../decision-count/decision-count.component';
import { DecisionListAnswer } from '../decisions/decision-list-answer';
import { noticeWords } from '../decisions/approve-notice.component';
import { HomeNotice, HomeNoticeValue } from '../decisions/home-notice';
import { OptionBlockComponent, PressView } from '../decisions/option-block.component';
import { Guide } from '../guide/guide-state';
import { JobRowComponent } from '../strip/job-row.component';
import { ConfirmView } from '../strip/confirm-press';
import { ChangedFigures } from './changed-figures';
import { routes } from './app.routes';
import { Frame } from './frame';
import { InPlaceComponent } from './in-place.component';
import { NEXT_STEP_UID } from './next-step';
import { HOME_SLOTS } from './home.component';
import { RootComponent, bannerWords } from './root.component';
import { Session } from './session';
import { ShellApi } from './shell-api';
import { SignInComponent } from './sign-in.component';
import { StatusComponent } from './status.component';

// DW-371: every `role=status` host is in the page from the first render and only its content changes, and no status stands in
// another. Each case reads the region nodes, lets a progress line and then a notice come and go, and reads them again: they are the
// same nodes, in the same order. The regions are `ocu-status` elements. The in-place region is also the first child of its `.region`
// from the first render, through the content and a reload that fails (DW-476).

const regionsOf = (root: ParentNode): Element[] => Array.from(root.querySelectorAll('[role="status"]'));

function expectSame(before: Element[], after: Element[]): void {
  expect(before.length).toBeGreaterThan(0);
  expect(after.length).toBe(before.length);
  after.forEach((node, index) => expect(node).toBe(before[index]));
}

const liveOf = (root: ParentNode): Element[] => Array.from(root.querySelectorAll('[role="status"], [aria-live]'));

const normalized = (text: string | null | undefined): string => (text ?? '').replace(/\s+/g, ' ').trim();

/** The text of a visible notice or banner without its hidden parts, links and buttons, whitespace normalized. */
function visibleWords(node: Element): string {
  const copy = node.cloneNode(true) as Element;
  copy.querySelectorAll('[aria-hidden="true"], a, button, ocu-icon').forEach((part) => part.remove());
  return normalized(copy.textContent);
}

function expectNoNesting(root: ParentNode): void {
  for (const region of regionsOf(root)) expect(region.querySelector('[role="status"]')).toBeNull();
}

describe('ocu-status', () => {
  @Component({
    imports: [StatusComponent],
    template: `<ocu-status id="outer"><p>one</p><ocu-status id="inner"><p>two</p></ocu-status></ocu-status><ocu-status id="alone"></ocu-status>`,
  })
  class Host {}

  it('is a polite status host that holds its content, and a region inside another is only a wrapper with no role', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const root = fixture.nativeElement as HTMLElement;
    const outer = root.querySelector('#outer') as HTMLElement;
    const inner = root.querySelector('#inner') as HTMLElement;
    const alone = root.querySelector('#alone') as HTMLElement;
    expect([outer.getAttribute('role'), outer.getAttribute('aria-live')]).toEqual(['status', 'polite']);
    expect([alone.getAttribute('role'), alone.getAttribute('aria-live')]).toEqual(['status', 'polite']);
    expect([inner.hasAttribute('role'), inner.hasAttribute('aria-live')]).toEqual([false, false]);
    expect(inner.textContent).toBe('two');
    expect(regionsOf(root)).toEqual([outer, alone]);
  });

  @Component({
    imports: [StatusComponent],
    template: `<ocu-status id="quiet" [quiet]="true"><p>one</p><ocu-status id="inside"><p>two</p></ocu-status></ocu-status><ocu-status id="plain"></ocu-status>`,
  })
  class QuietHost {}

  it('is only a wrapper when quiet, and so is a region inside it, while a plain sibling stays a polite status', async () => {
    const fixture = TestBed.createComponent(QuietHost);
    await fixture.whenStable();
    const root = fixture.nativeElement as HTMLElement;
    const quiet = root.querySelector('#quiet') as HTMLElement;
    const inside = root.querySelector('#inside') as HTMLElement;
    const plain = root.querySelector('#plain') as HTMLElement;
    expect([quiet.hasAttribute('role'), quiet.hasAttribute('aria-live')]).toEqual([false, false]);
    expect([inside.hasAttribute('role'), inside.hasAttribute('aria-live')]).toEqual([false, false]);
    expect([plain.getAttribute('role'), plain.getAttribute('aria-live')]).toEqual(['status', 'polite']);
    expect(regionsOf(root)).toEqual([plain]);
  });
});

describe('the decision count', () => {
  const applied: HomeNoticeValue = {
    kind: 'applied',
    lead: 'done',
    sentence: 'Done it.',
    effect: [{ name: 'Shippable stock', before: { text: '5 units', value: '5' }, after: { text: '3 units', value: '3' } }],
    remaining: '2 decisions are left.',
  };

  function count(features: readonly string[] = []): { fixture: ComponentFixture<DecisionCountComponent>; host: HTMLElement } {
    TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), { provide: Session, useValue: { status: signal(null), signedIn: signal(true) } }, { provide: Frame, useValue: { features: signal<readonly string[]>(features) } }] });
    TestBed.inject(DecisionListAnswer);
    const fixture = TestBed.createComponent(DecisionCountComponent);
    return { fixture, host: fixture.nativeElement as HTMLElement };
  }

  it('holds one quiet status host, the same node before a notice, with one and after the next action takes it away, and nothing in the slot is a live region', async () => {
    const { fixture, host } = count();
    await fixture.whenStable();
    expect(host.hasAttribute('role') || host.hasAttribute('aria-live')).toBe(false);
    const status = host.querySelector('ocu-status') as HTMLElement;
    expect(status).not.toBeNull();
    expect(host.querySelectorAll('ocu-status')).toHaveLength(1);
    expect(liveOf(host)).toHaveLength(0);
    expect(status.children).toHaveLength(0);
    TestBed.inject(HomeNotice).set(applied);
    fixture.detectChanges();
    expect(host.querySelector('ocu-approve-notice ocu-result-notice')?.closest('ocu-status')).toBe(status);
    expect(host.querySelector('ocu-status')).toBe(status);
    expect(liveOf(host)).toHaveLength(0);
    // The count itself stands outside the host, so a new count is not read out.
    const list: DecisionList = { count: { text: '2 decisions', value: '2' }, groups: [], noneLeft: null };
    TestBed.inject(DecisionListAnswer).current.set({ state: signal('ready' as const), value: signal(list), reload: () => Promise.resolve() });
    fixture.detectChanges();
    expect(host.querySelector('.count h1')?.textContent).toBe('2 decisions');
    expect(host.querySelector('.count')?.closest('ocu-status')).toBeNull();
    expect(host.querySelector('ocu-status')).toBe(status);
    expect(liveOf(host)).toHaveLength(0);
    TestBed.inject(ChangedFigures).actionStarted();
    fixture.detectChanges();
    expect(host.querySelector('ocu-approve-notice')).toBeNull();
    expect(host.querySelector('ocu-status')).toBe(status);
    expect(liveOf(host)).toHaveLength(0);
  });

  it('gives the twin the visible notice\'s words without its hidden lines and links: the lead, the sentence, the spoken effect lines and the remaining count for an applied notice, and the refusal message for a refused one', async () => {
    const { fixture, host } = count(['log']);
    await fixture.whenStable();
    const recorded: HomeNoticeValue = { ...applied, lead: 'recorded', packList: 'entry-1' };
    for (const [notice, links] of [[applied, 1], [recorded, 2], [{ kind: 'refused' } as const, 0]] as const) {
      TestBed.inject(HomeNotice).set(notice);
      fixture.detectChanges();
      const shown = host.querySelector('ocu-approve-notice') as Element;
      expect(shown.querySelectorAll('a')).toHaveLength(links);
      expect(visibleWords(shown)).toBe(noticeWords(notice));
      expect(noticeWords(notice)).not.toBe('');
    }
    expect(noticeWords(recorded)).toContain(strings['press.notice.recorded']);
    expect(noticeWords(applied)).toContain('Shippable stock');
    expect(noticeWords(applied)).toContain('2 decisions are left.');
  });
});

describe('an option block of the opened decision', () => {
  const decision: Decision = decisionAnswers(readContract('decisions')).open.data;
  const option = decision.options[0];

  it('keeps its status nodes through the progress line, the failure notice, the no-answer-yet notice and a reset', async () => {
    TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: { features: signal<readonly string[]>(['log']) } }] });
    const fixture: ComponentFixture<OptionBlockComponent> = TestBed.createComponent(OptionBlockComponent);
    fixture.componentRef.setInput('option', option);
    fixture.componentRef.setInput('group', 'regions');
    fixture.componentRef.setInput('selected', true);
    fixture.componentRef.setInput('approvable', true);
    fixture.detectChanges();
    const root = fixture.nativeElement as HTMLElement;
    const before = regionsOf(root);
    const views: (PressView | null)[] = [{ kind: 'progress', served: 'Working' }, { kind: 'failed' }, { kind: 'no-answer' }, { kind: 'no-answer-yet' }, { kind: 'no-outcome' }, null];
    expect(before).toHaveLength(2);
    for (const view of views) {
      fixture.componentRef.setInput('press', view);
      fixture.detectChanges();
      // The block's own region stays; Approve's region goes with Approve while the failure notices stand in its place.
      expect(regionsOf(root)[0]).toBe(before[0]);
      expectNoNesting(root);
    }
    // Approve's own region is the same node before its progress line, while it stands and after it goes.
    fixture.componentRef.setInput('press', null);
    fixture.detectChanges();
    const approve = regionsOf(root);
    expect(approve).toHaveLength(2);
    for (const view of [{ kind: 'progress', served: 'Working' } as const, null]) {
      fixture.componentRef.setInput('press', view);
      fixture.detectChanges();
      expectSame(approve, regionsOf(root));
    }
    fixture.componentRef.setInput('press', { kind: 'progress', served: 'Working' });
    fixture.detectChanges();
    const line = root.querySelector('ocu-progress-line');
    expect(line).not.toBeNull();
    expect(line?.closest('[role="status"]')).not.toBeNull();
  });
});

describe('a job row of the strip', () => {
  const job: Job = (stripAnswers(readContract('strip')).noAsk.data.jobs as Job[])[0];

  it('keeps its status nodes through the progress line, the notices and a reset', async () => {
    TestBed.configureTestingModule({
      providers: [
        provideRouter([], withHashLocation()),
        { provide: Frame, useValue: { features: signal<readonly string[]>(['log']), guideOn: signal(false), changesStopped: signal(false), version: signal(null), pause: () => () => undefined } },
        { provide: Guide, useValue: { report: vi.fn() } },
        { provide: ShellApi, useValue: {} },
        { provide: NEXT_STEP_UID, useValue: signal<string | null>(null) },
      ],
    });
    const fixture = TestBed.createComponent(JobRowComponent);
    fixture.componentRef.setInput('job', job);
    fixture.detectChanges();
    const root = fixture.nativeElement as HTMLElement;
    const before = regionsOf(root);
    const notice = { kind: 'applied', lead: 'done', sentence: 'Done.', effect: [], remaining: '' } as const;
    const views: (ConfirmView | null)[] = [
      { kind: 'progress', served: 'Working' },
      { kind: 'applied', notice },
      { kind: 'refused' },
      { kind: 'failed' },
      { kind: 'no-answer' },
      { kind: 'no-answer-yet' },
      { kind: 'no-outcome' },
      null,
    ];
    for (const view of views) {
      fixture.componentRef.setInput('press', view);
      fixture.detectChanges();
      // The row's own region stays; Confirm's region goes with Confirm while a press stands that claims no outcome.
      expect(regionsOf(root)[0]).toBe(before[0]);
      expectNoNesting(root);
    }
  });
});

describe('the root and the sign-in', () => {
  const pair = { access_token: 'A1', refresh_token: 'R1', sub: 'sam', iat: 1, exp: 2 };
  const envelope = { asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'd', stateVersion: '1-0', data: { features: [] } };
  let statusUp = false;
  let loginAnswer = 401;
  let statusData: Record<string, unknown> = { features: [] };
  let signInGate: Promise<void> | null = null;
  let signInFile: Record<string, unknown> = { demo: false };
  let loginUnreachable = false;

  beforeEach(() => {
    sessionStorage.clear();
    statusUp = false;
    loginAnswer = 401;
    statusData = { features: [] };
    signInGate = null;
    signInFile = { demo: false };
    loginUnreachable = false;
    vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    vi.stubGlobal('fetch', async (url: string) => {
      const path = new URL(url, 'http://localhost').pathname;
      if (path.endsWith('/sign-in.json')) {
        await signInGate;
        return new Response(JSON.stringify(signInFile), { status: 200 });
      }
      if (path.endsWith('/status')) return statusUp ? new Response(JSON.stringify({ ...envelope, data: statusData }), { status: 200 }) : new Response('', { status: 503 });
      if (path.endsWith('/login') && loginUnreachable) throw new TypeError('network');
      if (path.endsWith('/login')) return loginAnswer === 200 ? new Response(JSON.stringify(pair), { status: 200 }) : new Response('', { status: 401 });
      throw new TypeError('network');
    });
    TestBed.configureTestingModule({ providers: [provideRouter(routes, withHashLocation()), { provide: HOME_SLOTS, useValue: [] }] });
  });

  afterEach(() => {
    TestBed.inject(Frame).stop();
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('keeps the root\'s status nodes from the first load through the failure notice, the answer, and a read that gets no answer', async () => {
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    const root = fixture.nativeElement as HTMLElement;
    fixture.detectChanges();
    expect(root.querySelector('main ocu-progress-line')).not.toBeNull();
    const before = regionsOf(root);
    expect(before.length).toBe(2);
    await TestBed.inject(Router).navigateByUrl('/');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('main ocu-failure-notice')).not.toBeNull();
    });
    expect(root.querySelector('main ocu-progress-line')).toBeNull();
    expectSame(before, regionsOf(root));
    statusUp = true;
    (root.querySelector('main ocu-failure-notice button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-home')).not.toBeNull();
    });
    expectSame(before, regionsOf(root));
    (TestBed.inject(Frame) as unknown as { failures: WritableSignal<number> }).failures.set(2);
    fixture.detectChanges();
    expect(root.querySelector('.notice ocu-failure-notice')).not.toBeNull();
    expectSame(before, regionsOf(root));
    expectNoNesting(root);
  });

  it('keeps the sign-in\'s status node when a refusal puts its notice above the button, and speaks the refusal in that node', async () => {
    const fixture = TestBed.createComponent(SignInComponent);
    const root = fixture.nativeElement as HTMLElement;
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('form')).not.toBeNull();
    });
    const before = regionsOf(root);
    const first = root.querySelector('.panel > ocu-status') as Element;
    expect(before[0]).toBe(first);
    (root.querySelector('#ocu-sign-in-name') as HTMLInputElement).value = 'sam';
    (root.querySelector('#ocu-sign-in-password') as HTMLInputElement).value = 'wrong';
    (root.querySelector('ocu-button-primary button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-result-notice')).not.toBeNull();
    });
    const shown = root.querySelector('ocu-result-notice') as Element;
    expect(shown.closest('[role="status"], [aria-live]')).toBeNull();
    expectSame(before, regionsOf(root));
    expect(first.querySelector('.spoken')?.textContent).toBe(strings['shell.sign-in.refused']);
    expect(normalized(first.textContent)).toBe(visibleWords(shown));
    expect(liveOf(root).filter((region) => (region.textContent ?? '').includes(strings['shell.sign-in.refused']))).toEqual([first]);
    expectNoNesting(root);
  });

  it.each([
    ['signed-out', 'shell.sign-in.signed-out', false],
    ['ended', 'shell.sign-in.ended', false],
    ['ended-action', 'shell.sign-in.ended-action', false],
    ['signed-out', 'shell.sign-in.signed-out', true],
  ] as const)('speaks the %s notice (%s) in the panel\'s first region, which stands before sign-in.json answers, and the placed copy stands in no live region (online demo: %s)', async (notice, key, demo) => {
    let release: () => void = () => undefined;
    signInGate = new Promise<void>((resolve) => (release = resolve));
    if (demo) signInFile = { demo: true, name: 'sam', password: 'demo' };
    TestBed.inject(Session).notice.set(notice);
    const fixture = TestBed.createComponent(SignInComponent);
    const root = fixture.nativeElement as HTMLElement;
    fixture.detectChanges();
    const first = root.querySelector('.panel > ocu-status') as Element;
    expect(regionsOf(root)).toEqual([first]);
    expect(root.querySelector('form')).toBeNull();
    expect(first.getAttribute('role')).toBe('status');
    expect(first.textContent?.trim()).toBe('');
    release();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('form')).not.toBeNull();
    });
    expect(root.querySelector('.panel > ocu-status')).toBe(first);
    expect(regionsOf(root)[0]).toBe(first);
    const shown = root.querySelector('ocu-result-notice') as Element;
    expect(shown).not.toBeNull();
    expect(root.querySelectorAll('ocu-result-notice')).toHaveLength(1);
    expect(shown.closest('.demo') !== null).toBe(demo);
    expect(shown.closest('[role="status"], [aria-live]')).toBeNull();
    expect(first.querySelector('.spoken')?.textContent).toBe(strings[key]);
    expect(normalized(first.textContent)).toBe(visibleWords(shown));
    expect(liveOf(root).filter((region) => (region.textContent ?? '').includes(strings[key]))).toEqual([first]);
    expectNoNesting(root);
  });

  it('speaks the home notice, and the banners, in the root\'s two regions, which are the same nodes before and after, and the banners stand in no live region', async () => {
    statusUp = true;
    statusData = { features: [], resetNumber: 1 };
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    const root = fixture.nativeElement as HTMLElement;
    fixture.detectChanges();
    await TestBed.inject(Router).navigateByUrl('/');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-home')).not.toBeNull();
    });
    const before = regionsOf(root);
    expect(before).toHaveLength(2);
    const [frameRegion, mainRegion] = before;
    expect(mainRegion.closest('main')).not.toBeNull();
    expect(frameRegion.closest('main')).toBeNull();
    expect(normalized(frameRegion.textContent)).toBe('');
    expect(normalized(mainRegion.textContent)).toBe('');
    const frame = TestBed.inject(Frame);

    // The home notice: an applied one, a refused one, and none after the next action starts.
    const applied: HomeNoticeValue = {
      kind: 'applied',
      lead: 'recorded',
      sentence: 'Recorded it.',
      effect: [{ name: 'Shippable stock', before: { text: '5 units', value: '5' }, after: { text: '3 units', value: '3' } }],
      remaining: '2 decisions are left.',
    };
    for (const notice of [applied, { kind: 'refused' } as const]) {
      TestBed.inject(HomeNotice).set(notice);
      fixture.detectChanges();
      expect(mainRegion.querySelector('.spoken')?.textContent).toBe(noticeWords(notice));
      expect(frameRegion.querySelector('.spoken')).toBeNull();
      expectSame(before, regionsOf(root));
    }
    TestBed.inject(ChangedFigures).actionStarted();
    fixture.detectChanges();
    expect(mainRegion.querySelector('.spoken')).toBeNull();
    expect(normalized(mainRegion.textContent)).toBe('');
    expectSame(before, regionsOf(root));

    // Banner 3 (an address that led nowhere), then Close.
    frame.notAvailable();
    fixture.detectChanges();
    expect(frameRegion.querySelector('.spoken')?.textContent).toBe(bannerWords(3, false));
    expect(normalized(frameRegion.textContent)).toBe(visibleWords(root.querySelector('ocu-banner') as Element));
    expect(root.querySelector('ocu-banner')?.closest('[role="status"], [aria-live]')).toBeNull();
    expect(liveOf(root).filter((region) => (region.textContent ?? '').includes(strings['shell.banner.not-available']))).toEqual([frameRegion]);
    frame.closeBanner();
    fixture.detectChanges();
    expect(frameRegion.querySelector('.spoken')).toBeNull();
    expectSame(before, regionsOf(root));

    // Banner 2 (the status carries a new reset number), then banner 1 (changes stopped), which takes its place.
    statusData = { features: [], resetNumber: 2 };
    await frame.refresh();
    fixture.detectChanges();
    expect(frameRegion.querySelector('.spoken')?.textContent).toBe(bannerWords(2, false));
    expect(normalized(frameRegion.textContent)).toBe(visibleWords(root.querySelector('ocu-banner') as Element));
    expectSame(before, regionsOf(root));
    // With a saved copy (a capture time) the reset sentence, then with none the no-reset sentence: the spoken twin equals the visible
    // banner's words and the catalog text itself, never only what bannerWords gives.
    statusData = { features: [], resetNumber: 2, changesStopped: true, capturedAt: '2026-12-11T14:00:00Z' };
    await frame.refresh();
    fixture.detectChanges();
    expect(frameRegion.querySelector('.spoken')?.textContent).toBe(bannerWords(1, true));
    expect(normalized(frameRegion.textContent)).toBe(visibleWords(root.querySelector('ocu-banner') as Element));
    expect(frameRegion.querySelector('.spoken')?.textContent).toBe(`${strings['shell.banner.stopped-lead']} ${strings['shell.banner.stopped']}`);
    expect(root.querySelector('ocu-banner')?.closest('[role="status"], [aria-live]')).toBeNull();
    expectSame(before, regionsOf(root));
    statusData = { features: [], resetNumber: 2, changesStopped: true, capturedAt: null };
    await frame.refresh();
    fixture.detectChanges();
    expect(frameRegion.querySelector('.spoken')?.textContent).toBe(bannerWords(1, false));
    expect(normalized(frameRegion.textContent)).toBe(visibleWords(root.querySelector('ocu-banner') as Element));
    expect(frameRegion.querySelector('.spoken')?.textContent).toBe(`${strings['shell.banner.stopped-lead']} ${strings['shell.banner.stopped-no-reset']}`);
    expect(frameRegion.querySelector('.spoken')?.textContent).not.toContain('A reset starts changes again.');
    expect(root.querySelector('ocu-banner')?.closest('[role="status"], [aria-live]')).toBeNull();
    expectSame(before, regionsOf(root));
    expect(liveOf(root)).toEqual(before);
    expectNoNesting(root);
  });

  it('speaks a failed sign-in and a demo refusal in the panel\'s first region, each the same node, and the placed copy stands in no live region', async () => {
    signInFile = { demo: true, name: 'sam', password: 'demo' };
    loginUnreachable = true;
    const fixture = TestBed.createComponent(SignInComponent);
    const root = fixture.nativeElement as HTMLElement;
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('form')).not.toBeNull();
    });
    const first = root.querySelector('.panel > ocu-status') as Element;
    expect(normalized(first.textContent)).toBe('');
    const enter = (): void => (root.querySelector('.demo ocu-button-primary button') as HTMLButtonElement).click();
    enter();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('.demo ocu-failure-notice')).not.toBeNull();
    });
    const failed = root.querySelector('.demo ocu-failure-notice') as Element;
    expect(failed.closest('[role="status"], [aria-live]')).toBeNull();
    expect(root.querySelector('.panel > ocu-status')).toBe(first);
    expect(first.querySelector('.spoken')?.textContent).toBe(strings['shell.failure.message']);
    expect(normalized(first.textContent)).toBe(visibleWords(failed));
    loginUnreachable = false;
    enter();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('.demo ocu-result-notice')).not.toBeNull();
    });
    const refused = root.querySelector('.demo ocu-result-notice') as Element;
    expect(refused.closest('[role="status"], [aria-live]')).toBeNull();
    expect(root.querySelector('.panel > ocu-status')).toBe(first);
    expect(first.querySelector('.spoken')?.textContent).toBe(strings['shell.sign-in.refused-demo']);
    expect(normalized(first.textContent)).toBe(visibleWords(refused));
    expect(liveOf(root).filter((region) => (region.textContent ?? '').includes(strings['shell.sign-in.refused-demo']))).toEqual([first]);
    // A refusal from the demo's own form: its notice stands above the form's button, and the same region speaks it.
    (root.querySelector('#ocu-sign-in-name') as HTMLInputElement).value = 'sam';
    (root.querySelector('#ocu-sign-in-password') as HTMLInputElement).value = 'wrong';
    (root.querySelector('.submit ocu-button-secondary button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('.submit ocu-result-notice')).not.toBeNull();
    });
    const formRefused = root.querySelector('.submit ocu-result-notice') as Element;
    expect(root.querySelector('.demo ocu-result-notice')).toBeNull();
    expect(formRefused.closest('[role="status"], [aria-live]')).toBeNull();
    expect(root.querySelector('.panel > ocu-status')).toBe(first);
    expect(first.querySelector('.spoken')?.textContent).toBe(strings['shell.sign-in.refused-demo']);
    expect(normalized(first.textContent)).toBe(visibleWords(formRefused));
    expectNoNesting(root);
  });

  it('speaks the home notice while the home view is the address, and not again after the reader comes back or signs in again; the next action\'s notice is spoken', async () => {
    statusUp = true;
    TestBed.inject(Session).store(pair);
    const fixture = TestBed.createComponent(RootComponent);
    const root = fixture.nativeElement as HTMLElement;
    fixture.detectChanges();
    await TestBed.inject(Router).navigateByUrl('/');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-home')).not.toBeNull();
    });
    const router = TestBed.inject(Router);
    router.resetConfig([...routes, { path: 'elsewhere', children: [] }].sort((a, b) => (a.path === '**' ? 1 : b.path === '**' ? -1 : 0)));
    const before = regionsOf(root);
    const mainRegion = before[1];
    const notice: HomeNoticeValue = { kind: 'refused' };
    TestBed.inject(HomeNotice).set(notice);
    fixture.detectChanges();
    expect(mainRegion.querySelector('.spoken')?.textContent).toBe(noticeWords(notice));
    await router.navigateByUrl('/elsewhere');
    fixture.detectChanges();
    expect(mainRegion.querySelector('.spoken')).toBeNull();
    await router.navigateByUrl('/');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-home')).not.toBeNull();
    });
    // Back home with the same notice: it was spoken already, so the region stays empty.
    expect(TestBed.inject(HomeNotice).notice()).toBe(notice);
    expect(mainRegion.querySelector('.spoken')).toBeNull();
    expectSame(before, regionsOf(root));
    // The next action's notice (the same words, a new turn) is spoken in the same region.
    TestBed.inject(ChangedFigures).actionStarted();
    const next: HomeNoticeValue = { kind: 'refused' };
    TestBed.inject(HomeNotice).set(next);
    fixture.detectChanges();
    expect(mainRegion.querySelector('.spoken')?.textContent).toBe(noticeWords(next));
    expectSame(before, regionsOf(root));
    // Signed out and in again with that notice still held: the main region drawn again does not speak it.
    TestBed.inject(Session).clear();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-sign-in')).not.toBeNull();
    });
    TestBed.inject(Session).store(pair);
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-home')).not.toBeNull();
    });
    expect(TestBed.inject(HomeNotice).notice()).toBe(next);
    const again = regionsOf(root);
    expect(again).toHaveLength(2);
    expect(again[1].closest('main')).not.toBeNull();
    expect(again[1].querySelector('.spoken')).toBeNull();
  });
});

describe('an in-place region', () => {
  it('keeps its status node through the loading line, the failure notice and the next loading line', async () => {
    const calls: { resolve: (value: string) => void; reject: (error: Error) => void }[] = [];
    TestBed.configureTestingModule({
      providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: { version: signal(null), features: signal<readonly string[]>([]), pause: () => () => undefined } }],
    });
    @Component({ imports: [InPlaceComponent], template: `<ocu-in-place closed="shell.failure.open-log" open="shell.failure.try-again" [load]="load"><ng-template let-value><p>{{ value }}</p></ng-template></ocu-in-place>` })
    class Host {
      readonly load = (): Promise<string> => new Promise((resolve, reject) => calls.push({ resolve, reject }));
    }
    const fixture = TestBed.createComponent(Host);
    const root = fixture.nativeElement as HTMLElement;
    fixture.detectChanges();
    (root.querySelector('ocu-in-place button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-progress-line')).not.toBeNull();
    });
    const before = regionsOf(root);
    expect(before).toHaveLength(1);
    calls[0].reject(new Error('no'));
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-failure-notice')).not.toBeNull();
    });
    expect(root.querySelector('ocu-progress-line')).toBeNull();
    expectSame(before, regionsOf(root));
    (root.querySelector('ocu-failure-notice button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-progress-line')).not.toBeNull();
    });
    expectSame(before, regionsOf(root));
    expectNoNesting(root);
    calls[calls.length - 1].resolve('loaded');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-in-place p')?.textContent).toBe('loaded');
    });
  });

  it('keeps its status node from before the first answer through the content and a reload that fails', async () => {
    const calls: { resolve: (value: string) => void; reject: (error: Error) => void }[] = [];
    const version = signal<string | null>('1-0');
    TestBed.configureTestingModule({
      providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: { version, features: signal<readonly string[]>([]), pause: () => () => undefined } }],
    });
    @Component({ imports: [InPlaceComponent], template: `<ocu-in-place closed="shell.failure.open-log" open="shell.failure.try-again" [reloadOnVersion]="true" [load]="load"><ng-template let-value><p>{{ value }}</p></ng-template></ocu-in-place>` })
    class Host {
      readonly load = (): Promise<string> => new Promise((resolve, reject) => calls.push({ resolve, reject }));
    }
    const fixture = TestBed.createComponent(Host);
    const root = fixture.nativeElement as HTMLElement;
    fixture.detectChanges();
    (root.querySelector('ocu-in-place button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-progress-line')).not.toBeNull();
    });
    const before = regionsOf(root);
    expect(before).toHaveLength(1);
    expect(root.querySelector('.region')?.firstElementChild).toBe(before[0]);
    expect(before[0].querySelector('ocu-progress-line')).not.toBeNull();
    calls[0].resolve('loaded');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-in-place p')?.textContent).toBe('loaded');
    });
    expectSame(before, regionsOf(root));
    expect(root.querySelector('.region')?.firstElementChild).toBe(before[0]);
    expect(before[0].nextElementSibling?.tagName.toLowerCase()).toBe('p');
    expect(before[0].textContent?.trim()).toBe('');
    version.set('2-0');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(calls).toHaveLength(2);
    });
    calls[1].reject(new Error('no'));
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(before[0].querySelector('ocu-failure-notice')).not.toBeNull();
    });
    expectSame(before, regionsOf(root));
    expect(root.querySelector('.region > p')).toBeNull();
    (root.querySelector('ocu-failure-notice button') as HTMLButtonElement).click();
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(calls).toHaveLength(3);
      expect(before[0].querySelector('ocu-progress-line')).not.toBeNull();
    });
    calls[2].resolve('again');
    await vi.waitFor(() => {
      fixture.detectChanges();
      expect(root.querySelector('ocu-in-place p')?.textContent).toBe('again');
    });
    expectSame(before, regionsOf(root));
    expect(root.querySelector('ocu-failure-notice')).toBeNull();
    expectNoNesting(root);
  });
});
