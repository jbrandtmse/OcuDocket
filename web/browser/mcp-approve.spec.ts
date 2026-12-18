import { execFile } from 'node:child_process';
import path from 'node:path';

import { Locator, Page, expect, test } from '@playwright/test';

import { runCi } from '../tools/common.mjs';
import { root, signIn } from './stack';
import { watchProblems } from './watch';

// Sam's screen while the MCP server's approve tool approves a decision (Story 29.2). It runs only when OCD_MCP_STACK names a
// ci/stack.sh stack (ci/tier3/mcp-approve.test.sh sets it), with OCD_MCP_SCREEN_URL the screen's address with its trailing slash and
// OCD_SCREEN_USER and OCD_SCREEN_PASSWORD the account (never printed). Each test restores the stack first, so a decision is open and
// listed again, then starts the server over stdio as a person's client would, signs in on the screen, and approves a decision that has
// the option labeled leave-as-is (it moves no figure, so the count is exactly one lower):
//   1. on the home view, the row goes and the count falls with no reload, no message and no "Changed" mark;
//   2. on an opened decision, the view turns read-only at the next check: the approved line, the chosen option, no radio, no Approve;
//   3. an Approve pressed before that check is refused with the one refusal message.
// The tool is called through mcp/test/stack/call.mjs, which starts the server over stdio in a process of its own, and the catalogs'
// words are read inside the tests, so collecting this file in a run that does not set the variable loads nothing of mcp/.
const stack = process.env['OCD_MCP_STACK'] ?? '';
const address = process.env['OCD_MCP_SCREEN_URL'] ?? '';
const user = process.env['OCD_SCREEN_USER'] ?? '';
const password = process.env['OCD_SCREEN_PASSWORD'] ?? '';

interface Option {
  id: string;
  name: string;
  amount: { value: string } | null;
  labels: string[];
}

/** An open decision of the list, with its option labeled leave-as-is. */
interface Target {
  uid: string;
  title: string;
  none: Option;
}

interface Figure {
  text: string;
  value: string;
}

interface DecisionList {
  data: { count: Figure; groups: Array<{ decisions: Array<{ uid: string; title: string }> }> };
}

interface ToolResult {
  isError?: boolean;
  content: Array<{ type: string; text: string }>;
}

const origin = (): string => new URL(address).origin;
const authorization = (): string => `Basic ${Buffer.from(`${user}:${password}`).toString('base64')}`;

/** The screen's own call: a GET with HTTP Basic. */
async function api<T>(suffix: string): Promise<{ status: number; json: T }> {
  const response = await fetch(`${origin()}/ocudocket/api${suffix}`, { headers: { Authorization: authorization(), 'X-OcuDocket-Channel': 'screen' }, signal: AbortSignal.timeout(60_000) });
  return { status: response.status, json: (await response.json().catch(() => null)) as T };
}

/** The listed decisions that have an option labeled leave-as-is, in the list's order. */
async function targets(): Promise<Target[]> {
  const list = await api<DecisionList>('/v1/decisions');
  if (list.status !== 200) return [];
  const found: Target[] = [];
  for (const row of list.json.data.groups.flatMap((group) => group.decisions)) {
    const read = await api<{ data: { state: string; options: Option[] } }>(`/v1/decisions/${encodeURIComponent(row.uid)}`);
    const none = read.status === 200 && read.json.data.state === 'open' ? read.json.data.options.find((option) => option.labels.includes('leave-as-is')) : undefined;
    if (none !== undefined) found.push({ uid: row.uid, title: row.title, none });
  }
  return found;
}

/** Puts the stack back to its saved copy (every decision open and listed again) and waits until a decision with a leave-as-is option is listed. */
async function restored(): Promise<Target[]> {
  await new Promise<void>((resolve, reject) => {
    execFile('bash', [path.join(root, 'ci', 'stack.sh'), 'restore', '--name', stack], { timeout: 240_000, maxBuffer: 16 * 1024 * 1024 }, (error) => (error ? reject(error) : resolve()));
  });
  const until = Date.now() + 300_000;
  for (;;) {
    const found = await targets().catch(() => []);
    if (found.length > 0) return found;
    if (Date.now() > until) throw new Error('no decision with a leave-as-is option was listed 300 seconds after the restore');
    await new Promise((done) => setTimeout(done, 3000));
  }
}

let words: Record<string, string> | null = null;
function strings(): Record<string, string> {
  words ??= JSON.parse(runCi(root, 'catalogs.py', ['dump', root])) as Record<string, string>;
  return words;
}

/** The problems of a page apart from Chromium's line for the refused press (409), which only the refusal test expects. */
const apartFromThePress = (problems: string[]): string[] => problems.filter((problem) => !/status of 409\b/.test(problem));

/** One call of a tool through the server, started over stdio for the call with the screen's account. */
function callTool(name: string, args: unknown): Promise<ToolResult> {
  const env = { PATH: process.env['PATH'] ?? '', OCUDOCKET_MCP_URL: origin(), OCUDOCKET_MCP_USER: user, OCUDOCKET_MCP_PASSWORD: password };
  return new Promise((resolve, reject) => {
    execFile(process.execPath, ['test/stack/call.mjs', name, JSON.stringify(args)], { cwd: path.join(root, 'mcp'), env, timeout: 180_000, maxBuffer: 16 * 1024 * 1024 }, (error, stdout, stderr) => {
      if (error) {
        reject(new Error(`the tool call failed: ${stderr.trim().split('\n').pop() || error.message}`.split(password).join('(password)')));
        return;
      }
      try {
        resolve(JSON.parse(stdout) as ToolResult);
      } catch {
        reject(new Error('the tool call printed no JSON'));
      }
    });
  });
}

