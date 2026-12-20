import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, vi } from 'vitest';

import { Strip } from '../../generated/api';
import { decisionLists, readContract, rowsAnswers, stripAnswers } from '../../../tools/contract-examples.mjs';
import { area as countArea } from '../decision-count/area';
import { area as listArea } from '../decisions/area';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { GUIDE_STEPS, StripStep } from '../guide/steps';
import { provideChangedFigures } from '../shell/app.config';
import { slotsOf } from '../shell/area';
import { Frame } from '../shell/frame';
import { HOME_SLOTS } from '../shell/home.component';
import { Session } from '../shell/session';
import { ShellApi } from '../shell/shell-api';
import { area } from './area';
import { TodoStripComponent } from './todo-strip.component';

// The one copy of what the strip specs share: the contract's answers, the stubbed frame and API, the guide steps, the native dialog's
// stand-in, the TestBed setup that useStripHooks() registers (each spec calls it once at its top level), and the row helpers. Every
// answer is the contract's example or a spread of it, read by web/tools/contract-examples.mjs.

export const strips = stripAnswers(readContract('strip'));
export const rows = rowsAnswers(readContract('decisions'), readContract('strip'));
const lists = decisionLists(readContract('decisions'));
export type Served = { data: Strip };
export const served = (name: keyof typeof strips): Served => structuredClone(strips[name]);

export const JOB = 'remove-expired-stock__all';
export const LIST = 'pack-first-list__all';

export const stubs = {
  frame: {
    version: signal<string | null>('1-0'),
    features: signal<readonly string[]>(['decisions', 'strip']),
    guideOn: signal(true),
    guidePresent: signal(true),
    changesStopped: signal(false),
    demo: signal(false),
    asOfText: signal<string | null>('Friday, December 11, 2026'),
    refresh: vi.fn(),
    pressStarted: vi.fn(),
    pause: vi.fn(),
  },
  status: signal<unknown>(null),
  getStrip: vi.fn(),
  getHumidity: vi.fn(),
  getJobRows: vi.fn(),
  listDecisions: vi.fn(),
  listKpis: vi.fn(),
  getDecision: vi.fn(),
  confirmJob: vi.fn(),
  approveDecision: vi.fn(),
};

const stepOf = (number: number, event: string): StripStep => ({ id: `zz-strip-${number}`, feature: 'strip', folder: 'zz-strip', number, label: 'shell.header.home', next: 'shell.sign-in.demo-line', event });
export const testStep: StripStep = stepOf(1, GUIDE_EVENT.jobRowsOpen);
// Steps 5 and 6 are Part 2 steps, which complete in any order, so each is independent of the step 1 above.
export const pressedStep: StripStep = stepOf(5, GUIDE_EVENT.confirmPressed);
export const appliedStep: StripStep = stepOf(6, GUIDE_EVENT.confirmApplied);

// A native dialog is not in jsdom, so its two methods are stood in for here; the dialog's own look and keys are checked in Chromium.
const dialogPrototype = HTMLDialogElement.prototype as unknown as Record<string, unknown>;
const nativeDialog = { showModal: dialogPrototype['showModal'], close: dialogPrototype['close'] };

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
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

export async function stripWith(answer: Served = served('mustShip')): Promise<{ fixture: ComponentFixture<TodoStripComponent>; host: HTMLElement }> {
  stubs.getStrip.mockImplementation(() => Promise.resolve(structuredClone(answer)));
  const fixture = TestBed.createComponent(TodoStripComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

export function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void; reject: (error: unknown) => void } {
  let resolve!: (value: T) => void;
  let reject!: (error: unknown) => void;
  const promise = new Promise<T>((done, fail) => {
    resolve = done;
    reject = fail;
  });
  return { promise, resolve, reject };
}

export const jobRow = (host: HTMLElement, uid: string): HTMLElement => {
  const found = all(host, 'ocu-job-row').find((row) => row.querySelector(`[aria-controls="job-rows-${uid}"]`) !== null);
  if (!found) throw new Error(`no job row ${uid}`);
  return found;
};
export const rowByTitle = (host: HTMLElement, title: string): HTMLElement => {
  const found = all(host, 'ocu-job-row').find((row) => words(one(row, '.title')).endsWith(title));
  if (!found) throw new Error(`no row ${title}`);
  return found;
};
export const linkOf = (row: HTMLElement): HTMLButtonElement => one(row, 'ocu-figure-link button') as HTMLButtonElement;
export const confirmOf = (row: HTMLElement): HTMLButtonElement | null => row.querySelector<HTMLButtonElement>('ocu-button-secondary.side button');
export const tones = (root: ParentNode): [string, string | null][] => all(root, 'ocu-status-pill').map((pill) => [words(pill), pill.getAttribute('data-tone')]);

export function useStripHooks(): void {
  beforeEach(() => {
    dialogPrototype['showModal'] = function (this: HTMLDialogElement): void {
      this.setAttribute('open', '');
    };
    dialogPrototype['close'] = function (this: HTMLDialogElement): void {
      this.removeAttribute('open');
    };
    stubs.frame.version.set('1-0');
    stubs.frame.features.set(['decisions', 'strip']);
    stubs.frame.guideOn.set(true);
    stubs.frame.changesStopped.set(false);
    stubs.status.set(null);
    for (const stub of [stubs.getStrip, stubs.getHumidity, stubs.getJobRows, stubs.listDecisions, stubs.listKpis, stubs.getDecision, stubs.confirmJob, stubs.approveDecision, stubs.frame.refresh, stubs.frame.pressStarted, stubs.frame.pause]) stub.mockReset();
    stubs.frame.refresh.mockImplementation(() => Promise.resolve());
    stubs.frame.pause.mockImplementation(() => vi.fn());
    stubs.getStrip.mockImplementation(() => Promise.resolve(served('mustShip')));
    stubs.getHumidity.mockImplementation(() => Promise.reject(new Error('no humidity call expected')));
    stubs.getJobRows.mockImplementation(() => Promise.resolve(structuredClone(rows.jobRows)));
    stubs.listDecisions.mockImplementation(() => Promise.resolve(structuredClone(lists.mustShip)));
    TestBed.configureTestingModule({
      providers: [
        provideRouter([], withHashLocation()),
        { provide: Frame, useValue: stubs.frame },
        { provide: Session, useValue: { status: stubs.status } },
        {
          provide: ShellApi,
          useValue: {
            getStrip: stubs.getStrip,
            getHumidity: stubs.getHumidity,
            getJobRows: stubs.getJobRows,
            listDecisions: stubs.listDecisions,
            listKpis: stubs.listKpis,
            getDecision: stubs.getDecision,
            confirmJob: stubs.confirmJob,
            approveDecision: stubs.approveDecision,
          },
        },
        provideChangedFigures(),
        { provide: GUIDE_STEPS, useValue: [testStep, pressedStep, appliedStep] },
        { provide: HOME_SLOTS, useValue: [...slotsOf('decision-count', countArea), ...slotsOf('decisions', listArea), ...slotsOf('strip', area)] },
      ],
    });
    vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    // A step done in an earlier test stays in the guide's stored progress; each test starts with none.
    TestBed.inject(Guide).runAgain();
  });

  afterEach(() => {
    dialogPrototype['showModal'] = nativeDialog.showModal;
    dialogPrototype['close'] = nativeDialog.close;
    vi.useRealTimers();
    vi.restoreAllMocks();
  });
}
