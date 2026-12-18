import { readFileSync } from 'node:fs';
import path from 'node:path';

import { APIResponse, Page, Response, expect, test } from '@playwright/test';

import { formatInstant } from '../src/app/shell/clock-time';
import { runCi } from '../tools/common.mjs';
import { address, password, readSteps, restoreSteps, root, session, signIn, stackName, user, writeSteps } from './stack';
import { apartFromRefusals, watchProblems } from './watch';

// The soft goods figure of the storm warning (Story 27.2) as a reader sees it, in Chromium at 1024 by 768, on the production build the
// instance serves, with the step soft-goods on and then off. It runs only when OCD_SCREEN_STACK names a ci/stack.sh stack that was
// installed with OCUDOCKET_STEPS="1 2a soft-goods", at the default as-of date with the minimum days at 21 and the categories at the
// declaration's Default. It changes only the stack's step list, which the step-off test rewrites without soft-goods and puts back
// as it found it, as the end of the run does too (stack.ts readSteps and restoreSteps, read back). It reads the install's dataset
// and as-of date and the Default of the "Soft goods categories" setting through `ci/stack.sh session`, the figures from
// expected/<dataset>/<as-of>/soft-goods.json and the words from the catalog classes (ci/catalogs.py dump): no figure or sentence
// that an assertion compares is stated here (the test titles name the states in the catalog's words), and the file needs no
// generated source, so it runs in a checkout where the generators have not run. Without OCD_SCREEN_STACK it skips. It reads
// OCD_SCREEN_URL (with its trailing slash) and the account in OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed.
//
// Step on. First test: the install's GET /v1/status lists the feature soft-goods once; the recorded storm warning of GET /v1/strip
// and of GET /v1/humidity carries the same softGoods, whose figures and each group's are the file's; on the home view the recorded
// warning's row reads, under its title and in order, the clock time "Starts", the block's sentence, the group line, "Recorded sample" and the clock time "Recorded", the sentence of the page is
// the API's, the assumption note stands beside the body with the catalog's assumption, and the row has no button. Second test: task
// check 3, opened from its way "Humidity alerts", has four rows equal to the page's own GET /v1/humidity/task-check answer; the
// fourth names the categories and holds the file's figure as its README answer and as its figure, and every row reads "Matches the
// README". Third test: the Settings view lists the row "Soft goods categories" with the Default's names, "Set at install" and the
// catalog's affects line, and no control in the row.
// Step off. Fourth test: having read step on's answers itself (both warnings carry the block, task check 3 has four rows and the
// settings hold the row), with the step off the two warnings have no softGoods and are otherwise those of step on, the row body is
// "Starts", "Recorded sample" and "Recorded" with no soft goods text, task check 3 has the first three rows of step on and three
// pills, and the Settings view lacks the row, its other rows in step on's order.
// Each test: no console error, warning or policy violation, no response of status 400 or more after the sign-in, and no request to
// another origin.
const strings = JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;

const SOFT_GOODS = 'soft-goods';
const ROWS = 'ocu-settings-panel .box > .row';

const fill = (key: string, parameters: Record<string, string>): string => strings[key].replace(/\{([^{}]+)\}/g, (whole, name: string) => (name in parameters ? parameters[name] : whole));
const words = (text: string | null): string => (text ?? '').replace(/\s+/g, ' ').trim();
const escaped = (text: string): string => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

interface Figure {
  text: string;
  value: string;
}

interface Group {
  name: string;
  units: Figure;
  value: Figure;
}

interface Block {
  sentence: string;
  units: Figure;
  value: Figure;
  groups: Group[];
}

interface Warning {
  source: string;
  state: string;
  dataTime: string;
  facts: Array<{ at?: string }>;
  softGoods?: Block;
}

interface Row {
  checked: string;
  now: Figure | string;
  expected?: Figure | string;
  mark?: string;
}

interface TaskAnswer {
  check: { task: number; compared: boolean; rows: Row[] };
}

interface Setting {
  id: string;
  name: string;
  value: string;
  affects: string;
  changeable: boolean;
}

/** The install: the names of the setting's Default, and the figures of the soft-goods.json of its dataset and as-of date. */
interface Install {
  figures: Record<string, string | number>;
  names: string[];
}