/** The tool's answer: not an error, and an applied outcome. */
async function approve(target: Target): Promise<void> {
  const result = await callTool('approve_decision', { uid: target.uid, optionId: target.none.id, amountShown: null });
  expect(result.isError, result.content.map((block) => block.text).join(' ')).toBeUndefined();
  expect(result.content).toHaveLength(1);
  expect((JSON.parse(result.content[0].text) as { data: { outcome: string } }).data.outcome).toBe('applied');
}

test.describe('the approve tool, with Sam\'s screen open', () => {
  test.skip(stack === '', 'OCD_MCP_STACK does not name a stack');
  test.describe.configure({ mode: 'serial', timeout: 480_000 });
  test.use({ viewport: { width: 1024, height: 768 } });

  let target: Target;

  test.beforeEach(async () => {
    if (!address || !user || !password) throw new Error('OCD_MCP_SCREEN_URL, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required');
    [target] = await restored();
  });

  test.afterEach(async ({ page }) => {
    await page.unrouteAll({ behavior: 'ignoreErrors' });
  });

  /** Opens the screen, signs in and waits for the home view and its count. */
  async function openHome(page: Page): Promise<string[]> {
    const problems: string[] = [];
    await watchProblems(page, problems, false);
    await page.goto(address);
    await signIn(page);
    await page.locator('ocu-decision-count h1').waitFor();
    return problems;
  }

  const rowOf = (page: Page): Locator => page.locator('ocu-decision-row').filter({ hasText: target.title });

  /** Opens the target's decision from the home view and waits for its blocks. */
  async function openDecision(page: Page): Promise<void> {
    await rowOf(page).locator('button').click();
    await expect(page.locator('ocu-decision-detail')).toBeVisible();
    await expect(page.locator('ocu-option-block input.radio').first()).toBeVisible();
  }

  const blockOf = (page: Page): Locator => page.locator('ocu-option-block').filter({ hasText: target.none.name });

  test('on the home view the row goes and the count falls with no reload, no message and no Changed mark', async ({ page }) => {
    const problems = await openHome(page);
    await expect(rowOf(page)).toHaveCount(1);
    const before = (await api<DecisionList>('/v1/decisions')).json.data.count;
    await page.evaluate(() => {
      (window as unknown as { ocuMcpMarker: boolean }).ocuMcpMarker = true;
    });
    await approve(target);
    await expect(rowOf(page)).toHaveCount(0, { timeout: 15_000 });
    const after = (await api<DecisionList>('/v1/decisions')).json.data.count;
    expect(Number(after.value)).toBe(Number(before.value) - 1);
    await expect(page.locator('ocu-decision-count h1')).toHaveText(after.text);
    await expect(page.locator('ocu-approve-notice ocu-result-notice')).toHaveCount(0);
    await expect(page.locator('ocu-decision-count ocu-status-pill')).toHaveCount(0);
    expect(await page.evaluate(() => (window as unknown as { ocuMcpMarker?: boolean }).ocuMcpMarker)).toBe(true);
    expect(problems).toEqual([]);
  });

  test('an opened decision turns read-only at the next check: the approved line, the chosen option, no radio and no Approve', async ({ page }) => {
    const problems = await openHome(page);
    await openDecision(page);
    await page.evaluate(() => {
      (window as unknown as { ocuMcpMarker: boolean }).ocuMcpMarker = true;
    });
    await approve(target);
    await expect(page.locator('ocu-decision-detail .approved-line')).toBeVisible({ timeout: 15_000 });
    await expect(blockOf(page).locator('ocu-status-pill', { hasText: strings()['decision-detail.option.chosen'] })).toHaveCount(1);
    await expect(page.locator('ocu-option-block input.radio')).toHaveCount(0);
    await expect(page.locator('ocu-option-block ocu-button-primary button')).toHaveCount(0);
    expect(await page.evaluate(() => (window as unknown as { ocuMcpMarker?: boolean }).ocuMcpMarker)).toBe(true);
    expect(problems).toEqual([]);
  });

  test('an Approve pressed before that check is refused with the one refusal message', async ({ page }) => {
    const problems = await openHome(page);
    await openDecision(page);
    // The screen learns nothing of the tool's press while its status reads are held.
    const held: Array<() => Promise<void>> = [];
    await page.route('**/ocudocket/api/v1/status', (route) => {
      held.push(() => route.continue());
      return Promise.resolve();
    });
    await approve(target);
    const block = blockOf(page);
    await block.locator('input.radio').check();
    await block.locator('ocu-button-primary button').click();
    const dialog = page.locator('ocu-large-amount-step dialog');
    const notice = page.locator('ocu-approve-notice ocu-result-notice');
    await expect(notice.or(dialog)).toBeVisible();
    if (await dialog.isVisible()) await dialog.locator('ocu-button-primary button').click();
    await expect(notice).toHaveCount(1);
    await expect(notice).toHaveText(strings()['common.error.not-open']);
    await expect(page.locator('ocu-home')).toHaveCount(1);
    await page.unroute('**/ocudocket/api/v1/status');
    for (const release of held) await release().catch(() => undefined);
    expect(apartFromThePress(problems)).toEqual([]);
  });
});
