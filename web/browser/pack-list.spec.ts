import { APIResponse, Page, expect, test } from '@playwright/test';

import { pdfPages, squash } from './pdf-text';
import { address, password, quote, readSteps, restoreSteps, session, signIn, stackName, user, writeSteps } from './stack';
import { watchProblems } from './watch';

// The pack list on the real log API, on the production build a ci/stack.sh stack serves (Story 22.3). It runs only when
// OCD_SCREEN_STACK names a stack. The step list is written as "0 1 2a 3" and OcuDocket.Test.Flow.PackListEntryTest.Sample() runs in a
// session: a test-only plan marks a supply shipment chased through the executor and the entry of a job whose record holds a rendered pack
// list is written to the decision log. GET /v1/log serves it, and the spec opens `#/log` at 1024 x 768 in light and in dark, presses
// "See the pack list" on that entry and reads the open list against what the API served: the two group heads, every line's seven cell
// texts in the served order of its group, and the plan line, with no console problem. That test's assertions are scoped to the
// sample's entry row; other entries, which a stack may hold, are not read. afterAll puts the sample back (PackListEntryTest.Clean) and
// the step list as it was found. A second test per scheme prints the log with that list open (Story 23.3). It reads the computed print
// styles at the printed page's content width, where the list's own layout would stack it: with the list closed the entry and a
// stand-in entry (a closed pack list) both print and no link or button is rendered; with the list open no link or button is rendered
// and each named control is left off, the stand-in entry is not printed, the sample's entry is one column, the head row is a
// table-header-group, a line and a group heading row do not split, each line has a rule above it and its store in the weight of its
// other cells, and money and counts are right-aligned and black on white. The PDF of Chromium, at a page height that puts the sample's
// lines on two or more pages, has on every page the as-of text, the dataset and its page number, the head row on every page that holds
// a line, every served line's seven cells together on exactly one page, both group heading rows, the plan line and the entry's title,
// choice, effect and by-line, and not the words "See the pack list", "See the decision", "Sign out" or the stand-in's text. Nothing
// here reads web/src/generated/.
//
// A last test pins the layout that shows in the real log (DW-601): in light mode, at windows of 1280 x 900 and 1440 x 900, the sample's
// open list sits in a slot under 52 rem and so stacks. Its head row is hidden; in every line the seven cells stand one under another,
// the first cell's label is hidden and its value is in the body-strong weight (the weight token read from the page), and each other
// cell shows its label, the heading as served by GET /v1/log (none empty), before its value, which is not in that weight; every line's
// seven values are the served cells in served order; and no cell passes the box's right edge and nothing in the box is wider than it.
// The sample's text is short, so that last check guards the layout's widths, not the wrapping of long text. The measured slot is
// annotated. It needs the same sample and the same stack.

interface Money {
  text: string;
  value: string;
}
interface Count {
  text: string;
  value: number;
}
interface Line {
  group: 'ship' | 'wait';
  store: string;
  basket: string;
  quantity: Count;
  requestedShipDate: { text: string; value: string };
  units: Count;
  revenue: Money;
  revenuePerUnit: Money;
}
interface Group {
  name: string;
  count: Count;
  revenue: Money;
}
interface PackList {
  columns: Record<string, string>;
  groups: { ship: Group; wait: Group };
  lines: Line[];
}
interface Entry {
  id: string;
  title: string;
  choice: string;
  effect: string;
  byLine: string;
  record?: { packList?: PackList };
}
interface Sample {
  ids: string[];
  uid: string;
  at: string;
  error: string;
}

/** The page height, in inches, at which the sample's three lines fall on two or more printed pages (the width is Letter's 8.5 in). */
const PAGE_HEIGHT = '4in';

/** The printed content width in CSS pixels: Letter's 8.5 in (816 px) less the 1.5 rem side margins of print.css's @page. */
const PRINT_WIDTH = 768;

/** The served keys of the seven columns, in the order the head row shows them. */
const COLUMN_KEYS = ['store', 'basket', 'quantity', 'requestedShipDate', 'units', 'revenue', 'revenuePerUnit'] as const;

/** The window widths, in CSS pixels, at which the open list is read in the log: the list's slot is under 52 rem at both. */
const WINDOW_WIDTHS = [1280, 1440] as const;

const STAND_IN = 'Stand-in entry with a closed pack list';