/** The install's dataset and as-of date, the setting's Default and the file of that dataset and date. */
async function readInstall(): Promise<Install> {
  const lines = await session([
    'Write !,"RES install ",##class(OcuDocket.Core.Config).Dataset(),"|",##class(OcuDocket.Core.Config).AsOf()',
    'Write !,"RES default ",$Parameter("OcuDocket.Ops.SoftGoodsCategoriesSetting","Default")',
  ]);
  const [dataset, asOf] = (lines.find((line) => line.startsWith('install '))?.slice('install '.length) ?? '').split('|');
  expect(dataset).toBeTruthy();
  expect(asOf).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  const categories = lines.find((line) => line.startsWith('default '))?.slice('default '.length) ?? '';
  const names = categories.split(',').map((name) => name.trim());
  expect(names.every((name) => name !== ''), 'the setting has a Default with no blank name').toBe(true);
  const figures = (JSON.parse(readFileSync(path.join(root, 'expected', dataset, asOf, 'soft-goods.json'), 'utf8')) as { figures: Record<string, string | number> }).figures;
  return { figures, names };
}

/** "A", "A and B" or "A, B and C", with the catalog's word for "and". */
const joined = (names: string[]): string => (names.length < 2 ? (names[0] ?? '') : `${names.slice(0, -1).join(', ')} ${strings['humidity.task.and']} ${names[names.length - 1]}`);
/** A count of units as the block writes it. */
const unitsText = (count: number): string => `${count.toLocaleString('en-US')} ${count === 1 ? strings['humidity.task.unit'] : strings['humidity.task.units']}`;
/** An amount of money with its dollar sign and cents. */
const moneyText = (value: string | number): string => `$${Number(value).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;

/** The block the file and the Default's categories give: the sentence, the group line and every figure's text and value. */
function expectedBlock(install: Install): { sentence: string; line: string; units: Figure; value: Figure; groups: Group[] } {
  const figures = install.figures;
  const units: Figure = { text: unitsText(Number(figures['soft-goods.units'])), value: String(figures['soft-goods.units']) };
  const value: Figure = { text: moneyText(figures['soft-goods.value']), value: String(figures['soft-goods.value']) };
  const groups = install.names.map((name) => {
    const stem = `soft-goods.${name.toLowerCase()}`;
    return {
      name,
      units: { text: unitsText(Number(figures[`${stem}.units`])), value: String(figures[`${stem}.units`]) },
      value: { text: moneyText(figures[`${stem}.value`]), value: String(figures[`${stem}.value`]) },
    };
  });
  return {
    sentence: fill('soft-goods.block.sentence', { units: units.text, groups: joined(install.names), value: value.text }),
    line: groups.map((group) => fill('strip.soft-goods.group', { name: group.name, units: group.units.text, value: group.value.text })).join(' '),
    units,
    value,
    groups,
  };
}

const apiUrl = (apiPath: string): string => new URL(apiPath.replace(/^\//, ''), new URL(address).origin + '/').toString();
const basic = (): Record<string, string> => ({ authorization: `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}` });

/** The answer of a GET on the stack's API, signed in as the account. */
async function read<T>(page: Page, apiPath: string): Promise<T> {
  const response: APIResponse = await page.request.get(apiUrl(apiPath), { headers: basic() });
  expect(response.status(), apiPath).toBe(200);
  return ((await response.json()) as { data: T }).data;
}

/** The first warning of the list that is the recorded sample's and is open or confirmed. */
const recordedOf = (warnings: Warning[]): Warning => {
  const found = warnings.find((warning) => warning.source === 'recorded-sample' && (warning.state === 'open' || warning.state === 'confirmed'));
  expect(found, 'the install lists the recorded sample\'s storm warning').toBeDefined();
  return found as Warning;
};

/** Opens the home view signed in, watching the page's problems, its failed responses and its requests. */
async function openHome(page: Page, problems: string[], failures: string[], requests: string[]): Promise<void> {
  if (!address || !user || !password) throw new Error('OCD_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
  let signedIn = false;
  await watchProblems(page, problems, true);
  page.on('request', (request) => requests.push(request.url()));
  page.on('response', (response) => {
    if (signedIn && response.status() >= 400) failures.push(`${response.status()} ${response.url()}`);
  });
  await page.goto(`${address}#/`);
  await signIn(page);
  signedIn = true;
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
}

/** What every test requires of the page: no problem, no response of 400 or more after the sign-in, and no request to another origin. */
function expectQuiet(problems: string[], failures: string[], requests: string[]): void {
  const origin = new URL(address).origin;
  expect(apartFromRefusals(problems)).toEqual([]);
  expect(failures).toEqual([]);
  expect(requests.filter((url) => !url.startsWith('data:') && !url.startsWith('blob:') && new URL(url).origin !== origin)).toEqual([]);
}

