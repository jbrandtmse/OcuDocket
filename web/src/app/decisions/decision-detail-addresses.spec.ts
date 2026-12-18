import { Location } from '@angular/common';
import { TestBed } from '@angular/core/testing';
import { describe, expect, it, vi } from 'vitest';

import { ApiError, Decision } from '../../generated/api';
import { strings } from '../../generated/strings';
import { GUIDE_EVENT } from '../guide/events';
import { api, deferred, frame, guide, one, open, openAt, served, settle, useDecisionDetailHooks, words } from './decision-detail.spec-setup';

// Tier 1 of the opened decision's addresses: a decision that has left the list, a failed load, the guide event, and the view across
// another address or an address that changes while the view stays. The shared stubs and helpers are in decision-detail.spec-setup.ts.
// Under jsdom, which applies no component stylesheet; how it looks is the gallery's check in Chromium (web/components/decision-detail.spec.ts).

useDecisionDetailHooks();

describe('a decision that has left the list', () => {
  it('opens the home view with banner 3 and leaves no failure notice when the first load answers not-found', async () => {
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(404, 'not-found')));
    const { host, router } = await openAt('gone__all', 'A title');
    expect(frame.notAvailable).toHaveBeenCalledTimes(1);
    expect(router.url).toBe('/');
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(host.querySelector('ocu-decision-view')).toBeNull();
  });

  it('does the same when a refetch answers not-found', async () => {
    const { fixture, host, router } = await open('open');
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(404, 'not-found')));
    frame.version.set('1-1');
    await settle(fixture);
    await settle(fixture);
    expect(frame.notAvailable).toHaveBeenCalledTimes(1);
    expect(router.url).toBe('/');
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(host.querySelector('ocu-decision-detail')).toBeNull();
  });

  it('puts the home view in the place of the gone address in the history, so that Back does not lead to it again', async () => {
    const { fixture, router } = await open('open');
    const location = TestBed.inject(Location);
    const pushed = vi.spyOn(location, 'go');
    const replaced = vi.spyOn(location, 'replaceState');
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(404, 'not-found')));
    frame.version.set('1-1');
    await settle(fixture);
    await settle(fixture);
    expect(router.url).toBe('/');
    expect(pushed).not.toHaveBeenCalled();
    expect(replaced).toHaveBeenCalled();
  });

  it('raises no banner and moves no one when a not-found answer comes after the reader has left the view', async () => {
    const first = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => first.promise);
    const { fixture, host, router } = await openAt('stop-buying__all', 'A title', false);
    await router.navigateByUrl('/');
    await settle(fixture);
    expect(host.querySelector('ocu-decision-view')).toBeNull();
    const navigate = vi.spyOn(router, 'navigateByUrl');
    first.reject(new ApiError(404, 'not-found'));
    await settle(fixture);
    expect(frame.notAvailable).not.toHaveBeenCalled();
    expect(navigate).not.toHaveBeenCalled();
  });

  it('is not sent home by a not-found answer that a later load of the same address has overtaken', async () => {
    const first = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => first.promise);
    const { fixture, host, router } = await openAt('stop-buying__all', 'A title', false);
    api.getDecision.mockImplementation(() => Promise.resolve(served('open')));
    frame.version.set('1-1');
    await settle(fixture);
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
    first.reject(new ApiError(404, 'not-found'));
    await settle(fixture);
    expect(frame.notAvailable).not.toHaveBeenCalled();
    expect(router.url).toBe('/decisions/stop-buying__all');
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
  });

  it('treats any other failed answer as a failed load, not as a decision that is gone', async () => {
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(404, 'unknown-part')));
    const { host, router } = await openAt('stop-buying__all', 'A title');
    expect(frame.notAvailable).not.toHaveBeenCalled();
    expect(router.url).toBe('/decisions/stop-buying__all');
    expect(host.querySelector('ocu-failure-notice')).not.toBeNull();
  });
});

describe('a failed load', () => {
  for (const [how, failure] of [['a 500 answer', () => new ApiError(500, 'internal')], ['a refused connection', () => new TypeError('Failed to fetch')]] as const) {
    it(`keeps the title and shows the failure notice with no decision-log pointer after ${how}, and Try again loads once more`, async () => {
      api.getDecision.mockImplementationOnce(() => Promise.reject(failure()));
      const { fixture, host } = await openAt('stop-buying__all', 'Stop buying parts that are already covered');
      expect(words(one(host, 'h1'))).toBe('Stop buying parts that are already covered');
      const notice = one(host, 'ocu-failure-notice');
      expect(words(notice)).toContain(strings['shell.failure.message']);
      expect(words(notice)).not.toContain(strings['shell.failure.no-answer']);
      expect(notice.querySelector('a')).toBeNull();
      expect(host.querySelector('ocu-decision-detail')).toBeNull();
      expect(guide.report).not.toHaveBeenCalled();
      expect(frame.notAvailable).not.toHaveBeenCalled();
      api.getDecision.mockImplementation(() => Promise.resolve(served('open')));
      one(notice, 'button').click();
      await settle(fixture);
      expect(api.getDecision).toHaveBeenCalledTimes(2);
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
      expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
      expect(guide.report).toHaveBeenCalledTimes(1);
    });
  }
});