const PLAN_LINE = 'This is a plan. Stock on hand does not change.';
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();

/** The seven cells of a line, in the order they stand, as served. */
const cellsOf = (line: Line): string[] => [line.store, line.basket, line.quantity.text, line.requestedShipDate.text, line.units.text, line.revenue.text, line.revenuePerUnit.text];

/** The answer of a GET on the stack's API, signed in as the account. */
async function read<T>(page: Page, path: string): Promise<T> {
  const response: APIResponse = await page.request.get(new URL(path.replace(/^\//, ''), new URL(address).origin + '/').toString(), {
    headers: { authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` },
  });
  expect(response.status(), path).toBe(200);
  return (await response.json()) as T;
}

test.describe('the pack list on the real log API', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 240_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  let steps: [string, string] | undefined;
  let sample: Sample | undefined;

  test.beforeAll(async () => {
    steps = await readSteps();
    await writeSteps('0 1 2a 3');
    const [printed] = await session([
      'Set sample = ##class(OcuDocket.Test.Flow.PackListEntryTest).Sample()',
      'Write !,"RES ",##class(OcuDocket.Test.Flow.ShapeTest).Ascii({"ids": (sample.ids), "uid": (sample.uid), "at": (sample.at), "error": (sample.error)}.%ToJSON())',
    ]);
    if (printed === undefined) throw new Error('the sample printed nothing');
    sample = JSON.parse(printed) as Sample;
    if (sample.error !== '') throw new Error(`the sample reported an error: ${sample.error}`);
  });

  test.afterAll(async () => {
    try {
      if (sample !== undefined && sample.error === '' && sample.uid !== '') {
        const [cleaned] = await session([
          `Set sample = {}.%FromJSON(${quote(JSON.stringify({ uid: sample.uid, ids: sample.ids }))})`,
          'Set sc = ##class(OcuDocket.Test.Flow.PackListEntryTest).Clean(sample)',
          'Write !,"RES ",$Select(sc: "cleaned", 1: $System.Status.GetErrorText(sc))',
        ]);
        expect(cleaned, 'the sample is put back').toBe('cleaned');
      }
    } finally {
      if (steps !== undefined) {
        await restoreSteps(steps);
        expect(await readSteps(), 'the step list is as it was found').toEqual(steps);
      }
    }
  });

  for (const scheme of ['light', 'dark'] as const) {
    test.describe(`in ${scheme} mode`, () => {
      test.use({ colorScheme: scheme });

      test('"See the pack list" on the sample\'s entry opens its two groups, every line and the plan line as the log call served them', async ({ page }) => {
        if (sample === undefined) throw new Error('no sample');
        const id = sample.ids[0];
        const problems: string[] = [];
        const served = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data.find((entry) => entry.id === id);
        const list = served?.record?.packList;
        if (list === undefined) throw new Error(`GET /v1/log serves no pack list for ${id}`);
        expect(list.lines.length, 'the sample has lines to compare').toBeGreaterThan(1);

        await watchProblems(page, problems, true);
        await page.goto(`${address}#/log`);
        await signIn(page);
        const row = page.locator(`ocu-log-entry[data-entry="${id}"]`);
        await expect(row).toHaveCount(1);
        await expect(row.locator('ocu-pack-list'), 'the sample\'s entry has the control').toHaveCount(1);
        const control = row.locator('ocu-pack-list button');
        await expect(control).toHaveText('See the pack list');
        await expect(row.locator('table')).toHaveCount(0);
        await control.click();

        const bodies = row.locator('ocu-pack-list tbody');
        await expect(bodies).toHaveCount(2);
        const heads = row.locator('ocu-pack-list .group-head th');
        expect((await heads.allTextContents()).map(words)).toEqual([
          `${list.groups.ship.name}: ${list.groups.ship.count.text} ${list.groups.ship.revenue.text}`,
          `${list.groups.wait.name}: ${list.groups.wait.count.text} ${list.groups.wait.revenue.text}`,
        ]);
        for (const [place, group] of (['ship', 'wait'] as const).entries()) {
          const rows = bodies.nth(place).locator('tr.line');
          const expected = list.lines.filter((line) => line.group === group).map(cellsOf);
          await expect(rows).toHaveCount(expected.length);
          const shown = await rows.evaluateAll((nodes) => nodes.map((node) => Array.from(node.querySelectorAll('td .value')).map((cell) => (cell.textContent ?? '').replace(/\s+/g, ' ').trim())));
          expect(shown, `the ${group} lines in served order`).toEqual(expected);
        }
        await expect(row.locator('ocu-pack-list .plan')).toHaveText(PLAN_LINE);
        expect(words(await row.locator('ocu-pack-list').textContent())).not.toContain(list.lines[0].requestedShipDate.value);
        expect(problems).toEqual([]);
      });

      test('the open pack list prints as a table with its head row on every page that holds a line, and no control, link or other entry', async ({ page }) => {
        if (sample === undefined) throw new Error('no sample');
        const id = sample.ids[0];
        const problems: string[] = [];
        const listed = await read<{ asOfText: string; dataset: string }>(page, 'ocudocket/api/v1/decisions');
        const served = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data.find((entry) => entry.id === id);
        const list = served?.record?.packList;
        if (served === undefined || list === undefined) throw new Error(`GET /v1/log serves no pack list for ${id}`);

        await watchProblems(page, problems, true);
        await page.goto(`${address}#/log`);
        await signIn(page);
        const row = page.locator(`ocu-log-entry[data-entry="${id}"]`);
        await expect(row).toHaveCount(1);
        const control = row.locator('ocu-pack-list button');
        await expect(control).toHaveText('See the pack list');
        // What the page may not hold on its own is put there by the test, so that no check below passes on an empty match: another
        // entry (with a closed pack list), a link to the decision in the sample's entry, and the guide strip.
        await page.evaluate(
          ([entryId, standIn]) => {
            const box = document.querySelector('ocu-decision-log .box');
            if (box === null) throw new Error('the log box is missing');
            box.insertAdjacentHTML('beforeend', `<ocu-log-entry data-stand-in="1"><p>${standIn}</p><ocu-pack-list></ocu-pack-list></ocu-log-entry>`);
            const links = document.querySelector(`ocu-log-entry[data-entry="${entryId}"] .links`);
            if (links === null) throw new Error('the sample entry has no links row');
            links.insertAdjacentHTML('afterbegin', '<a class="link" data-stand-in="1">See the decision</a>');
            if (document.querySelector('section.guide') === null) document.body.insertAdjacentHTML('beforeend', '<section class="guide">guide</section>');
          },
          [id, STAND_IN],
        );
        const computed = (selector: string, style: string): Promise<string[]> => page.locator(selector).evaluateAll((nodes, name) => nodes.map((node) => getComputedStyle(node).getPropertyValue(name)), style);
        const rendered = (): Promise<string[]> => page.evaluate(() => Array.from(document.querySelectorAll('a, button')).filter((node) => node.checkVisibility()).map((node) => node.outerHTML.slice(0, 120)));
        // The computed styles are read at the printed page's content width, where the list's own layout (its 52 rem container query)
        // would stack it, so that each print rule is needed for its check to hold.
        await page.setViewportSize({ width: PRINT_WIDTH, height: 768 });

        await page.emulateMedia({ media: 'print', colorScheme: scheme });
        await test.step('with no list open the log prints whole, without its controls', async () => {
          expect(await computed(`ocu-log-entry[data-entry="${id}"]`, 'display'), 'the sample entry prints').not.toEqual(['none']);
          expect(await computed('ocu-log-entry[data-stand-in]', 'display'), 'the other entry prints').not.toEqual(['none']);
          for (const selector of ['ocu-pack-list ocu-figure-link', 'ocu-log-entry .links > a']) {
            const shown = await computed(selector, 'display');
            expect(shown.length, `${selector} is on the page`).toBeGreaterThan(0);
            expect(shown.every((display) => display === 'none'), `${selector} is left off: ${shown.join(',')}`).toBe(true);
          }
          expect(await rendered(), 'no link or button is rendered in print').toEqual([]);
        });

        await page.emulateMedia({ media: 'screen', colorScheme: scheme });
        await control.click();
        await expect(row.locator('ocu-pack-list tbody')).toHaveCount(2);
        await page.emulateMedia({ media: 'print', colorScheme: scheme });

        await test.step('the controls and the other entry are left off; the list is a table, not split, right-aligned, black on white', async () => {
          const leftOff = ['a.skip', 'ocu-app-header .group.end', 'ocu-app-header a.home', 'section.guide', 'ocu-decision-log ocu-back-link', 'ocu-pack-list ocu-figure-link', 'ocu-log-entry .links > a'];
          for (const selector of leftOff) {
            const shown = await computed(selector, 'display');
            expect(shown.length, `${selector} is on the page`).toBeGreaterThan(0);
            expect(shown.every((display) => display === 'none'), `${selector} is display none in print: ${shown.join(',')}`).toBe(true);
          }
          expect(await rendered(), 'no link or button is rendered in print').toEqual([]);
          const width = await row.locator('ocu-pack-list').evaluate((node) => node.getBoundingClientRect().width / parseFloat(getComputedStyle(document.documentElement).fontSize));
          expect(width, 'the list is read at a width where its own layout would stack it (rem)').toBeLessThan(52);
          expect(await computed('ocu-log-entry[data-stand-in]', 'display'), 'the entry with no open list is not printed').toEqual(['none']);
          expect(await computed(`ocu-log-entry[data-entry="${id}"]`, 'display'), 'the entry with the open list is printed').not.toEqual(['none']);
          const tracks = await computed(`ocu-log-entry[data-entry="${id}"]`, 'grid-template-columns');
          expect(tracks.map((value) => value.trim().split(/\s+/).length), `the entry with the open list is one column: ${tracks.join(',')}`).toEqual([1]);
          const heads = await computed('ocu-pack-list thead', 'display');
          expect(heads.length, 'the open list has its head row').toBeGreaterThan(0);
          expect(heads.every((display) => display === 'table-header-group'), `the head row repeats on each page: ${heads.join(',')}`).toBe(true);
          const labels = await computed('ocu-pack-list .label', 'display');
          expect(labels.length, 'the cells hold their labels').toBeGreaterThan(0);
          expect(labels.every((display) => display === 'none'), 'the cell labels are left off').toBe(true);
          for (const selector of ['ocu-pack-list tr.line', 'ocu-pack-list tr.group-head']) {
            const values = await computed(selector, 'break-inside');
            expect(values.length, selector).toBeGreaterThan(0);
            expect(values.every((value) => value === 'avoid'), `${selector} does not split: ${values.join(',')}`).toBe(true);
          }
          expect((await computed('ocu-pack-list tr.group-head', 'break-after')).every((value) => value === 'avoid'), 'a group heading stays with its first line').toBe(true);
          const overflows = await computed('ocu-pack-list .box', 'overflow-x');
          expect(overflows.length, 'the open list has its box').toBeGreaterThan(0);
          expect(overflows.every((overflow) => overflow === 'visible'), `the box does not cut the table: ${overflows.join(',')}`).toBe(true);
          const rules = await computed(`ocu-log-entry[data-entry="${id}"] ocu-pack-list tr.line td`, 'border-top-style');
          expect(rules.length, 'the cells of the lines').toBe(7 * list.lines.length);
          expect(rules.every((style) => style === 'solid'), `a rule stands above each line: ${rules.join(',')}`).toBe(true);
          const weights = await computed(`ocu-log-entry[data-entry="${id}"] ocu-pack-list tr.line td .value`, 'font-weight');
          expect(new Set(weights).size, `the store is in the weight of the other cells: ${weights.join(',')}`).toBe(1);
          const aligns = await computed(`ocu-log-entry[data-entry="${id}"] ocu-pack-list .num`, 'text-align');
          expect(aligns.length, 'the numeric heads and cells').toBe(4 * (list.lines.length + 1));
          expect(aligns.every((align) => align === 'right'), `money and counts are right-aligned: ${aligns.join(',')}`).toBe(true);
          expect(await computed('body', 'background-color')).toEqual(['rgb(255, 255, 255)']);
          for (const selector of ['ocu-pack-list th.head', 'ocu-pack-list .group-head th', 'ocu-pack-list td .value', 'ocu-pack-list .plan']) {
            const colors = await computed(selector, 'color');
            expect(colors.length, selector).toBeGreaterThan(0);
            expect(colors.every((color) => color === 'rgb(0, 0, 0)'), `${selector} is black: ${colors.join(',')}`).toBe(true);
          }
        });

        await test.step('every page of the PDF has the as-of text, the dataset and its page number; the head row is on each page with a line, and each line is whole on one page', async () => {
          const pages = pdfPages(await page.pdf({ width: '8.5in', height: PAGE_HEIGHT }));
          expect(pages.length, 'a page height that forces two or more pages').toBeGreaterThanOrEqual(2);
          const head = squash(COLUMN_KEYS.map((key) => list.columns[key]).join(' '));
          const lines = list.lines.map((line) => squash(cellsOf(line).join(' ')));
          const groupHeads = (['ship', 'wait'] as const).map((group) => squash(`${list.groups[group].name}: ${list.groups[group].count.text} ${list.groups[group].revenue.text}`));
          let withLines = 0;
          const found = lines.map(() => [] as number[]);
          for (const [at, text] of pages.entries()) {
            const flat = squash(text);
            expect(flat, `page ${at + 1} has the as-of text`).toContain(squash(listed.asOfText));
            expect(flat, `page ${at + 1} has the dataset`).toContain(squash(listed.dataset));
            expect(text.split('\n'), `page ${at + 1} has its page number`).toContain(String(at + 1));
            const here = lines.flatMap((line, place) => (flat.includes(line) ? [place] : []));
            for (const place of here) found[place].push(at + 1);
            if (here.length > 0) {
              withLines += 1;
              expect(flat, `page ${at + 1} holds lines and has the head row`).toContain(head);
            }
          }
          expect(withLines, 'the sample\'s lines are on two or more pages').toBeGreaterThanOrEqual(2);
          for (const [place, where] of found.entries()) {
            const store = squash(list.lines[place].store);
            const storePages = pages.flatMap((text, at) => (squash(text).includes(store) ? [at + 1] : []));
            expect(where.length, `line ${place + 1} (${lines[place]}) has its cells together on exactly one page: whole on pages [${where.join(',')}], its store on pages [${storePages.join(',')}]`).toBe(1);
          }
          const all = squash(pages.join('\n'));
          for (const heading of groupHeads) expect(all, `the group heading ${heading}`).toContain(heading);
          expect(all, 'the plan line').toContain(squash(PLAN_LINE));
          for (const text of [served.title, served.choice, served.effect, served.byLine]) {
            expect(squash(text), 'the entry serves its text').not.toBe('');
            expect(all, `the entry's served text "${text}"`).toContain(squash(text));
          }
          for (const left of ['See the pack list', 'See the decision', 'Sign out', STAND_IN]) expect(all, `"${left}" is not printed`).not.toContain(squash(left));
        });
        expect(problems).toEqual([]);
      });
    });
  }

  test.describe('at the widths of a desktop window', () => {
    test.use({ colorScheme: 'light' });

    test('the open list stacks on screen at 1280 and at 1440 px: no head row, each line with its labels, nothing wider than its box', async ({ page }) => {
      if (sample === undefined) throw new Error('no sample');
      const id = sample.ids[0];
      const problems: string[] = [];
      const served = (await read<{ data: Entry[] }>(page, 'ocudocket/api/v1/log')).data.find((entry) => entry.id === id);
      const list = served?.record?.packList;
      if (list === undefined) throw new Error(`GET /v1/log serves no pack list for ${id}`);
      for (const key of COLUMN_KEYS) expect(words(list.columns[key]), `GET /v1/log serves the heading of ${key}`).not.toBe('');
      await watchProblems(page, problems, true);

      for (const width of WINDOW_WIDTHS) {
        await test.step(`at ${width} x 900`, async () => {
          await page.setViewportSize({ width, height: 900 });
          await page.goto('about:blank');
          await page.goto(`${address}#/log`);
          await page.locator('ocu-sign-in form, ocu-app-header .readout').first().waitFor();
          if ((await page.locator('ocu-sign-in form').count()) > 0) await signIn(page);
          const row = page.locator(`ocu-log-entry[data-entry="${id}"]`);
          await expect(row).toHaveCount(1);
          await row.locator('ocu-pack-list button').click();
          await expect(row.locator('ocu-pack-list tbody')).toHaveCount(2);

          const measured = await row.locator('ocu-pack-list').evaluate((node) => {
            const root = parseFloat(getComputedStyle(document.documentElement).fontSize);
            const box = node.querySelector('.box');
            if (box === null) throw new Error('the open list has no box');
            const right = box.getBoundingClientRect().right;
            const wide = Array.from(node.querySelectorAll('td'))
              .filter((cell) => cell.getBoundingClientRect().right > right + 0.5)
              .map((cell) => (cell.textContent ?? '').replace(/\s+/g, ' ').trim());
            const strong = getComputedStyle(document.documentElement).getPropertyValue('--type-body-strong-font-weight').trim();
            return {
              px: node.getBoundingClientRect().width,
              rem: node.getBoundingClientRect().width / root,
              head: getComputedStyle(node.querySelector('thead') ?? node).display,
              hasHead: node.querySelector('thead') !== null,
              strong,
              boxScroll: box.scrollWidth,
              boxClient: box.clientWidth,
              wide,
            };
          });
          test.info().annotations.push({ type: `slot at ${width}`, description: `${Math.round(measured.px)} px (${measured.rem.toFixed(2)} rem)` });
          expect(measured.rem, `the list's slot at ${width} px is under 52 rem (${Math.round(measured.px)} px)`).toBeLessThan(52);
          expect(measured.hasHead, 'the list has its head row in the page').toBe(true);
          expect(measured.head, `the head row is hidden at ${width} px`).toBe('none');
          expect(measured.strong, 'the body-strong weight token is set').not.toBe('');
          expect(measured.wide, `no cell passes the box's right edge at ${width} px`).toEqual([]);
          expect(measured.boxScroll, `nothing in the box is wider than it at ${width} px (${measured.boxScroll} against ${measured.boxClient})`).toBeLessThanOrEqual(measured.boxClient);

          const bodies = row.locator('ocu-pack-list tbody');
          for (const [place, group] of (['ship', 'wait'] as const).entries()) {
            const lines = bodies.nth(place).locator('tr.line');
            const expected = list.lines.filter((line) => line.group === group).map(cellsOf);
            expect(expected.length, `the sample has ${group} lines to compare`).toBeGreaterThan(0);
            await expect(lines).toHaveCount(expected.length);
            const shown = await lines.evaluateAll((nodes) =>
              nodes.map((node) =>
                Array.from(node.querySelectorAll('td')).map((cell) => {
                  const label = cell.querySelector('.label');
                  const value = cell.querySelector('.value');
                  const own = cell.getBoundingClientRect();
                  const before = label?.getBoundingClientRect();
                  const after = value?.getBoundingClientRect();
                  return {
                    label: (label?.textContent ?? '').replace(/\s+/g, ' ').trim(),
                    labelDisplay: label === null ? 'missing' : getComputedStyle(label).display,
                    value: (value?.textContent ?? '').replace(/\s+/g, ' ').trim(),
                    weight: value === null ? 'missing' : getComputedStyle(value).fontWeight,
                    top: own.top,
                    bottom: own.bottom,
                    valueAfterLabel: before !== undefined && after !== undefined && (after.left >= before.right - 0.5 || after.top >= before.bottom - 0.5),
                  };
                }),
              ),
            );
            expect(shown.map((cells) => cells.map((cell) => cell.value)), `the ${group} lines at ${width} px, in served order`).toEqual(expected);
            for (const [at, cells] of shown.entries()) {
              expect(cells.length, `the ${group} line ${at + 1} has seven cells`).toBe(COLUMN_KEYS.length);
              expect(cells[0].labelDisplay, `the ${group} line ${at + 1}: the first cell's label is hidden at ${width} px`).toBe('none');
              expect(cells[0].weight, `the ${group} line ${at + 1}: the first cell's value is in the body-strong weight at ${width} px`).toBe(measured.strong);
              for (const [column, cell] of cells.entries()) {
                if (column === 0) continue;
                const key = COLUMN_KEYS[column];
                expect(cell.top, `the ${group} line ${at + 1}: ${key} stands under ${COLUMN_KEYS[column - 1]} at ${width} px`).toBeGreaterThanOrEqual(cells[column - 1].bottom - 0.5);
                expect(cell.labelDisplay, `the ${group} line ${at + 1}: the label of ${key} is shown at ${width} px`).not.toBe('none');
                expect(cell.label, `the ${group} line ${at + 1}: the label of ${key} is the served heading`).toBe(words(list.columns[key]));
                expect(cell.valueAfterLabel, `the ${group} line ${at + 1}: the value of ${key} stands after its label at ${width} px`).toBe(true);
                expect(cell.weight, `the ${group} line ${at + 1}: the value of ${key} is not in the body-strong weight at ${width} px`).not.toBe(measured.strong);
              }
            }
          }
        });
      }
      expect(problems).toEqual([]);
    });
  });
});
