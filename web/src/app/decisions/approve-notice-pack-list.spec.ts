import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { packList } from '../../../tools/pack-list-fixture.mjs';
import { decisionAnswers, pressAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { ApiError, Decision } from '../../generated/api';
import { ChangedFigures } from '../shell/changed-figures';
import { ApprovePress } from './approve-press';
import { ApproveNoticeComponent } from './approve-notice.component';
import { all, api, deferred, frame, one, served, settle, useDecisionDetailHooks, words } from './decision-detail.spec-setup';

// Tier 1 of the notice's "See the pack list": after an applied Approve the notice reads the settled decision, and when its log entry
// holds a pack list it shows the link after "See it in the decision log"; the link opens the log with the entry's id in the
// navigation state. Without a pack list, with another log entry, with a failed read, without the `log` feature and after a refused press
// there is no such link, and a failed read changes nothing. The real ApprovePress, HomeNotice and ChangedFigures stand under the notice;
// the API is the shared stub. Under jsdom, which applies no component stylesheet.

useDecisionDetailHooks();

const LOG_ENTRY = 'log-0009';
const presses = pressAnswers(readContract('decisions'));
const settledWith = (overrides: Record<string, unknown>): { data: Decision } => {
  const answer = structuredClone(decisionAnswers(readContract('decisions')).settled) as { data: Record<string, unknown> };
  answer.data['logEntry'] = LOG_ENTRY;
  Object.assign(answer.data, overrides);
  return answer as unknown as { data: Decision };
};
const withPackList = (): { data: Decision } => settledWith({ record: { packList: packList() } });

let scrolled: ReturnType<typeof vi.spyOn>;

beforeEach(() => {
  frame.features.set(['decisions', 'log']);
  scrolled = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
  api.approveDecision.mockImplementation(() => Promise.resolve({ data: { ...structuredClone(presses.applied).data, logEntry: LOG_ENTRY } }));
});

/** The notice on screen, and the press of the option that asks nothing first. */
async function pressed(): Promise<{ fixture: ComponentFixture<ApproveNoticeComponent>; host: HTMLElement }> {
  const fixture = TestBed.createComponent(ApproveNoticeComponent);
  await settle(fixture);
  const decision = served('open').data;
  const option = decision.options.find((candidate) => !candidate.asksFirst);
  if (option === undefined) throw new Error('the open decision has no option that asks nothing first');
  TestBed.inject(ApprovePress).approve(decision, option.id);
  for (let round = 0; round < 4; round += 1) await settle(fixture);
  return { fixture, host: fixture.nativeElement as HTMLElement };
}

const linksOf = (host: HTMLElement): string[] => all(host, 'ocu-result-notice a').map(words);

describe('the result notice and the pack list', () => {
  it('SHOWS "See the pack list" after "See it in the decision log" when the settled decision holds one, and reads it once', async () => {
    api.getDecision.mockImplementation(() => Promise.resolve(withPackList()));
    const { host } = await pressed();
    expect(linksOf(host)).toEqual(['See it in the decision log', 'See the pack list']);
    expect(all(host, 'ocu-result-notice a').map((link) => link.getAttribute('href'))).toEqual(['#/log', '#/log']);
    expect(api.getDecision).toHaveBeenCalledTimes(1);
    expect(api.getDecision).toHaveBeenCalledWith(served('open').data.uid);
  });

  it('OPENS the log at that entry: pressing it navigates to /log with the entry id in the state, and the address is not the carrier', async () => {
    api.getDecision.mockImplementation(() => Promise.resolve(withPackList()));
    const { fixture, host } = await pressed();
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl').mockResolvedValue(true);
    all(host, 'ocu-result-notice a')[1].click();
    await settle(fixture);
    expect(navigate).toHaveBeenCalledTimes(1);
    const [target, extras] = navigate.mock.calls[0];
    expect(TestBed.inject(Router).serializeUrl(target as never)).toBe('/log');
    expect(extras?.state).toEqual({ packList: LOG_ENTRY });
    navigate.mockClear();
    all(host, 'ocu-result-notice a')[0].click();
    await settle(fixture);
    expect(navigate.mock.calls[0][1]?.state).toBeUndefined();
  });

  it('NO PACK LIST: a settled decision whose record holds none (an empty record, a JSON null, none at all) gets no link and the log link as before', async () => {
    for (const answer of [settledWith({ record: {} }), settledWith({ record: { packList: null } }), settledWith({})]) {
      api.getDecision.mockReset();
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
      const { host } = await pressed();
      expect(api.getDecision).toHaveBeenCalledTimes(1);
      expect(linksOf(host)).toEqual(['See it in the decision log']);
      TestBed.inject(ChangedFigures).actionStarted();
    }
  });

  it('ANOTHER ENTRY: a settled read that names another log entry gets no link', async () => {
    api.getDecision.mockImplementation(() => Promise.resolve(settledWith({ logEntry: 'log-0001', record: { packList: packList() } })));
    const { host } = await pressed();
    expect(api.getDecision).toHaveBeenCalledTimes(1);
    expect(linksOf(host)).toEqual(['See it in the decision log']);
  });

  it('NOT SETTLED: a read that answers an open decision, with the matching log entry and a pack list, gets no link: only its state refuses it', async () => {
    const open = { data: { ...served('open').data, logEntry: LOG_ENTRY, record: { packList: packList() } } } as unknown as { data: Decision };
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(open)));
    const { host } = await pressed();
    expect(api.getDecision).toHaveBeenCalledTimes(1);
    expect(linksOf(host)).toEqual(['See it in the decision log']);
  });

  it('A FAILED READ is swallowed: the notice is unchanged and nothing is shown of it', async () => {
    api.getDecision.mockImplementation(() => Promise.reject(new ApiError(500, 'internal')));
    const { host } = await pressed();
    expect(api.getDecision).toHaveBeenCalledTimes(1);
    expect(linksOf(host)).toEqual(['See it in the decision log']);
    expect(host.querySelector('ocu-failure-notice')).toBeNull();
    expect(words(one(host, 'ocu-result-notice'))).toContain('You canceled 172 purchase order lines.');
  });

  it('NO LOG FEATURE: with `log` not listed there is no link of either kind, and the decision is not read', async () => {
    frame.features.set(['decisions']);
    api.getDecision.mockImplementation(() => Promise.resolve(withPackList()));
    const { host } = await pressed();
    expect(linksOf(host)).toEqual([]);
    expect(api.getDecision).not.toHaveBeenCalled();
  });

  it('A REFUSED PRESS: shows the refusal, with no link, and reads nothing', async () => {
    api.approveDecision.mockImplementation(() => Promise.reject(new ApiError(409, 'not-open')));
    api.getDecision.mockImplementation(() => Promise.resolve(withPackList()));
    const { host } = await pressed();
    expect(host.querySelector('ocu-result-notice')?.getAttribute('data-tone')).toBe('warning');
    expect(linksOf(host)).toEqual([]);
    expect(api.getDecision).not.toHaveBeenCalled();
    expect(scrolled).toHaveBeenCalled();
  });

  it('A NOTICE THAT MOVED ON: an answer to the read that arrives after another action started adds no link', async () => {
    const held = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => held.promise);
    const { fixture, host } = await pressed();
    expect(linksOf(host)).toEqual(['See it in the decision log']);
    TestBed.inject(ChangedFigures).actionStarted();
    held.resolve(withPackList());
    for (let round = 0; round < 3; round += 1) await settle(fixture);
    expect(host.querySelector('ocu-result-notice')).toBeNull();
  });
});
