import { readFileSync } from 'node:fs';
import { join } from 'node:path';

import { expect, test } from '@playwright/test';

import { APPROVE_NOTICE_MS, LARGEST_APPROVE_NOTICE_MS, NAMED, approveNoticeMs, fill, guideTerms, wordsOnPage } from './guide-route';

// The size-aware bound of the route specs' Approve (Story 35.2, DW-707; NFR-8 as amended by owner decision U-245): 20 s from agreeing
// to the result notice for the 172-line stop buying all lines (NAMED), 10 s for every other decision. These checks need no stack and no
// OCD_SCREEN_* variable: they read the helper's exports and its source, so they run in every run of the whole browser folder. Like every
// importer of the helper, they need python3 for ci/catalogs.py dump, run from web/ (or with OCD_ROOT set).

// The hidden-guide scan reads "task" as a contest word, but the product's own phrase "workflow task" ends the issue line a decision's
// page and a log entry carry. The scan takes that one phrase out of those lines (the four catalog sentences, in a p.issue) and nothing else.
// The function is pure, so these checks need no stack and no page. They are steps of the first test below, so that this file's test count
// stays the count the README states.
const GUID = 'F83D469A-F507-11F1-97EE-52C4903992DA';
const lines = {
  open: fill('decision-detail.issue.open', { issue: GUID }),
  settled: fill('decision-detail.issue.settled', { issue: GUID }),
  failed: fill('decision-detail.issue.failed', { issue: GUID }),
  log: fill('log.entry.issue', { issue: GUID }),
};
const terms = guideTerms();
// The page text as the scan reads it: whitespace as single spaces, lower case.
const lower = (text: string): string => text.replace(/\s+/g, ' ').trim().toLowerCase();
const scan = (before: string, issue: string | null, after = '', onIssue?: string[]): string[] =>
  wordsOnPage(lower(`${before} ${issue ?? ''} ${after}`), (onIssue ?? (issue === null ? [] : [issue])).map(lower), terms);

test.describe('the Approve notice bound of the guide route', () => {
  test('stop buying all lines has the owner\'s 20 s, every other decision NFR-8\'s 10 s, and the hidden-guide scan reads the issue line as the product\'s', async () => {
    expect(LARGEST_APPROVE_NOTICE_MS).toBe(20_000);
    expect(APPROVE_NOTICE_MS).toBe(10_000);
    expect(NAMED).toBe('stop-buying__all');
    expect(approveNoticeMs(NAMED)).toBe(20_000);
    for (const uid of ['remove-expired-stock__all', 'stop-buying__line', 'stop-buying__all2', '', 'STOP-BUYING__ALL']) {
      expect(approveNoticeMs(uid), `the bound of "${uid}"`).toBe(10_000);
    }
    await test.step('the four approved sentences, each alone in a p.issue, read as clean', () => {
      for (const [name, line] of Object.entries(lines)) {
        // The failed sentence holds no "task"; the other three end with the phrase.
        expect(line.toLowerCase().includes('workflow task.'), `the ${name} sentence holds the phrase`).toBe(name !== 'failed');
        expect(scan('Home Decisions', line), `the ${name} sentence`).toEqual([]);
      }
    });
    await test.step('the phrase is read as the product\'s only in a p.issue line', () => {
      // The same page text with no p.issue element: "task" is a contest word.
      expect(wordsOnPage(lower(`Home ${lines.open}`), [], terms)).toEqual(['task']);
      expect(scan('Home', lines.open, '', [])).toEqual(['task']);
      // "workflow task" elsewhere on the page, next to the issue line.
      expect(scan('A workflow task.', lines.open)).toEqual(['task']);
      expect(scan('Home', lines.open, 'The workflow task.')).toEqual(['task']);
      // A p.issue whose text is not one of the four sentences is not exempt.
      expect(scan('Home', 'Raised as issue X, and its workflow task.')).toEqual(['task']);
      expect(scan('Home', `${lines.open} Task.`)).toEqual(['task']);
      // Extra text after an approved sentence, with no "task" of its own, still takes the exemption from the whole line.
      expect(scan('Home', `${lines.open} Done.`)).toEqual(['task']);
      expect(scan('Home', `${lines.settled} See its workflow task.`)).toEqual(['task']);
    });
    await test.step('a "task" outside the issue line is still a contest word', () => {
      expect(scan('Task 1', lines.open)).toEqual(['task']);
      expect(scan('Home', lines.log, 'task check')).toEqual(['task']);
      expect(scan('Home', lines.failed, 'Task 4')).toEqual(['task']);
      expect(scan('Home', null, 'the contest')).toEqual(['contest']);
      expect(scan('See the README', lines.settled)).toEqual(['readme']);
    });
    await test.step('a guide word inside or beside the issue line is still red', () => {
      // A guide word without "task" in it, so that finding it is not finding the contest's word.
      const word = terms.find((term) => !term.includes('task')) ?? '';
      expect(word, 'the guide has a word').not.toBe('');
      // An intact sentence with no "task" in it (the failed one), the guide word beside it or as extra text in its p.issue.
      expect(scan(word, lines.failed)).toContain(word);
      expect(scan('Home', lines.failed, word)).toContain(word);
      expect(scan('Home', `${lines.failed} ${word}`)).toContain(word);
      expect(scan('Home', `${word} ${lines.failed}`)).toContain(word);
      // An intact sentence that holds the phrase: the guide word beside it is the only word found, "task" is not.
      for (const found of [scan(word, lines.open), scan('Home', lines.settled, word)]) {
        expect(found).toContain(word);
        expect(found).not.toContain('task');
      }
      // Extra text in the p.issue takes the exemption away.
      expect(scan('Home', `${lines.log} Task 1`)).toEqual(['task']);
      expect(scan('Home', lines.open.replace('its workflow task.', `its workflow task, ${word}.`))).toContain(word);
      // An approved sentence whose one-word id holds a contest word: only the phrase is read out, the id's word is still found.
      expect(scan('Home', fill('decision-detail.issue.open', { issue: 'README-0001' }))).toEqual(['readme']);
      expect(scan('Home', fill('log.entry.issue', { issue: 'TASK-0001' }))).toEqual(['task']);
    });
    await test.step('the exemption is one occurrence for each p.issue line and needs an id of one token', () => {
      // The same sentence on the page outside any p.issue keeps its "task"; two p.issue lines free two occurrences.
      expect(wordsOnPage(lower(`${lines.open} ${lines.open}`), [lower(lines.open)], terms)).toEqual(['task']);
      expect(wordsOnPage(lower(`${lines.open} ${lines.open}`), [lower(lines.open), lower(lines.open)], terms)).toEqual([]);
      const other = fill('log.entry.issue', { issue: '3A0D5E7C-0000-4000-8000-000000000001' });
      expect(wordsOnPage(lower(`${lines.log} ${other}`), [lower(lines.log), lower(other)], terms)).toEqual([]);
      expect(wordsOnPage(lower(`${lines.log} ${other}`), [lower(lines.log)], terms)).toEqual(['task']);
      // An id of two words, or none, is not an issue sentence.
      expect(scan('Home', fill('log.entry.issue', { issue: 'F83D 469A' }))).toEqual(['task']);
      expect(scan('Home', fill('log.entry.issue', { issue: '' }))).toEqual(['task']);
    });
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
