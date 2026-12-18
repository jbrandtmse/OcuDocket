import { TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { decisionAnswers, pressAnswers, readContract } from '../../../tools/contract-examples.mjs';
import { packListAnswer } from '../../../tools/pack-list-fixture.mjs';
import type { Decision } from '../../generated/api';
import { routes as logRoutes } from '../log/routes';
import { ApprovePress } from './approve-press';
import { ApproveNoticeComponent } from './approve-notice.component';
import { all, api, frame, one, served, settle, useDecisionDetailHooks, words } from './decision-detail.spec-setup';

// Tier 1 of the whole hand-off from the result notice to the log: one `provideRouter` holds the notice's view and the log's routes, the
// press is a real one, the link is pressed and the router makes the navigation (nothing here spies on `navigateByUrl`). The log opens
// at that entry with its pack list open: the state the link carries is the state the log reads. Under jsdom.

useDecisionDetailHooks();

const answer = packListAnswer();
const ENTRY = answer.data[0].id;
const listLogEntries = vi.fn();
Object.assign(api, { listLogEntries });

beforeEach(() => {
  frame.features.set(['decisions', 'log']);
  Object.defineProperty(Element.prototype, 'scrollIntoView', { configurable: true, writable: true, value: vi.fn() });
  vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
  const presses = pressAnswers(readContract('decisions'));
  api.approveDecision.mockImplementation(() => Promise.resolve({ data: { ...structuredClone(presses.applied).data, logEntry: ENTRY } }));
  const settled = structuredClone(decisionAnswers(readContract('decisions')).settled) as { data: Record<string, unknown> };
  settled.data['logEntry'] = ENTRY;
  settled.data['record'] = answer.data[0].record;
  api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(settled) as unknown as { data: Decision }));
  listLogEntries.mockImplementation(() => Promise.resolve(structuredClone(answer)));
});

describe('the result notice hands the pack list to the log', () => {
  it('"See the pack list" navigates the real router to /log, and the log opens that entry\'s list', async () => {
    TestBed.inject(Router).resetConfig([{ path: '', component: ApproveNoticeComponent }, ...logRoutes]);
    const harness = await RouterTestingHarness.create();
    await harness.navigateByUrl('/');
    await settle(harness.fixture);
    const decision = served('open').data;
    const option = decision.options.find((candidate) => !candidate.asksFirst);
    if (option === undefined) throw new Error('the open decision has no option that asks nothing first');
    TestBed.inject(ApprovePress).approve(decision, option.id);
    for (let round = 0; round < 4; round += 1) await settle(harness.fixture);
    const host = harness.fixture.nativeElement as HTMLElement;
    const links = all(host, 'ocu-result-notice a');
    expect(links.map(words)).toEqual(['See it in the decision log', 'See the pack list']);

    links[1].click();
    for (let round = 0; round < 6; round += 1) await settle(harness.fixture);

    expect(TestBed.inject(Router).url).toBe('/log');
    expect(host.querySelector('ocu-approve-notice')).toBeNull();
    expect(listLogEntries).toHaveBeenCalledTimes(1);
    const row = one(host, `ocu-log-entry[data-entry="${ENTRY}"]`);
    expect(one(row, 'ocu-pack-list button[aria-expanded]').getAttribute('aria-expanded')).toBe('true');
    expect(all(row, 'ocu-pack-list tr.line')).toHaveLength(answer.data[0].record?.packList?.lines.length ?? -1);
    expect(all(host, 'ocu-log-entry button[aria-expanded="true"]')).toHaveLength(1);
  });

  it('the plain link to the log carries no state, so the log opens nothing', async () => {
    TestBed.inject(Router).resetConfig([{ path: '', component: ApproveNoticeComponent }, ...logRoutes]);
    const harness = await RouterTestingHarness.create();
    await harness.navigateByUrl('/');
    await settle(harness.fixture);
    const decision = served('open').data;
    const option = decision.options.find((candidate) => !candidate.asksFirst);
    if (option === undefined) throw new Error('the open decision has no option that asks nothing first');
    TestBed.inject(ApprovePress).approve(decision, option.id);
    for (let round = 0; round < 4; round += 1) await settle(harness.fixture);
    const host = harness.fixture.nativeElement as HTMLElement;

    all(host, 'ocu-result-notice a')[0].click();
    for (let round = 0; round < 6; round += 1) await settle(harness.fixture);

    expect(TestBed.inject(Router).url).toBe('/log');
    expect(one(host, `ocu-log-entry[data-entry="${ENTRY}"] ocu-pack-list button[aria-expanded]`).getAttribute('aria-expanded')).toBe('false');
    expect(all(host, 'table')).toHaveLength(0);
  });
});
