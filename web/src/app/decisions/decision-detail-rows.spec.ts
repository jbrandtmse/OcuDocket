import { describe, expect, it } from 'vitest';

import { ApiError } from '../../generated/api';
import { strings } from '../../generated/strings';
import { readContract, rowsAnswers } from '../../../tools/contract-examples.mjs';
import { formatInstant } from '../shell/clock-time';
import { Opened, all, api, approveButtons, deferred, frame, one, open, served, settle, useDecisionDetailHooks, words } from './decision-detail.spec-setup';

// Tier 1 of the rows behind the main number in the opened decision (Story 11.3): the link, the opening, the rows region and its
// states. The shared stubs and helpers are in decision-detail.spec-setup.ts. Under jsdom, which applies no component stylesheet; how it
// looks is the gallery's check in Chromium (web/components/decision-detail.spec.ts).

const rowsFixtures = rowsAnswers(readContract('decisions'), readContract('strip'));
type RowsName = keyof typeof rowsFixtures;

useDecisionDetailHooks();

describe('the rows behind the main number (Story 11.3)', () => {
  /** Answers `getDecisionRows` with the named fixture once the returned gate is opened. */
  function gated(name: RowsName): { open: () => void } {
    const gate = deferred<void>();
    api.getDecisionRows.mockImplementation(async () => {
      await gate.promise;
      return structuredClone(rowsFixtures[name]);
    });
    return { open: () => gate.resolve() };
  }

  /** Answers `getDecisionRows` at once with the named fixture. */
  function answering(name: RowsName): void {
    api.getDecisionRows.mockImplementation(() => Promise.resolve(structuredClone(rowsFixtures[name])));
  }

  const rowsLink = (host: HTMLElement): HTMLElement => all(host, '.rows-line button')[0];
  const regionOf = (button: HTMLElement): HTMLElement => one(document, `#${button.getAttribute('aria-controls')}`);
  const bodyLines = (region: ParentNode): HTMLElement[] => all(region, 'tbody tr');
  const cellsOf = (line: HTMLElement): string[] => all(line, 'th, td').map(words);
  /** The words, pills and time of a first cell, in DOM order, one space apart. */
  const partsOf = (cell: HTMLElement): string => all(cell, '.words, ocu-status-pill').map(words).join(' ');

  async function press(opened: Opened, button: HTMLElement): Promise<void> {
    button.click();
    await settle(opened.fixture);
  }

  it('opens on a press: the link reads the served hide words, getDecisionRows is called once with the uid, and Loading stands right under the link, above the options', async () => {
    const gate = gated('decisionRows');
    const opened = await open('open');
    const button = rowsLink(opened.host);
    button.click();
    opened.fixture.detectChanges();
    expect(words(button)).toBe('Hide the lines');
    expect(button.getAttribute('aria-expanded')).toBe('true');
    expect(api.getDecisionRows).toHaveBeenCalledTimes(1);
    expect(api.getDecisionRows).toHaveBeenCalledWith('stop-buying__all');
    const region = regionOf(button);
    expect(words(region)).toBe(strings['shell.in-place.loading']);
    expect(button.parentElement?.nextElementSibling).toBe(region);
    expect(region.compareDocumentPosition(one(opened.host, '.options')) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    gate.open();
    await settle(opened.fixture);
    expect(api.getDecisionRows).toHaveBeenCalledTimes(1);
    expect(region.querySelector('table')).not.toBeNull();
  });

  it('keeps the closed words when the answer has no hide words, and only aria-expanded turns true', async () => {
    answering('decisionRows');
    const opened = await open('withoutHide');
    const button = rowsLink(opened.host);
    await press(opened, button);
    expect(words(button)).toBe('See the lines');
    expect(button.getAttribute('aria-expanded')).toBe('true');
    expect(regionOf(button).querySelector('table')).not.toBeNull();
  });

  it('draws the as-of line, then one real table: the head, the total first, then the rows, in the served order and as served', async () => {
    answering('decisionRows');
    const opened = await open('open');
    const button = rowsLink(opened.host);
    await press(opened, button);
    const region = regionOf(button);
    expect(words(one(region, '.as-of'))).toBe('Data as of Friday, December 11, 2026');
    expect(one(region, ':scope > ocu-status').nextElementSibling).toBe(one(region, '.as-of'));
    expect(one(region, '.as-of').compareDocumentPosition(one(region, 'table')) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    const table = one(region, 'table');
    expect(all(table, 'thead th[scope="col"]').map(words)).toEqual(['Part', 'Units', 'Value']);
    expect(bodyLines(table).map(cellsOf)).toEqual([
      ['172 lines', '48,640 units', '$343,457.50'],
      ['Peppermint Bark', '100 units', '$450.00'],
      ['Hot Cocoa Mix', '200 units', '$700.00'],
    ]);
    expect(bodyLines(table).map((line) => one(line, 'th').getAttribute('scope'))).toEqual(['row', 'row', 'row']);
    expect(bodyLines(table)[0].classList.contains('total')).toBe(true);
    expect(one(bodyLines(table)[0], 'th').classList.contains('type-body-strong')).toBe(true);
    expect(table.querySelectorAll('button, a, input, select, textarea, [tabindex], [role="button"]')).toHaveLength(0);
    expect(region.querySelectorAll('.table ocu-assumption-note, ocu-status-pill')).toHaveLength(0);
  });

  it('aligns a column of plain decimals to the right with its heading, and leaves names and dates at the left', async () => {
    answering('jobRows');
    const opened = await open('open');
    const button = rowsLink(opened.host);
    await press(opened, button);
    const table = one(regionOf(button), 'table');
    expect(all(table, 'thead th').map((heading) => heading.classList.contains('num'))).toEqual([false, false, true, true]);
    for (const line of bodyLines(table).filter((row) => !row.classList.contains('note-row'))) {
      expect(all(line, 'th, td').map((cell) => cell.classList.contains('num'))).toEqual([false, false, true, true]);
    }
  });

  it('shows no text of the rows other than as served: no markup read from it, no placeholder filled, no number formatted, no row moved', async () => {
    const odd = structuredClone(rowsFixtures.decisionRows);
    odd.data.columns = ['<b>Part</b>', 'Units {n}', 'Value'];
    odd.data.rows[1].cells[0].text = '<i>Zebra</i> {part}';
    odd.data.rows[1].cells[2].text = '$0450.0';
    odd.data.rows[2].cells[0].text = 'Apple';
    api.getDecisionRows.mockImplementation(() => Promise.resolve(structuredClone(odd)));
    const opened = await open('open');
    const button = rowsLink(opened.host);
    await press(opened, button);
    const table = one(regionOf(button), 'table');
    expect(all(table, 'thead th').map(words)).toEqual(['<b>Part</b>', 'Units {n}', 'Value']);
    expect(bodyLines(table).map((line) => cellsOf(line)[0])).toEqual(['172 lines', '<i>Zebra</i> {part}', 'Apple']);
    expect(cellsOf(bodyLines(table)[1])[2]).toBe('$0450.0');
    expect(table.querySelectorAll('b, i')).toHaveLength(0);
  });

  it('closes on a second press: the block is gone, the link reads the closed words and keeps focus', async () => {
    answering('decisionRows');
    const opened = await open('open');
    document.body.append(opened.host);
    const button = rowsLink(opened.host);
    button.focus();
    await press(opened, button);
    expect(document.activeElement).toBe(button);
    await press(opened, button);
    expect(opened.host.querySelector('.rows-line .region')).toBeNull();
    expect(words(button)).toBe('See the lines');
    expect(button.getAttribute('aria-expanded')).toBe('false');
    expect(document.activeElement).toBe(button);
  });

  for (const [cause, failure] of [
    ['answers 500', () => new ApiError(500, null)],
    ['meets a refused connection', () => new TypeError('Failed to fetch')],
  ] as const) {
    it(`shows the failure notice when the rows call ${cause}, and Try again calls it once more and draws the table`, async () => {
      api.getDecisionRows.mockRejectedValueOnce(failure());
      api.getDecisionRows.mockImplementation(() => Promise.resolve(structuredClone(rowsFixtures.decisionRows)));
      const opened = await open('open');
      const button = rowsLink(opened.host);
      await press(opened, button);
      const region = regionOf(button);
      expect(region.querySelector('ocu-failure-notice')).not.toBeNull();
      expect(region.querySelector('table')).toBeNull();
      expect(api.getDecisionRows).toHaveBeenCalledTimes(1);
      one(region, 'ocu-failure-notice button').click();
      await settle(opened.fixture);
      expect(api.getDecisionRows).toHaveBeenCalledTimes(2);
      expect(region.querySelector('ocu-failure-notice')).toBeNull();
      expect(region.querySelector('table')).not.toBeNull();
    });
  }

  it('draws a left-out row last with its pill after its words, and its note on the row right under it, at the right', async () => {
    answering('jobRows');
    const opened = await open('open');
    const button = rowsLink(opened.host);
    await press(opened, button);
    const table = one(regionOf(button), 'table');
    const lines = bodyLines(table);
    const rows = lines.filter((line) => !line.classList.contains('note-row'));
    expect(rows).toHaveLength(9);
    expect(rows[0].classList.contains('total')).toBe(true);
    expect(cellsOf(rows[0])).toEqual(['7 lots', '', '3,325 units', '$19,302.50']);
    const last = rows.at(-1) as HTMLElement;
    expect(lines.at(-2)).toBe(last);
    const first = one(last, 'th');
    expect(partsOf(first)).toBe(`Gift Basket & Wrap Set ${strings['figure-rows.row.left-out']}`);
    const pill = one(first, 'ocu-status-pill');
    expect(pill.getAttribute('data-tone')).toBe('neutral');
    expect(first.querySelector('.words')?.nextElementSibling).toBe(pill);
    expect(rows.slice(0, -1).some((line) => line.querySelector('ocu-status-pill'))).toBe(false);
    const note = lines.at(-1) as HTMLElement;
    expect(note.classList.contains('note-row')).toBe(true);
    expect(words(one(note, 'ocu-assumption-note p'))).toBe('Packaging with an expiry date may be a data error.');
    expect(words(one(note, '.heading'))).toBe(strings['decision-detail.note.heading']);
    expect(one(note, 'td').getAttribute('colspan')).toBe('4');
    expect(all(table, 'tr').filter((line) => line.querySelector('ocu-assumption-note'))).toEqual([note]);
  });

  it('puts the note of an ordinary row on a row of its own directly under that row', async () => {
    answering('rowNote');
    const opened = await open('open');
    const button = rowsLink(opened.host);
    await press(opened, button);
    const lines = bodyLines(one(regionOf(button), 'table'));
    expect(lines.map((line) => (line.classList.contains('note-row') ? 'note' : (cellsOf(line)[0] ?? '')))).toEqual(['172 lines', 'Peppermint Bark', 'note', 'Hot Cocoa Mix']);
    expect(words(lines[2])).toContain('The unit count rests on the purchase orders as entered.');
  });

  it('marks a chased row with the pill and the time from the one helper, and shows the pill alone for a time the helper rejects', async () => {
    answering('chased');
    const opened = await open('open');
    const button = rowsLink(opened.host);
    await press(opened, button);
    const chased = all(regionOf(button), 'tbody tr').filter((line) => line.querySelector('ocu-status-pill[data-tone="success"]'));
    expect(chased).toHaveLength(1);
    const time = formatInstant('2026-12-10T15:20:00Z', 'date-time');
    expect(time).not.toBeNull();
    expect(partsOf(one(chased[0], 'th'))).toBe(`Chocolate Pretzels ${strings['figure-rows.row.chased']} ${time}`);
    expect(one(chased[0], 'th').querySelector('ocu-icon')).not.toBeNull();

    const bad = structuredClone(rowsFixtures.chased);
    const marked = bad.data.rows.find((row: { chasedAt?: string }) => row.chasedAt !== undefined);
    marked.chasedAt = '2026-02-30T15:20:00Z';
    api.getDecisionRows.mockImplementation(() => Promise.resolve(structuredClone(bad)));
    await press(opened, button);
    await press(opened, button);
    const pillOnly = all(regionOf(button), 'tbody tr').filter((line) => line.querySelector('ocu-status-pill[data-tone="success"]'));
    expect(partsOf(one(pillOnly[0], 'th'))).toBe(`Chocolate Pretzels ${strings['figure-rows.row.chased']}`);
  });

  it('opens the week table as a second link, with its served words, and draws the weeks in the served order under the frame\'s as-of line', async () => {
    answering('decisionRows');
    const opened = await open('withWeeks');
    const [rowsButton, weeksButton] = all(opened.host, '.rows-line button');
    expect(all(opened.host, '.rows-line')).toHaveLength(2);
    expect(words(weeksButton)).toBe('See supply against need by week');
    await press(opened, weeksButton);
    expect(words(weeksButton)).toBe('Hide supply against need by week');
    expect(api.getDecisionRows).not.toHaveBeenCalled();
    const region = regionOf(weeksButton);
    expect(words(one(region, '.as-of'))).toBe('Data as of Friday, December 11, 2026');
    const table = one(region, 'table');
    const head = all(table, 'thead th, thead td');
    expect(head.map(words)).toEqual(['', 'Supply', 'Need', 'Short by']);
    expect(head[0].tagName).toBe('TD');
    expect(bodyLines(table).map(cellsOf)).toEqual([
      ['Monday, December 14, 2026', '1,200 units', '1,500 units', '300 units'],
      ['Monday, December 21, 2026', '900 units', '1,400 units', '500 units'],
      ['Monday, December 28, 2026', '1,000 units', '1,000 units', '0 units'],
      ['Monday, January 4, 2027', '800 units', '1,300 units', '500 units'],
    ]);
    expect(bodyLines(table).some((line) => line.classList.contains('total'))).toBe(false);
    expect(bodyLines(table).map((line) => one(line, 'th').getAttribute('scope'))).toEqual(['row', 'row', 'row', 'row']);
    expect(all(table, 'thead th, thead td').map((cell) => cell.classList.contains('num'))).toEqual([false, true, true, true]);
    expect(words(rowsButton)).toBe('See the lines');
  });

  it('loads the week table again from the decision that a version move refetches', async () => {
    const opened = await open('withWeeks');
    const weeksButton = all(opened.host, '.rows-line button')[1];
    await press(opened, weeksButton);
    const region = regionOf(weeksButton);
    const before = one(region, 'table');
    expect(cellsOf(bodyLines(before)[0])).toEqual(['Monday, December 14, 2026', '1,200 units', '1,500 units', '300 units']);
    const second = served('withWeeks');
    const week = second.data.state === 'open' ? second.data.weeks : undefined;
    if (week === undefined) throw new Error('withWeeks carries no weeks');
    week.weeks[0].cells[0] = { text: '1,250 units', value: '1250' };
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(second)));
    frame.version.set('1-1');
    opened.fixture.detectChanges();
    await settle(opened.fixture);
    expect(api.getDecisionRows).not.toHaveBeenCalled();
    expect(cellsOf(bodyLines(one(region, 'table'))[0])).toEqual(['Monday, December 14, 2026', '1,250 units', '1,500 units', '300 units']);
    expect(words(weeksButton)).toBe('Hide supply against need by week');
  });

  it('keeps both blocks open at once, each closing only with its own link', async () => {
    answering('decisionRows');
    const opened = await open('withWeeks');
    const [rowsButton, weeksButton] = all(opened.host, '.rows-line button');
    await press(opened, rowsButton);
    await press(opened, weeksButton);
    expect(all(opened.host, '.rows-line table')).toHaveLength(2);
    await press(opened, weeksButton);
    expect(all(opened.host, '.rows-line table')).toHaveLength(1);
    expect(words(rowsButton)).toBe('Hide the lines');
    expect(rowsButton.getAttribute('aria-expanded')).toBe('true');
    expect(weeksButton.getAttribute('aria-expanded')).toBe('false');
    expect(all(opened.host, '.rows-line .region').map((region) => region.querySelector('thead th')?.textContent?.trim())).toEqual(['Part']);
  });

  it('shows a share with its two counts beside it, ahead of the sentence, with no label and no link', async () => {
    const opened = await open('withShare');
    const fact = all(opened.host, '.fact')[2];
    const share = one(fact, 'ocu-share-counts');
    expect(all(share, 'span').map(words)).toEqual(['52.6%', '(1,766 of 3,356)']);
    expect(one(share, '.share').classList.contains('type-body-strong')).toBe(true);
    expect(one(share, '.counts').classList.contains('type-figure')).toBe(true);
    expect(share.querySelectorAll('button, a, label')).toHaveLength(0);
    expect(share.nextElementSibling?.tagName).toBe('P');
    expect(words(one(fact, '.text'))).toBe('52.6%(1,766 of 3,356)Lines on order that are for parts already covered.');
    expect(all(opened.host, '.fact').slice(0, 2).some((other) => other.querySelector('ocu-share-counts'))).toBe(false);
  });

  it('loads again in place when the state version moves while open: the table stays until the new answer, with no loading line, and focus stays', async () => {
    const opened = await open('open');
    document.body.append(opened.host);
    answering('decisionRows');
    const button = rowsLink(opened.host);
    button.focus();
    await press(opened, button);
    const region = regionOf(button);
    const before = one(region, 'table');
    const second = structuredClone(rowsFixtures.decisionRows);
    second.data.rows[0].cells[0].text = '170 lines';
    const gate = deferred<void>();
    api.getDecisionRows.mockImplementation(async () => {
      await gate.promise;
      return structuredClone(second);
    });
    frame.version.set('1-1');
    opened.fixture.detectChanges();
    await settle(opened.fixture);
    expect(api.getDecisionRows).toHaveBeenCalledTimes(2);
    expect(region.querySelector('ocu-progress-line')).toBeNull();
    expect(region.querySelector('table')).toBe(before);
    expect(words(before)).toContain('172 lines');
    gate.resolve();
    await settle(opened.fixture);
    expect(words(one(region, 'table'))).toContain('170 lines');
    expect(words(one(region, 'table'))).not.toContain('172 lines');
    expect(document.activeElement).toBe(button);
  });

  it('shows the failure notice when a load that the version move began fails', async () => {
    const opened = await open('open');
    answering('decisionRows');
    const button = rowsLink(opened.host);
    await press(opened, button);
    api.getDecisionRows.mockRejectedValue(new ApiError(500, null));
    frame.version.set('1-1');
    opened.fixture.detectChanges();
    await settle(opened.fixture);
    const region = regionOf(button);
    expect(region.querySelector('ocu-failure-notice')).not.toBeNull();
    expect(region.querySelector('table')).toBeNull();
  });

  it('does not load a closed block when the version moves', async () => {
    const opened = await open('open');
    answering('decisionRows');
    frame.version.set('1-1');
    opened.fixture.detectChanges();
    await settle(opened.fixture);
    expect(api.getDecisionRows).not.toHaveBeenCalled();
  });

  it('removes the rows line and its block when the decision turns settled after a version move, with no rows call for the settled decision', async () => {
    const opened = await open('open');
    answering('decisionRows');
    await press(opened, rowsLink(opened.host));
    expect(opened.host.querySelector('table')).not.toBeNull();
    const settledAnswer = served('settled');
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(settledAnswer)));
    frame.version.set('1-1');
    opened.fixture.detectChanges();
    await settle(opened.fixture);
    expect(opened.host.querySelector('.rows-line')).toBeNull();
    expect(opened.host.querySelector('ocu-figure-rows, table')).toBeNull();
    expect(api.getDecisionRows).toHaveBeenCalledTimes(1);
  });

  it('opens and reads the rows while changes are stopped', async () => {
    frame.changesStopped.set(true);
    answering('decisionRows');
    const opened = await open('open');
    const button = rowsLink(opened.host);
    await press(opened, button);
    expect(approveButtons(opened.host)).toHaveLength(0);
    expect(regionOf(button).querySelector('table')).not.toBeNull();
  });

  for (const name of ['settled', 'failed'] as const) {
    it(`shows no rows link and no week link on a ${name} decision`, async () => {
      const opened = await open(name);
      expect(opened.host.querySelector('ocu-figure-rows, .rows-line')).toBeNull();
      expect(api.getDecisionRows).not.toHaveBeenCalled();
    });
  }
});
