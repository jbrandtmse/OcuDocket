import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { expect, test } from '@playwright/test';

import { APPROVE_NOTICE_MS, LARGEST_APPROVE_NOTICE_MS, NAMED, approveNoticeMs } from './guide-route';

// The size-aware bound of the route specs' Approve (Story 35.2, DW-707; NFR-8 as amended by owner decision U-245): 20 s from agreeing
// to the result notice for the 172-line stop buying all lines (NAMED), 10 s for every other decision. These checks need no stack and no
// OCD_SCREEN_* variable: they read the helper's exports and its source, so they run in every run of the whole browser folder. Like every
// importer of the helper, they need python3 for ci/catalogs.py dump, run from web/ (or with OCD_ROOT set).

test.describe('the Approve notice bound of the guide route', () => {
  test('stop buying all lines has the owner\'s 20 s and every other decision NFR-8\'s 10 s', () => {
    expect(LARGEST_APPROVE_NOTICE_MS).toBe(20_000);
    expect(APPROVE_NOTICE_MS).toBe(10_000);
    expect(NAMED).toBe('stop-buying__all');
    expect(approveNoticeMs(NAMED)).toBe(20_000);
    for (const uid of ['remove-expired-stock__all', 'stop-buying__line', 'stop-buying__all2', '', 'STOP-BUYING__ALL']) {
      expect(approveNoticeMs(uid), `the bound of "${uid}"`).toBe(10_000);
    }
  });

  test('approve() takes the bound from the served decision and counts the wait from agreeing', () => {
    const source = readFileSync(join(__dirname, 'guide-route.ts'), 'utf8');
    const approve = source.slice(source.indexOf('export async function approve('));
    const body = approve.slice(0, approve.indexOf('\n}\n'));
    // The bound comes from the uid of the decision served, before the agree click, and the wait is what is left of it since `agreed`.
    expect(body).toContain('const limit = approveNoticeMs(detail.uid);');
    expect(body.indexOf('const agreed = Date.now();')).toBeGreaterThan(body.indexOf('const limit = approveNoticeMs(detail.uid);'));
    expect(body.indexOf('const agreed = Date.now();')).toBeLessThan(body.indexOf("ocu-button-primary button').click()"));
    expect(body).toContain('timeout: Math.max(1, limit - (Date.now() - agreed))');
    // The time prints once, in the finally of that one wait, so a failed wait still prints it.
    expect(body.match(/guide_route_approve_seconds=/g)).toHaveLength(1);
    expect(body).toMatch(/try \{\s*await expect\(notice\)\.toBeVisible\(\{ timeout: Math\.max\(1, limit - \(Date\.now\(\) - agreed\)\) \}\);\s*\} finally \{\s*console\.log\(`guide_route_approve_seconds=/);
    // No literal 10 s bound is left in the wait.
    expect(body).not.toMatch(/10_000|10000/);
  });
});