describe('the guide event', () => {
  for (const [name, state, hasNotes] of [['open', 'open', true], ['settled', 'settled', true], ['failed', 'failed', true], ['withNotes', 'open', true]] as const) {
    it(`reports decision-open once for the first ${name} answer, with its uid, title, state and whether it has notes`, async () => {
      const answer = served(name);
      await open(name);
      expect(guide.report).toHaveBeenCalledTimes(1);
      expect(guide.report).toHaveBeenCalledWith(GUIDE_EVENT.decisionOpen, { uid: answer.data.uid, title: answer.data.title, state, hasNotes });
    });
  }

  it('reports hasNotes false for a decision with no note anywhere', async () => {
    const answer = served('open');
    for (const option of answer.data.options) option.notes = [];
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    await openAt('stop-buying__all', null);
    expect(guide.report).toHaveBeenCalledWith('decision-open', { uid: 'stop-buying__all', title: answer.data.title, state: 'open', hasNotes: false });
  });

  it('reports hasNotes true for a decision whose only note stands on a fact', async () => {
    const answer = served('withNotes');
    for (const option of answer.data.options) option.notes = [];
    expect(answer.data.facts.some((fact) => fact.notes.length > 0)).toBe(true);
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    await openAt(answer.data.uid, null);
    expect(guide.report).toHaveBeenCalledWith('decision-open', { uid: answer.data.uid, title: answer.data.title, state: 'open', hasNotes: true });
  });

  it('does not report again on a refetch', async () => {
    const { fixture } = await open('open');
    frame.version.set('1-1');
    await settle(fixture);
    frame.version.set('1-2');
    await settle(fixture);
    expect(api.getDecision).toHaveBeenCalledTimes(3);
    expect(guide.report).toHaveBeenCalledTimes(1);
  });
});

describe('another address of the same view', () => {
  it('loads the decision the new address names, and shows nothing of the old one meanwhile', async () => {
    const { fixture, host, router } = await open('open');
    const next = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => next.promise);
    await router.navigateByUrl('/decisions/shipping-rule__all');
    await settle(fixture);
    expect(api.getDecision).toHaveBeenLastCalledWith('shipping-rule__all');
    expect(host.querySelector('ocu-decision-detail')).toBeNull();
    expect(host.querySelector('ocu-progress-line')).not.toBeNull();
    next.resolve(served('settled'));
    await settle(fixture);
    expect(words(one(host, 'h1'))).toBe('Keep or relax the 3-week shipping rule');
    expect(guide.report).toHaveBeenCalledTimes(2);
  });
});

describe('an address that changes while the view stays', () => {
  it('shows no title of the first decision over the next one while it loads', async () => {
    const { fixture, host, router } = await open('open', 'Stop buying parts that are already covered');
    expect(words(one(host, 'h1'))).toBe('Stop buying parts that are already covered');
    const next = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => next.promise);
    await router.navigateByUrl('/decisions/shipping-rule__all');
    await settle(fixture);
    expect(words(one(host, 'h1'))).toBe('');
    next.resolve(served('settled'));
    await settle(fixture);
    expect(words(one(host, 'h1'))).toBe('Keep or relax the 3-week shipping rule');
  });

  it('shows the loading line, not the failure notice of the first address, while the next one loads', async () => {
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(500, 'internal')));
    const { fixture, host, router } = await openAt('stop-buying__all', 'A title');
    expect(host.querySelector('ocu-failure-notice')).not.toBeNull();
    const next = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => next.promise);
    await router.navigateByUrl('/decisions/shipping-rule__all');
    await settle(fixture);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(host.querySelector('ocu-progress-line')).not.toBeNull();
    next.resolve(served('settled'));
    await settle(fixture);
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
  });

  it('is not sent home by a not-found answer of the address it has left', async () => {
    const first = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => first.promise);
    const { fixture, host, router } = await openAt('stop-buying__all', 'A title', false);
    api.getDecision.mockImplementation(() => Promise.resolve(served('settled')));
    await router.navigateByUrl('/decisions/shipping-rule__all');
    await settle(fixture);
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
    first.reject(new ApiError(404, 'not-found'));
    await settle(fixture);
    expect(frame.notAvailable).not.toHaveBeenCalled();
    expect(router.url).toBe('/decisions/shipping-rule__all');
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
  });
});
