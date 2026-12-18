import { ComponentFixture, TestBed } from '@angular/core/testing';
import { signal } from '@angular/core';
import { provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { slotsOf } from '../shell/area';
import { strings } from '../../generated/strings';
import { decisionLists, readContract } from '../../../tools/contract-examples.mjs';
import { area as countArea } from '../decision-count/area';
import { Frame } from '../shell/frame';
import { HOME_SLOTS, HomeComponent } from '../shell/home.component';
import { area } from './area';

// (QA) Story 11.1, the "Load fails" row of the I/O matrix through the real transport. decisions.spec.ts rejects the stubbed
// `listDecisions` with an Error; this spec lets the real ShellApi send the call and replaces only `fetch`, so the two words of the
// row, "answers 500" and "the connection is refused", are the two things that a browser's fetch does: an answer with status 500, and a
// rejected promise. It also pins that a later load, started by a state-version change, keeps the list on screen until it answers.

const lists = decisionLists(readContract('decisions'));

const stubs = {
  version: signal<string | null>('1-0'),
  features: signal<readonly string[]>(['decisions']),
  guideOn: signal(true),
  demo: signal(false),
};

interface Net {
  paths: string[];
  respond: (call: number) => Promise<Response>;
}

/** Replaces the network: every call is recorded and answered by `net.respond(its number)`. */
function stubNetwork(respond: Net['respond']): Net {
  const net: Net = { paths: [], respond };
  vi.stubGlobal('fetch', (url: string) => {
    net.paths.push(url);
    return net.respond(net.paths.length);
  });
  return net;
}

/** The address of every call, cut to what the list's call ends with: the generated client alone knows the whole path. */
const ends = (net: Net): string[] => net.paths.map((path) => path.slice(path.indexOf('/v1/')));

const served = (): Response => new Response(JSON.stringify(lists.mustShip), { status: 200 });

beforeEach(() => {
  stubs.version.set('1-0');
  stubs.features.set(['decisions']);
  stubs.guideOn.set(true);
  stubs.demo.set(false);
  TestBed.configureTestingModule({
    providers: [
      provideRouter([], withHashLocation()),
      { provide: Frame, useValue: stubs },
      { provide: HOME_SLOTS, useValue: [...slotsOf('decision-count', countArea), ...slotsOf('decisions', area)] },
    ],
  });
});

afterEach(() => {
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found;
};

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

/** Settles until `ready()` holds: reading a real Response body takes a few ticks more than a stubbed promise does. */
async function until(fixture: ComponentFixture<unknown>, ready: () => boolean): Promise<void> {
  for (let turn = 0; turn < 50 && !ready(); turn += 1) await settle(fixture);
}

async function home(): Promise<{ fixture: ComponentFixture<HomeComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(HomeComponent);
  await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

describe('a decision list that the real transport cannot load', () => {
  const failures: [string, Net['respond']][] = [
    ['answers 500 with a body that names the cause', (call) => Promise.resolve(call === 1 ? new Response('{"code":"internal","message":"secret failure detail"}', { status: 500 }) : served())],
    ['is refused at the connection', (call) => (call === 1 ? Promise.reject(new TypeError('Failed to fetch: secret failure detail')) : Promise.resolve(served()))],
  ];

  for (const [name, respond] of failures) {
    it(`shows the failure notice and no count when the call ${name}, and "Try again" asks once more and shows the list`, async () => {
      const net = stubNetwork(respond);
      const { fixture, host } = await home();
      await until(fixture, () => host.querySelector('ocu-failure-notice') !== null);
      expect(ends(net)).toEqual(['/v1/decisions']);
      expect(host.querySelectorAll('ocu-decision-list ocu-failure-notice')).toHaveLength(1);
      expect(words(one(host, 'ocu-failure-notice'))).toContain(strings['shell.failure.try-again']);
      expect(words(one(host, 'ocu-decision-list'))).not.toContain('secret failure detail');
      expect(Array.from(one(host, 'ocu-decision-count').querySelectorAll('*'), (node) => node.tagName.toLowerCase())).toEqual(['ocu-status']);
      expect(host.querySelector('ocu-deadline-group')).toBeNull();
      expect(host.querySelector('ocu-progress-line')).toBeNull();
      // No press is involved, so the notice points to no decision log.
      expect(host.querySelector('ocu-failure-notice a')).toBeNull();

      one(host, 'ocu-failure-notice button').click();
      await until(fixture, () => host.querySelector('ocu-decision-row') !== null);
      expect(ends(net)).toEqual(['/v1/decisions', '/v1/decisions']);
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
      expect(words(one(host, 'ocu-decision-count h1'))).toBe('2 decisions');
      expect(host.querySelectorAll('ocu-decision-row')).toHaveLength(2);
    });
  }

  it('shows the failure notice again, and no count, when "Try again" is answered with a failure too', async () => {
    const answers: Response[] = [];
    const net = stubNetwork(() => {
      const answer = new Response('', { status: 500 });
      answers.push(answer);
      return Promise.resolve(answer);
    });
    const { fixture, host } = await home();
    await until(fixture, () => host.querySelector('ocu-failure-notice') !== null);
    one(host, 'ocu-failure-notice button').click();
    // The notice stays on screen while the second call runs: look only once the client has read its answer.
    await until(fixture, () => answers[1]?.bodyUsed === true);
    await settle(fixture);
    expect(answers[1]?.bodyUsed).toBe(true);
    expect(net.paths).toHaveLength(2);
    expect(host.querySelectorAll('ocu-failure-notice')).toHaveLength(1);
    expect(Array.from(one(host, 'ocu-decision-count').querySelectorAll('*'), (node) => node.tagName.toLowerCase())).toEqual(['ocu-status']);
  });
});

describe('a later load of the decision list', () => {
  it('keeps the list and the count on screen, with no loading line, until the new answer is in', async () => {
    let release!: (answer: Response) => void;
    const net = stubNetwork((call) => (call === 1 ? Promise.resolve(served()) : new Promise<Response>((done) => (release = done))));
    const { fixture, host } = await home();
    await until(fixture, () => host.querySelector('ocu-decision-row') !== null);
    expect(host.querySelectorAll('ocu-decision-row')).toHaveLength(2);

    stubs.version.set('1-1');
    await settle(fixture);
    expect(net.paths).toHaveLength(2);
    expect(host.querySelectorAll('ocu-decision-row')).toHaveLength(2);
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('2 decisions');
    expect(host.querySelector('ocu-progress-line')).toBeNull();

    release(new Response(JSON.stringify(lists.fullPlan), { status: 200 }));
    await until(fixture, () => host.querySelectorAll('ocu-decision-row').length === 5);
    expect(host.querySelectorAll('ocu-decision-row')).toHaveLength(5);
    expect(words(one(host, 'ocu-decision-count h1'))).toBe('5 decisions');
  });
});
