import { ApplicationRef, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { NavigationEnd, Router, provideRouter, withHashLocation } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { decisionAnswers, exampleOf, readContract } from '../../../tools/contract-examples.mjs';
import { ApiError, type Decision, type LogEntry, type SettledDecision } from '../../generated/api';
import { areaRoutes } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { ApprovePress } from '../decisions/approve-press';
import { orderedOptions } from '../decisions/option-order';
import { Guide } from '../guide/guide-state';
import { withHome } from '../shell/app.routes';
import { Frame } from '../shell/frame';
import { HOME_SLOTS } from '../shell/home.component';
import { ScrollKeeper } from '../shell/scroll-keeper';
import { ShellApi } from '../shell/shell-api';

// Tier 1 of a settled decision opened from its log entry: the route in the generated areas and its feature, the read-only view from the
// settled copy with the log as its origin (back link, title at once), the decision list's own address unchanged, an answer that is
// not settled leading home, the demo with no open decision left, the way back to the log where it was left, and an Approve that the
// root press still carries, drawn on the decision list's address and not on the log's, under jsdom. The API, the frame and the guide
// are stubs; the root `ApprovePress` is the real one, and so is the scroll keeper, with `window.scrollTo` spied, `scrollY` stubbed and
// `requestAnimationFrame` answered on a microtask.

const answers = decisionAnswers(readContract('decisions'));
type Name = keyof typeof answers;
const served = (name: Name): { data: Decision } => structuredClone(answers[name]);
const SETTLED_UID = answers.settled.data.uid;
const CHOSEN = (answers.settled.data as SettledDecision).chosenOption;
const logAddress = (uid: string): string => `/log/decisions/${uid}`;
const newestFirst = (): LogEntry[] => exampleOf<{ data: LogEntry[] }>(readContract('log'), 'listLogEntries', 'newest-first').data;

const frame = {
  version: signal<string | null>('1-0'),
  asOfText: signal<string | null>('Friday, December 11, 2026'),
  features: signal<readonly string[]>(['decisions', 'log']),
  changesStopped: signal(false),
  guideOn: signal(true),
  demo: signal(false),
  notAvailable: vi.fn(),
  whenAnswered: () => Promise.resolve(),
  pause: vi.fn(),
  pressStarted: vi.fn(),
  refresh: vi.fn(),
};
const api = { getDecision: vi.fn(), listDecisions: vi.fn(), listLogEntries: vi.fn(), approveDecision: vi.fn(), getDecisionRows: vi.fn() };
const guide = { report: vi.fn() };

beforeEach(() => {
  frame.version.set('1-0');
  frame.features.set(['decisions', 'log']);
  frame.demo.set(false);
  frame.notAvailable.mockReset();
  frame.pause.mockReset();
  frame.pause.mockImplementation(() => vi.fn());
  for (const call of Object.values(api)) call.mockReset();
  api.listLogEntries.mockImplementation(() => Promise.resolve({ data: newestFirst() }));
  guide.report.mockReset();
  TestBed.configureTestingModule({
    providers: [
      provideRouter(withHome(areaRoutes), withHashLocation()),
      { provide: Frame, useValue: frame },
      { provide: ShellApi, useValue: api },
      { provide: Guide, useValue: guide },
      { provide: HOME_SLOTS, useValue: [] },
    ],
  });
});

afterEach(() => {
  vi.restoreAllMocks();
  history.replaceState(null, '');
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (found === null) throw new Error(`no ${selector}`);
  return found;
};

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
  fixture.detectChanges();
}

interface Opened {
  fixture: ComponentFixture<unknown>;
  host: HTMLElement;
  router: Router;
}

/** Opens an address through the router, with the title the link would pass, and waits for what is under way. */
async function openAt(address: string, title: string | null = null): Promise<Opened> {
  const harness = await RouterTestingHarness.create();
  const router = TestBed.inject(Router);
  await router.navigateByUrl(address, title === null ? {} : { state: { title } });
  await settle(harness.fixture);
  return { fixture: harness.fixture, host: harness.fixture.nativeElement as HTMLElement, router };
}

const serve = (name: Name): void => {
  api.getDecision.mockImplementation(() => Promise.resolve(served(name)));
};

describe('ROUTE: log/decisions/:uid', () => {
  it('is in the generated areas under the log feature, beside the log itself', () => {
    const found = areaRoutes.filter((route) => route.path === 'log/decisions/:uid');
    expect(found).toHaveLength(1);
    expect(found[0].feature).toBe('log');
  });

  it('matches no route while the status does not list log: the home view opens with banner 3 and the decision is not read', async () => {
    frame.features.set(['decisions']);
    serve('settled');
    const { host, router } = await openAt(logAddress(SETTLED_UID));
    expect(host.querySelector('ocu-decision-view')).toBeNull();
    expect(api.getDecision).not.toHaveBeenCalled();
    expect(frame.notAvailable).toHaveBeenCalledTimes(1);
    expect(router.url).toBe('/');
  });
});

describe('OPEN: the settled copy from the log', () => {
  it('draws the read-only decision with the log back link, the title carried by the entry and the approval, and nothing to press', async () => {
    serve('settled');
    const { host } = await openAt(logAddress(SETTLED_UID), 'Carried title');
    expect(api.getDecision).toHaveBeenCalledWith(SETTLED_UID);
    expect(words(one(host, 'ocu-back-link'))).toBe(strings['log.view.title']);
    expect(one(host, 'ocu-back-link a').getAttribute('href')).toBe('#/log');
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
    expect(words(one(host, '.approved-line'))).toBe('Approved by Demo visitor: Keep the 3-week rule.');
    expect(words(one(host, 'ocu-clock-time .label'))).toBe(strings['decision-detail.approved.label']);
    expect(all(host, 'ocu-option-block.chosen')).toHaveLength(1);
    expect(host.querySelector('input[type="radio"]')).toBeNull();
    expect(host.querySelector('ocu-button-primary')).toBeNull();
    expect(host.querySelector('.rows-line')).toBeNull();
    const blocks = all(host, 'ocu-option-block');
    const options = served('settled').data.options;
    expect(blocks.map((block) => all(block, 'ocu-assumption-note p').map(words)), 'every option note as served').toEqual(options.map((option) => option.notes));
    expect(blocks.map((block) => block.querySelector('.terms.reason dd')?.textContent?.trim() ?? null), 'every reason as served').toEqual(options.map((option) => option.reason ?? null));
    expect(document.activeElement).toBe(one(host, 'h1'));
  });

  it('shows the carried title at once, before the answer is in', async () => {
    api.getDecision.mockImplementation(() => new Promise(() => undefined));
    const harness = await RouterTestingHarness.create();
    await TestBed.inject(Router).navigateByUrl(logAddress(SETTLED_UID), { state: { title: 'Carried title' } });
    await new Promise((done) => setTimeout(done, 0));
    harness.fixture.detectChanges();
    expect(words(one(harness.fixture.nativeElement as HTMLElement, 'h1'))).toBe('Carried title');
  });

  it('LINK: the entry of a done decision opens that address with the entry title in the navigation state', async () => {
    const harness = await RouterTestingHarness.create();
    await TestBed.inject(Router).navigateByUrl('/log');
    await settle(harness.fixture);
    const host = harness.fixture.nativeElement as HTMLElement;
    const links = all(host, 'ocu-log-entry a.link-standalone');
    expect(links).toHaveLength(1);
    expect(links[0].getAttribute('href')).toBe(`#${logAddress(SETTLED_UID)}`);
    serve('settled');
    links[0].click();
    await settle(harness.fixture);
    expect(TestBed.inject(Router).url).toBe(logAddress(SETTLED_UID));
    const entry = newestFirst().find((candidate) => candidate.decision === SETTLED_UID);
    expect(words(one(host, 'h1'))).toBe(entry?.title ?? answers.settled.data.title);
  });

  it('LINK: the entry title is on the view at once from the link, before the decision answers', async () => {
    const harness = await RouterTestingHarness.create();
    await TestBed.inject(Router).navigateByUrl('/log');
    await settle(harness.fixture);
    const host = harness.fixture.nativeElement as HTMLElement;
    api.getDecision.mockImplementation(() => new Promise(() => undefined));
    one(host, 'ocu-log-entry a.link-standalone').click();
    const entry = newestFirst().find((candidate) => candidate.decision === SETTLED_UID);
    expect(entry?.title).toBeTruthy();
    // The view is lazy: wait until it stands (the decision never answers, so its title can come only from the link).
    await vi.waitFor(() => {
      harness.fixture.detectChanges();
      expect(host.querySelector('ocu-decision-view')).not.toBeNull();
    });
    expect(words(one(host, 'ocu-decision-view h1'))).toBe(entry?.title);
  });
});

describe('FROM A ROW: /decisions/<uid>', () => {
  it('keeps the decision list back link and draws the open decision with Approve, as before', async () => {
    serve('open');
    const { host } = await openAt(`/decisions/${answers.open.data.uid}`);
    expect(words(one(host, 'ocu-back-link'))).toBe(strings['shell.view.home']);
    expect(one(host, 'ocu-back-link a').getAttribute('href')).toBe('#/');
    expect(all(host, 'input[type="radio"]').length).toBeGreaterThan(0);
    expect(all(host, 'ocu-button-primary button')).toHaveLength(1);
  });

  it('still shows a settled decision of the list route, whatever the origin rule is for the log', async () => {
    serve('settled');
    const { host, router } = await openAt(`/decisions/${SETTLED_UID}`);
    expect(router.url).toBe(`/decisions/${SETTLED_UID}`);
    expect(host.querySelector('.approved-line')).not.toBeNull();
  });
});

describe('SETTLED ONLY: an answer that is not settled is a decision that is gone', () => {
  for (const name of ['open', 'failed'] as const) {
    it(`${name} on the first load: banner 3 once, the home view, nothing drawn`, async () => {
      serve(name);
      const { host, router } = await openAt(logAddress(answers[name].data.uid));
      expect(frame.notAvailable).toHaveBeenCalledTimes(1);
      expect(router.url).toBe('/');
      expect(host.querySelector('ocu-decision-view, ocu-decision-detail, ocu-failure-notice')).toBeNull();
    });

    it(`${name} on a refetch after a settled answer: the same`, async () => {
      serve('settled');
      const { fixture, host, router } = await openAt(logAddress(SETTLED_UID));
      expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
      api.getDecision.mockImplementation(() => Promise.resolve({ data: { ...answers[name].data, uid: SETTLED_UID } }));
      frame.version.set('1-1');
      await settle(fixture);
      await settle(fixture);
      expect(frame.notAvailable).toHaveBeenCalledTimes(1);
      expect(router.url).toBe('/');
      expect(host.querySelector('ocu-decision-view, ocu-decision-detail, ocu-failure-notice')).toBeNull();
    });
  }

  it('a failed load is not a gone decision: the failure notice stands under the log back link and banner 3 is not raised', async () => {
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(500, 'internal')));
    const { host, router } = await openAt(logAddress(SETTLED_UID), 'Carried title');
    expect(frame.notAvailable).not.toHaveBeenCalled();
    expect(router.url).toBe(logAddress(SETTLED_UID));
    expect(host.querySelector('ocu-failure-notice')).not.toBeNull();
    expect(words(one(host, 'ocu-back-link'))).toBe(strings['log.view.title']);
    expect(words(one(host, 'h1'))).toBe('Carried title');
  });

  it('a not-found answer does the same (Epic 11)', async () => {
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(404, 'not-found')));
    const { router } = await openAt(logAddress('gone__all'));
    expect(frame.notAvailable).toHaveBeenCalledTimes(1);
    expect(router.url).toBe('/');
  });
});