/** The recorded storm warning's row of the home view: the one with the "Recorded sample" source line. */
const warningRow = (page: Page) => page.locator('ocu-warning-row').filter({ has: page.locator('.source') });
const way = (page: Page) => page.locator('ocu-task-ways a', { hasText: strings['humidity.guide.label'] });
const view = (page: Page) => page.locator('ocu-humidity-check');
const pathOf = (response: Response): string => new URL(response.url()).pathname;
const isCheck = (response: Response): boolean => pathOf(response).endsWith('/v1/humidity/task-check') && response.request().method() === 'GET';
/** What a row's cell reads: a figure's text, or an instant in the clock helper's date and time. */
const shown = (value: Figure | string | undefined): string => (typeof value === 'string' ? (formatInstant(value, 'date-time') ?? value) : (value?.text ?? ''));

/** The children of the row's body in order: a paragraph's text, or "clock:<label>" for a clock time (its value must not be empty). */
async function bodyOf(page: Page): Promise<string[]> {
  const body = warningRow(page).locator('.body');
  await expect(body).toHaveCount(1);
  return body.locator('> *').evaluateAll((elements) =>
    elements.map((element) => {
      if (element.tagName.toLowerCase() === 'ocu-clock-time') {
        const label = element.querySelector('.label')?.textContent?.trim() ?? '';
        const value = element.querySelector('.value')?.textContent?.trim() ?? '';
        return value === '' ? `clock without a value:${label}` : `clock:${label}`;
      }
      return (element as HTMLElement).innerText.trim();
    }),
  );
}

/** Opens task check 3 from its way and answers the page's own task-check answer. */
async function openCheck(page: Page): Promise<TaskAnswer> {
  const checked = page.waitForResponse(isCheck);
  await way(page).click();
  const answer = ((await (await checked).json()) as { data: TaskAnswer }).data;
  await expect(view(page)).toHaveCount(1);
  await expect(view(page).locator('ocu-task-check-table .check')).toHaveCount(answer.check.rows.length, { timeout: 30_000 });
  return answer;
}

/** Opens the Settings view from "Other views" and answers the page's own settings answer. */
async function openSettings(page: Page): Promise<Setting[]> {
  const listed = page.waitForResponse((response) => pathOf(response).endsWith('/v1/settings') && response.request().method() === 'GET');
  await page.locator('ocu-view-entries a').filter({ hasText: strings['settings.view.title'] }).click();
  const settings = ((await (await listed).json()) as { data: Setting[] }).data;
  await page.locator(ROWS).first().waitFor();
  await expect(page.locator(ROWS)).toHaveCount(settings.length);
  return settings;
}

/** The step list without the step soft-goods. */
const withoutSoftGoods = (steps: string): string =>
  steps
    .split(/\s+/)
    .filter((step) => step !== '' && step !== SOFT_GOODS)
    .join(' ');

