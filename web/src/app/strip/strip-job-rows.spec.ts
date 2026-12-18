import { TestBed } from '@angular/core/testing';
import { describe, expect, it, vi } from 'vitest';

import { Rows } from '../../generated/api';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { JOB, LIST, all, confirmOf, deferred, jobRow, linkOf, one, rows, served, settle, stripWith, stubs, testStep, useStripHooks, words } from './strip.spec-setup';

// Tier 1 of the opening of a job's rows by the link and by the row, and the guide's record of an opening. The shared stubs and helpers
// are in strip.spec-setup.ts. Under jsdom, which applies no component stylesheet; how it looks is the gallery's check in Chromium
// (web/components/strip.spec.ts).

useStripHooks();

describe('opening the rows of a job', () => {
  it('opens by the link: one getJobRows, the as-of line first, the table, aria-expanded and aria-controls naming the region', async () => {
    const { fixture, host } = await stripWith();
    const row = jobRow(host, JOB);
    linkOf(row).click();
    await settle(fixture);
    expect(stubs.getJobRows).toHaveBeenCalledTimes(1);
    expect(stubs.getJobRows).toHaveBeenCalledWith(JOB);
    expect(linkOf(row).getAttribute('aria-expanded')).toBe('true');
    const region = one(row, `#${linkOf(row).getAttribute('aria-controls')}`);
    expect(region.id).toBe(`job-rows-${JOB}`);
    expect(Array.from(region.children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-status', 'p', 'div']);
    expect(words(one(region, '.as-of'))).toContain('Friday, December 11, 2026');
    const lines = all(region, 'tbody tr:not(.note-row)').map((line) => words(one(line, 'th')));
    expect(lines[0]).toBe('7 lots');
    expect(lines).toHaveLength(9);
    expect(lines.at(-1)).toBe('Gift Basket & Wrap SetLeft out');
    expect(one(region, '.box').classList.contains('bare')).toBe(true);
    expect(one(row, 'ocu-figure-rows').querySelector('ocu-figure-link')).toBeNull();
  });

  it('opens by a press on the title, the figures or the muted sentence, and a second press on the row or the link closes it', async () => {
    const { fixture, host } = await stripWith();
    const row = jobRow(host, JOB);
    for (const part of ['.title', '.figures', '.sentence']) {
      one(row, part).click();
      await settle(fixture);
      expect(linkOf(row).getAttribute('aria-expanded'), part).toBe('true');
      one(row, part).click();
      await settle(fixture);
      expect(linkOf(row).getAttribute('aria-expanded'), part).toBe('false');
    }
    expect(stubs.getJobRows).toHaveBeenCalledTimes(3);
    linkOf(row).click();
    await settle(fixture);
    expect(linkOf(row).getAttribute('aria-expanded')).toBe('true');
    linkOf(row).click();
    await settle(fixture);
    expect(linkOf(row).getAttribute('aria-expanded')).toBe('false');
    expect(row.querySelector('table')).toBeNull();
  });

  it('says the served hide words on the link while the rows are open, and the served label again once they close', async () => {
    const answer = served('mustShip');
    const link = answer.data.jobs[0].rows;
    if (link === null) throw new Error('the job has no rows link');
    link.hideLabel = 'Hide the lots';
    const { fixture, host } = await stripWith(answer);
    const row = jobRow(host, JOB);
    expect(words(linkOf(row))).toBe('See the lots');
    linkOf(row).click();
    await settle(fixture);
    expect(words(linkOf(row))).toBe('Hide the lots');
    linkOf(row).click();
    await settle(fixture);
    expect(words(linkOf(row))).toBe('See the lots');
  });

  it('opens the pack-first list like a job', async () => {
    const { fixture, host } = await stripWith();
    one(jobRow(host, LIST), '.title').click();
    await settle(fixture);
    expect(stubs.getJobRows).toHaveBeenCalledWith(LIST);
    expect(jobRow(host, LIST).querySelector('table')).not.toBeNull();
  });

  it('keeps the open state under a press on Confirm and under a press inside the opened table', async () => {
    const { fixture, host } = await stripWith();
    const row = jobRow(host, JOB);
    linkOf(row).click();
    await settle(fixture);
    one(row, 'table th').click();
    one(row, '.as-of').click();
    await settle(fixture);
    expect(linkOf(row).getAttribute('aria-expanded')).toBe('true');
    confirmOf(row)!.click();
    await settle(fixture);
    expect(linkOf(row).getAttribute('aria-expanded')).toBe('true');
    linkOf(row).click();
    await settle(fixture);
    confirmOf(row)!.click();
    await settle(fixture);
    expect(linkOf(row).getAttribute('aria-expanded')).toBe('false');
    expect(stubs.getJobRows).toHaveBeenCalledTimes(1);
  });

  it('shows the failure notice in the region when the rows fail, retries only getJobRows, and reports nothing until the rows answer', async () => {
    const { fixture, host } = await stripWith();
    const guide = TestBed.inject(Guide);
    const row = jobRow(host, JOB);
    stubs.getJobRows.mockImplementationOnce(() => Promise.reject(new Error('down')));
    linkOf(row).click();
    await settle(fixture);
    expect(stubs.getJobRows).toHaveBeenCalledTimes(1);
    expect(one(row, '.region ocu-failure-notice')).toBeTruthy();
    expect(guide.done()[testStep.id]).toBeUndefined();
    one(row, '.region ocu-failure-notice button').click();
    await settle(fixture);
    expect(stubs.getJobRows).toHaveBeenCalledTimes(2);
    expect(stubs.getStrip).toHaveBeenCalledTimes(1);
    expect(row.querySelector('ocu-failure-notice')).toBeNull();
    expect(row.querySelector('table')).not.toBeNull();
    expect(guide.done()[testStep.id]?.detail).toEqual({ uid: JOB, title: 'Remove expired stock' });
  });

  it('shows the progress line in the region while the rows load', async () => {
    const { fixture, host } = await stripWith();
    const pending = deferred<{ data: Rows }>();
    stubs.getJobRows.mockReturnValue(pending.promise);
    linkOf(jobRow(host, JOB)).click();
    await settle(fixture);
    expect(all(jobRow(host, JOB), '.region ocu-progress-line')).toHaveLength(1);
    pending.resolve(structuredClone(rows.jobRows));
    await settle(fixture);
    expect(jobRow(host, JOB).querySelector('ocu-progress-line')).toBeNull();
  });
});

describe('the guide', () => {
  it('marks the job-rows-open step done with the uid and the title once the rows have answered, and not before', async () => {
    const { fixture, host } = await stripWith();
    const guide = TestBed.inject(Guide);
    const pending = deferred<{ data: Rows }>();
    stubs.getJobRows.mockReturnValue(pending.promise);
    linkOf(jobRow(host, JOB)).click();
    await settle(fixture);
    expect(guide.done()[testStep.id]).toBeUndefined();
    pending.resolve(structuredClone(rows.jobRows));
    await settle(fixture);
    expect(guide.done()[testStep.id]?.detail).toEqual({ uid: JOB, title: 'Remove expired stock' });
  });

  it('reports nothing for rows that answer after Sam has closed them', async () => {
    const { fixture, host } = await stripWith();
    const guide = TestBed.inject(Guide);
    const pending = deferred<{ data: Rows }>();
    stubs.getJobRows.mockReturnValue(pending.promise);
    const link = linkOf(jobRow(host, JOB));
    link.click();
    await settle(fixture);
    link.click();
    await settle(fixture);
    pending.resolve(structuredClone(rows.jobRows));
    await settle(fixture);
    expect(guide.done()[testStep.id]).toBeUndefined();
  });

  it('reports once per opening: a version reload of open rows reports nothing, a later opening reports again', async () => {
    const { fixture, host } = await stripWith();
    const guide = TestBed.inject(Guide);
    const report = vi.spyOn(guide, 'report');
    const row = jobRow(host, JOB);
    linkOf(row).click();
    await settle(fixture);
    stubs.frame.version.set('2-0');
    await settle(fixture);
    expect(stubs.getJobRows).toHaveBeenCalledTimes(2);
    expect(report).toHaveBeenCalledTimes(1);
    expect(report).toHaveBeenCalledWith(GUIDE_EVENT.jobRowsOpen, { uid: JOB, title: 'Remove expired stock' });
    linkOf(row).click();
    await settle(fixture);
    linkOf(row).click();
    await settle(fixture);
    expect(report).toHaveBeenCalledTimes(2);
  });
});