describe('DEMO: no open decision left', () => {
  for (const demo of [true, false]) {
    it(`opens the settled copy read-only from the log entry and calls no list (demo ${demo})`, async () => {
      frame.demo.set(demo);
      api.listDecisions.mockImplementation(() => Promise.resolve({ data: { groups: [], noneLeft: 'none', failed: 0 } }));
      serve('settled');
      const harness = await RouterTestingHarness.create();
      await TestBed.inject(Router).navigateByUrl('/log');
      await settle(harness.fixture);
      const host = harness.fixture.nativeElement as HTMLElement;
      one(host, 'ocu-log-entry a.link-standalone').click();
      await settle(harness.fixture);
      expect(TestBed.inject(Router).url).toBe(logAddress(SETTLED_UID));
      expect(host.querySelector('.approved-line')).not.toBeNull();
      expect(host.querySelector('ocu-button-primary')).toBeNull();
      expect(api.listDecisions).not.toHaveBeenCalled();
    });
  }
});

describe('WAY BACK: the log returns where it was left', () => {
  let scrollY = 0;
  let original: PropertyDescriptor | undefined;
  let scrollTo: ReturnType<typeof vi.spyOn>;
  /** The state of the history entry the next navigation arrives at: none for a new entry, a kept position for the browser's Back. */
  let arriving: unknown = null;

  beforeEach(({ onTestFinished }) => {
    original = Object.getOwnPropertyDescriptor(window, 'scrollY');
    Object.defineProperty(window, 'scrollY', { configurable: true, get: () => scrollY });
    scrollTo = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    // jsdom's own frames run on a Node interval that another spec file in the same worker can leave dead, so the test answers every
    // frame asked for here itself, the keeper's and Angular's scheduler's alike. The window has its own frame function back after it.
    const ownFrame = window.requestAnimationFrame;
    let frames = 0;
    vi.spyOn(window, 'requestAnimationFrame').mockImplementation((callback) => {
      queueMicrotask(() => callback(0));
      return ++frames;
    });
    onTestFinished(() => expect(window.requestAnimationFrame, 'the frame function once the test is over').toBe(ownFrame));
    scrollY = 0;
    arriving = null;
    // The testing module's location is a mock, so the real history entry would carry the previous view's position into the next
    // navigation; a navigation the reader makes opens a fresh entry. This listener stands before the keeper's, so it runs first.
    TestBed.inject(Router).events.subscribe((event) => {
      if (event instanceof NavigationEnd) {
        history.replaceState(arriving, '');
        arriving = null;
      }
    });
    TestBed.runInInjectionContext(() => TestBed.inject(ScrollKeeper).start());
  });

  afterEach(() => {
    if (original !== undefined) Object.defineProperty(window, 'scrollY', original);
    else Reflect.deleteProperty(window, 'scrollY');
  });

  const placed = async (): Promise<void> => {
    await TestBed.inject(ScrollKeeper).whenPlaced();
  };
  const lastScroll = (): unknown[] => scrollTo.mock.calls[scrollTo.mock.calls.length - 1] as unknown[];

  it('restores the log at its position by the back link, opens the read-only view at the top, and opens the log at the top from home', async () => {
    serve('settled');
    const harness = await RouterTestingHarness.create();
    const router = TestBed.inject(Router);
    await router.navigateByUrl('/');
    await placed();
    await router.navigateByUrl('/log');
    await placed();
    expect(lastScroll()).toEqual([0, 0]);
    scrollY = 640;
    await router.navigateByUrl(logAddress(SETTLED_UID), { state: { title: 'x' } });
    await placed();
    await settle(harness.fixture);
    expect(lastScroll()).toEqual([0, 0]);
    scrollY = 0;
    await router.navigateByUrl('/log');
    await placed();
    expect(lastScroll()).toEqual([0, 640]);
  });

  it('on the browser\'s Back the position kept in the history entry wins over the one the log was left at', async () => {
    serve('settled');
    const router = TestBed.inject(Router);
    await RouterTestingHarness.create();
    await router.navigateByUrl('/log');
    await placed();
    scrollY = 640;
    await router.navigateByUrl(logAddress(SETTLED_UID), { state: { title: 'x' } });
    await placed();
    scrollY = 0;
    arriving = { ocuScrollY: 300 };
    await router.navigateByUrl('/log');
    await placed();
    expect(lastScroll()).toEqual([0, 300]);
  });

  it('opens the log at the top when it was not left for the read-only view', async () => {
    const router = TestBed.inject(Router);
    await RouterTestingHarness.create();
    await router.navigateByUrl('/log');
    await placed();
    scrollY = 500;
    await router.navigateByUrl('/');
    await placed();
    scrollY = 300;
    await router.navigateByUrl('/log');
    await placed();
    expect(lastScroll()).toEqual([0, 0]);
  });

  it('opens the log at the top when the reader left it for the read-only view and then went home', async () => {
    serve('settled');
    const router = TestBed.inject(Router);
    await RouterTestingHarness.create();
    await router.navigateByUrl('/log');
    await placed();
    scrollY = 640;
    await router.navigateByUrl(logAddress(SETTLED_UID), { state: { title: 'x' } });
    await placed();
    scrollY = 0;
    await router.navigateByUrl('/');
    await placed();
    await router.navigateByUrl('/log');
    await placed();
    expect(lastScroll()).toEqual([0, 0]);
  });

  it('holds the app unstable until the log has its first answer, so that the position is applied over the drawn entries', async () => {
    let answer!: (value: { data: LogEntry[] }) => void;
    api.listLogEntries.mockImplementation(() => new Promise((done) => (answer = done)));
    await RouterTestingHarness.create();
    await TestBed.inject(Router).navigateByUrl('/log');
    let stable = true;
    TestBed.inject(ApplicationRef).isStable.subscribe((next) => (stable = next));
    await new Promise((done) => setTimeout(done, 0));
    expect(stable).toBe(false);
    answer({ data: newestFirst() });
    await vi.waitFor(() => expect(stable).toBe(true));
  });

  it('stops holding the app unstable when the log is left before its first answer', async () => {
    api.listLogEntries.mockImplementation(() => new Promise(() => undefined));
    await RouterTestingHarness.create();
    const router = TestBed.inject(Router);
    await router.navigateByUrl('/log');
    let stable = true;
    TestBed.inject(ApplicationRef).isStable.subscribe((next) => (stable = next));
    await new Promise((done) => setTimeout(done, 0));
    expect(stable).toBe(false);
    await router.navigateByUrl('/');
    await vi.waitFor(() => expect(stable).toBe(true));
  });
});