test.describe('the storm warning\'s soft goods figure, on a stack installed with steps 1, 2a and soft-goods', () => {
  test.skip(stackName === '', 'OCD_SCREEN_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 240_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  let found: [string, string] | undefined;

  test.beforeAll(async () => {
    if (stackName === '') return;
    found = await readSteps();
    expect(found[1].split(/\s+/), 'the stack was installed with the step soft-goods on').toContain(SOFT_GOODS);
  });

  // A test that stopped with the step off leaves the stack there: the step list goes back as it was found, and is read back.
  test.afterAll(async () => {
    if (found === undefined) return;
    await restoreSteps(found);
    expect(await readSteps()).toEqual(found);
  });

  test('step on: the strip and humidity calls carry the same block of the file\'s figures, and the home view\'s row reads it in order beside the assumption', async ({ page }) => {
    const install = await readInstall();
    const want = expectedBlock(install);
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];

    // The status call of the install lists the feature soft-goods once.
    const status = await read<{ features: string[] }>(page, 'ocudocket/api/v1/status');
    expect(status.features.filter((feature) => feature === SOFT_GOODS), 'the status call lists soft-goods once').toHaveLength(1);

    // The API: the recorded warning of each call has the block, the two blocks are the same, and the figures are the file's.
    const strip = recordedOf((await read<{ warnings: Warning[] }>(page, 'ocudocket/api/v1/strip')).warnings);
    const humidity = recordedOf((await read<{ warnings: Warning[] }>(page, 'ocudocket/api/v1/humidity')).warnings);
    const block = strip.softGoods as Block;
    expect(block, 'the strip call\'s recorded warning carries softGoods').toBeDefined();
    expect(humidity.softGoods, 'the humidity call\'s recorded warning carries softGoods').toEqual(block);
    expect(block.units.value).toBe(want.units.value);
    expect(block.value.value).toBe(want.value.value);
    expect(block.groups.map((group) => group.name)).toEqual(install.names);
    for (const [at, group] of want.groups.entries()) {
      expect(block.groups[at].units.value, `${group.name} units`).toBe(group.units.value);
      expect(block.groups[at].value.value, `${group.name} value`).toBe(group.value.value);
    }
    expect(block.sentence).toBe(want.sentence);

    // The screen: the row's body in order, the sentence of the page the API's.
    await openHome(page, problems, failures, requests);
    const row = warningRow(page);
    await expect(row).toHaveCount(1);
    expect(await bodyOf(page)).toEqual([`clock:${strings['strip.warning.starts']}`, want.sentence, want.line, strings['strip.warning.recorded-sample'], `clock:${strings['strip.warning.recorded']}`]);
    expect(await row.locator('.body > p').nth(0).innerText()).toBe(block.sentence);
    const clocks = row.locator('.body ocu-clock-time .value');
    const starts = strip.facts.find((fact) => fact.at !== undefined)?.at as string;
    await expect(clocks).toHaveText([formatInstant(starts, 'date-time') ?? '', formatInstant(strip.dataTime, 'date-time') ?? '']);

    // The assumption note stands beside the body, level with it, and the row has no button.
    const note = row.locator('ocu-assumption-note');
    await expect(note).toHaveCount(1);
    await expect(note.locator('p')).toHaveText(strings['storm-warning.warning.assumption']);
    const body = await row.locator('.body').boundingBox();
    const box = await note.boundingBox();
    expect(body).not.toBeNull();
    expect(box).not.toBeNull();
    expect(box!.x, 'the note starts at or after the body\'s right edge').toBeGreaterThanOrEqual(body!.x + body!.width - 0.5);
    expect(box!.y < body!.y + body!.height && body!.y < box!.y + box!.height, 'the note and the body share a vertical range').toBe(true);
    await expect(row.locator('button')).toHaveCount(0);
    expectQuiet(problems, failures, requests);
  });

  test('step on: task check 3 has a fourth row, "Cookies and Candy exposed", with the file\'s figure, and every row reads "Matches the README"', async ({ page }) => {
    const install = await readInstall();
    const want = expectedBlock(install);
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];
    await openHome(page, problems, failures, requests);
    const answer = await openCheck(page);
    const check = answer.check;
    expect(check.task).toBe(3);
    expect(check.compared).toBe(true);
    expect(check.rows).toHaveLength(4);
    const fourth = check.rows[3];
    expect(fourth.checked).toBe(fill('humidity.task.soft-goods', { groups: joined(install.names) }));
    const figure = `${install.figures['soft-goods.units']}|${install.figures['soft-goods.value']}`;
    expect((fourth.expected as Figure).value).toBe(figure);
    expect((fourth.now as Figure).value).toBe(figure);
    expect((fourth.expected as Figure).text).toBe(fill('humidity.task.exposed', { units: want.units.text, value: want.value.text }));
    expect(fourth.now).toEqual(fourth.expected);
    expect(check.rows.map((row) => row.mark)).toEqual(Array(4).fill('matches'));

    const rows = view(page).locator('ocu-task-check-table .check');
    await expect(rows).toHaveCount(4);
    for (const [at, one] of check.rows.entries()) {
      await expect(rows.nth(at).locator('.checked')).toHaveText(one.checked);
      await expect(rows.nth(at).locator('.answer').nth(0)).toHaveText(shown(one.expected));
      await expect(rows.nth(at).locator('.answer').nth(1)).toHaveText(shown(one.now));
    }
    await expect(rows.nth(3).locator('.checked')).toHaveText(fill('humidity.task.soft-goods', { groups: joined(install.names) }));
    await expect(view(page).locator('ocu-task-check-table ocu-status-pill')).toHaveText(Array(4).fill(strings['checks.mark.matches']));
    expectQuiet(problems, failures, requests);
  });

  test('step on: the Settings view lists "Soft goods categories" with the Default\'s names, "Set at install" and the affects line, and no control', async ({ page }) => {
    const install = await readInstall();
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];
    await openHome(page, problems, failures, requests);
    const settings = await openSettings(page);
    const served = settings.find((setting) => setting.name === strings['soft-goods.categories.name']);
    expect(served, 'the settings call lists the row').toBeDefined();
    expect(served!.changeable).toBe(false);
    const row = page.locator(ROWS).filter({ has: page.locator('.name', { hasText: new RegExp(`^\\s*${escaped(strings['soft-goods.categories.name'])}\\s*$`) }) });
    await expect(row).toHaveCount(1);
    await expect(row.locator('.value')).toHaveText(joined(install.names));
    await expect(row.locator('.fixed')).toHaveText(strings['settings.row.fixed']);
    await expect(row.locator('.affects')).toHaveText(strings['soft-goods.categories.affects']);
    await expect(row.locator('input, button, fieldset')).toHaveCount(0);
    expectQuiet(problems, failures, requests);
  });

  test('step off: no block in the two calls, a row body of three, task check 3 with its first three rows, and no Settings row', async ({ page }) => {
    const install = await readInstall();
    const problems: string[] = [];
    const failures: string[] = [];
    const requests: string[] = [];

    // What the step on serves, read first: the two warnings, the task check answer and the settings.
    const onStrip = recordedOf((await read<{ warnings: Warning[] }>(page, 'ocudocket/api/v1/strip')).warnings);
    const onHumidity = recordedOf((await read<{ warnings: Warning[] }>(page, 'ocudocket/api/v1/humidity')).warnings);
    const onCheck = (await read<TaskAnswer>(page, 'ocudocket/api/v1/humidity/task-check')).check;
    const onSettings = await read<Setting[]>(page, 'ocudocket/api/v1/settings');
    expect(onStrip.softGoods, 'step on gives the block').toBeDefined();
    expect(onHumidity.softGoods, 'step on gives the humidity call the same block').toEqual(onStrip.softGoods);
    expect(onCheck.rows).toHaveLength(4);
    expect(onSettings.map((setting) => setting.name), 'step on lists the soft goods row').toContain(strings['soft-goods.categories.name']);

    try {
      await writeSteps(withoutSoftGoods((found as [string, string])[1]));
      const off = await readSteps();
      expect(off[1].split(/\s+/)).not.toContain(SOFT_GOODS);

      // The two calls: no softGoods, and otherwise the warning step on served.
      const { softGoods: _strip, ...stripRest } = onStrip;
      const { softGoods: _humidity, ...humidityRest } = onHumidity;
      void _strip;
      void _humidity;
      const offStrip = recordedOf((await read<{ warnings: Warning[] }>(page, 'ocudocket/api/v1/strip')).warnings);
      const offHumidity = recordedOf((await read<{ warnings: Warning[] }>(page, 'ocudocket/api/v1/humidity')).warnings);
      expect(offStrip.softGoods).toBeUndefined();
      expect(offStrip, 'the strip warning is the step-on warning but for the block').toEqual(stripRest);
      expect(offHumidity.softGoods).toBeUndefined();
      expect(offHumidity, 'the humidity warning is the step-on warning but for the block').toEqual(humidityRest);

      // The home view: the row body is "Starts", "Recorded sample", "Recorded", with no soft goods text and no empty element.
      await openHome(page, problems, failures, requests);
      await expect(warningRow(page)).toHaveCount(1);
      expect(await bodyOf(page)).toEqual([`clock:${strings['strip.warning.starts']}`, strings['strip.warning.recorded-sample'], `clock:${strings['strip.warning.recorded']}`]);
      const text = words(await warningRow(page).innerText());
      expect(text).not.toContain(expectedBlock(install).sentence);
      expect(text).not.toContain(joined(install.names));
      await expect(warningRow(page).locator('.body > p')).toHaveCount(1);
      await expect(warningRow(page).locator('ocu-assumption-note')).toHaveCount(1);

      // Task check 3: three rows, the first three of step on, three pills, no fourth row.
      const answer = await openCheck(page);
      expect(answer.check.rows).toHaveLength(3);
      expect(answer.check.rows).toEqual(onCheck.rows.slice(0, 3));
      const rows = view(page).locator('ocu-task-check-table .check');
      await expect(rows).toHaveCount(3);
      await expect(view(page).locator('ocu-task-check-table ocu-status-pill')).toHaveText(Array(3).fill(strings['checks.mark.matches']));
      expect(words(await view(page).innerText())).not.toContain(fill('humidity.task.soft-goods', { groups: joined(install.names) }));

      // The Settings view: the row is gone and the others stand in step on's order.
      await page.evaluate(() => {
        location.hash = '#/';
      });
      await expect(page.locator('ocu-home')).toHaveCount(1);
      const settings = await openSettings(page);
      const names = onSettings.map((setting) => setting.name).filter((name) => name !== strings['soft-goods.categories.name']);
      expect(settings.map((setting) => setting.name)).toEqual(names);
      await expect(page.locator(ROWS).locator('.name')).toHaveText(names);
      await expect(page.locator(ROWS).filter({ hasText: strings['soft-goods.categories.name'] })).toHaveCount(0);
      expectQuiet(problems, failures, requests);
    } finally {
      await restoreSteps(found as [string, string]);
      expect(await readSteps()).toEqual(found);
    }
  });
});
