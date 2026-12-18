import { ComponentFixture, TestBed } from '@angular/core/testing';
import { signal } from '@angular/core';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { afterEach, beforeEach, vi } from 'vitest';

import { Decision } from '../../generated/api';
import { areaRoutes } from '../../generated/areas';
import { decisionAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { Guide } from '../guide/guide-state';
import { withHome } from '../shell/app.routes';
import { Frame } from '../shell/frame';
import { HOME_SLOTS } from '../shell/home.component';
import { ShellApi } from '../shell/shell-api';

// The one copy of what the decision-detail specs share: the contract's answers, the stubbed frame, API and guide, the TestBed setup
// that useDecisionDetailHooks() registers (each spec calls it once at its top level), and the helpers that open a decision. The API's
// texts are pinned as served.

export const answers = decisionAnswers(readContract('decisions'));

type Name = keyof typeof answers;

export const served = (name: Name): { data: Decision } => structuredClone(answers[name]);

export const frame = {
  version: signal<string | null>('1-0'),
  asOfText: signal<string | null>('Friday, December 11, 2026'),
  features: signal<readonly string[]>(['decisions']),
  changesStopped: signal(false),
  guideOn: signal(true),
  demo: signal(false),
  notAvailable: vi.fn(),
  whenAnswered: () => Promise.resolve(),
  pause: vi.fn(),
  pressStarted: vi.fn(),
  refresh: vi.fn(),
};
export const api = { getDecision: vi.fn(), approveDecision: vi.fn(), getDecisionRows: vi.fn(), listDecisions: vi.fn() };
export const guide = { report: vi.fn() };

export const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
export const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
export const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found;
};

export async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
  fixture.detectChanges();
}

export function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void; reject: (reason: unknown) => void } {
  let resolve!: (value: T) => void;
  let reject!: (reason: unknown) => void;
  const promise = new Promise<T>((done, fail) => {
    resolve = done;
    reject = fail;
  });
  return { promise, resolve, reject };
}

export interface Opened {
  fixture: ComponentFixture<unknown>;
  host: HTMLElement;
  router: Router;
}

/** Opens `/decisions/<uid>` through the router, with the title the row would pass, and waits for what is under way. */
export async function openAt(uid: string, title: string | null, wait = true): Promise<Opened> {
  const harness = await RouterTestingHarness.create();
  const router = TestBed.inject(Router);
  await router.navigateByUrl(`/decisions/${uid}`, title === null ? {} : { state: { title } });
  if (wait) await settle(harness.fixture);
  else harness.fixture.detectChanges();
  return { fixture: harness.fixture, host: harness.fixture.nativeElement as HTMLElement, router };
}

export async function open(name: Name, title: string | null = null): Promise<Opened> {
  const answer = served(name);
  api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
  return openAt(answer.data.uid, title);
}

export const blocks = (host: HTMLElement): HTMLElement[] => all(host, 'ocu-option-block');

export const radios = (host: HTMLElement): HTMLInputElement[] => all(host, 'input[type="radio"]') as HTMLInputElement[];
export const approveButtons = (host: HTMLElement): HTMLElement[] => all(host, 'ocu-button-primary button');

export function useDecisionDetailHooks(): void {
  beforeEach(() => {
    frame.version.set('1-0');
    frame.asOfText.set('Friday, December 11, 2026');
    frame.features.set(['decisions']);
    frame.changesStopped.set(false);
    frame.notAvailable.mockReset();
    frame.pressStarted.mockReset();
    frame.refresh.mockReset();
    frame.refresh.mockImplementation(() => Promise.resolve());
    frame.pause.mockReset();
    frame.pause.mockImplementation(() => vi.fn());
    for (const call of Object.values(api)) call.mockReset();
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
}