describe('CARRIED PRESS: an Approve of this decision that the root press still carries', () => {
  const buttonsReading = (host: HTMLElement, text: string): HTMLElement[] => all(host, 'button').filter((button) => words(button) === text);

  /** Presses Approve on the chosen option of the settled example through the real root press, and agrees when the option asks first. */
  async function press(): Promise<ApprovePress> {
    const approve = TestBed.inject(ApprovePress);
    const decision = served('settled').data;
    approve.approve(decision, CHOSEN);
    if (approve.asking() !== null) approve.agree();
    await new Promise((done) => setTimeout(done, 0));
    return approve;
  }

  /** The block of the option the settled example was approved on, in the order the view draws the options. */
  const pressedBlock = (host: HTMLElement): HTMLElement => {
    const index = orderedOptions(served('settled').data.options).findIndex((option) => option.id === CHOSEN);
    return all(host, 'ocu-option-block')[index];
  };

  it('no answer: the log address draws the settled copy with no failure notice and no "Try again", the press stays carried, and the decision list address shows it', async () => {
    api.approveDecision.mockImplementation(() => Promise.reject(new TypeError('Failed to fetch')));
    const approve = await press();
    expect(approve.pressFor(SETTLED_UID)?.view.kind).toBe('no-answer');
    serve('settled');
    const { fixture, host, router } = await openAt(logAddress(SETTLED_UID));
    expect(host.querySelector('.approved-line')).not.toBeNull();
    expect(host.querySelector('ocu-option-block ocu-failure-notice')).toBeNull();
    expect(buttonsReading(host, strings['shell.failure.try-again'])).toHaveLength(0);
    expect(host.querySelector('ocu-option-block ocu-progress-line')).toBeNull();
    expect(approve.pressFor(SETTLED_UID)?.view.kind, 'the read-only view leaves the press carried').toBe('no-answer');
    await router.navigateByUrl(`/decisions/${SETTLED_UID}`);
    await settle(fixture);
    const notice = one(pressedBlock(host), 'ocu-failure-notice');
    expect(words(notice)).toContain(strings['shell.failure.open-log']);
    expect(buttonsReading(notice, strings['shell.failure.try-again'])).toHaveLength(1);
  });

  it('still running: the log address draws no progress line in any block, and the decision list address draws it in the pressed block', async () => {
    api.approveDecision.mockImplementation(() => new Promise(() => undefined));
    const approve = await press();
    expect(approve.pressFor(SETTLED_UID)?.view.kind).toBe('progress');
    serve('settled');
    const { fixture, host, router } = await openAt(logAddress(SETTLED_UID));
    expect(host.querySelector('.approved-line')).not.toBeNull();
    expect(host.querySelector('ocu-option-block ocu-progress-line')).toBeNull();
    expect(host.querySelector('ocu-option-block ocu-failure-notice')).toBeNull();
    await router.navigateByUrl(`/decisions/${SETTLED_UID}`);
    await settle(fixture);
    expect(all(pressedBlock(host), 'ocu-progress-line')).toHaveLength(1);
    expect(all(host, 'ocu-option-block ocu-progress-line')).toHaveLength(1);
  });
});
