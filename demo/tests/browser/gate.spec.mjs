import { expect, test } from '@playwright/test';

// The gate and the token sign-in through the demo's proxy, in one browser context: the gate page, a wrong password, the right
// one, "Enter the demo", a reload, a new tab, and then the IRIS BI user portal and the dashboard viewer. It reads
// OCD_DEMO_PROXY_URL (the proxy's https address) and DEMO_GATE_PASSWORD (the gate's password, never printed). The instance must
// have the demo setting on and the gate on.
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const SESSION_KEY = 'ocudocket.session';
const dashboard = 'Ens%2FAnalytics%2FActivityVolumeAndDuration.dashboard';

test.describe.configure({ mode: 'serial' });
test.setTimeout(180_000);
test.beforeAll(() => {
  if (!origin || !password) throw new Error('OCD_DEMO_PROXY_URL and DEMO_GATE_PASSWORD are required');
});

let context;
let page;
const requests = [];
const responses = [];
const brokerPosts = [];

test.beforeAll(async ({ browser }) => {
  context = await browser.newContext({ ignoreHTTPSErrors: true });
  page = await context.newPage();
  page.on('request', (request) => requests.push(request.url()));
  page.on('response', (response) =>
    responses.push({
      url: response.url(),
      method: response.request().method(),
      status: response.status(),
      proxy: response.headers()['x-ocudocket-proxy'] ?? '',
    }),
  );
});

test.afterAll(async () => {
  await context?.close();
});

const tokens = (p) =>
  p.evaluate((key) => {
    const held = JSON.parse(sessionStorage.getItem(key) ?? 'null');
    return held?.access ?? '';
  }, SESSION_KEY);

const gateCookie = async () => (await context.cookies()).filter((c) => c.name === 'ocudocket_gate');

test('the gate page shows at the asked-for address and loads nothing from another site', async () => {
  await page.goto(`${origin}/ocudocket/`);
  await expect(page.locator('#gate-form')).toBeVisible();
  await expect(page.locator('h1')).not.toBeEmpty();
  expect(new URL(page.url()).pathname).toBe('/ocudocket/');
  await expect(page.locator('#gate-password')).toHaveAttribute('autocomplete', 'current-password');
  await page.evaluate(() => document.fonts.ready);
  const faces = await page.evaluate(() => [...document.fonts].filter((f) => f.status === 'loaded').map((f) => f.family));
  expect(faces.length, 'the proxy serves its own fonts').toBeGreaterThanOrEqual(2);
  expect(requests.filter((url) => !url.startsWith(origin + '/')), 'every request is to the proxy itself').toEqual([]);
  expect(responses.every((r) => r.status === 200), 'the gate page and its files are 200').toBe(true);
  expect(await gateCookie()).toEqual([]);
});

test('a wrong password sets no cookie and says so', async () => {
  await page.locator('#gate-password').fill(`${password}x`);
  await page.locator('#gate-form button').click();
  const wrong = await page.locator('#gate-notice').getAttribute('data-wrong');
  expect(wrong, 'the page holds its wrong-password line').toBeTruthy();
  await expect(page.locator('#gate-notice')).toHaveText(wrong);
  await expect(page.locator('#gate-password')).toHaveValue('');
  expect(await gateCookie()).toEqual([]);
  await expect(page.locator('#gate-form')).toBeVisible();
});

test('the right password reloads the asked-for address into the sign-in', async () => {
  await page.locator('#gate-password').fill(password);
  await page.locator('#gate-form button').click();
  await page.locator('ocu-sign-in form').waitFor();
  expect(new URL(page.url()).pathname).toBe('/ocudocket/');
  const cookies = await gateCookie();
  expect(cookies.length).toBe(1);
  expect(cookies[0].httpOnly).toBe(true);
  expect(cookies[0].secure).toBe(true);
  expect(cookies[0].sameSite).toBe('Lax');
  expect(await tokens(page)).toBe('');
});

test('Enter the demo opens Sam\'s screen with tokens in session storage', async () => {
  await page.locator('ocu-sign-in ocu-button-primary button').first().click();
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
  await expect(page.locator('ocu-root ocu-sign-in')).toHaveCount(0);
  expect(await tokens(page)).not.toBe('');
});

test('a reload keeps the sign-in and the view', async () => {
  await page.reload();
  await page.locator('ocu-root ocu-home').waitFor({ state: 'attached' });
  await expect(page.locator('ocu-root ocu-sign-in')).toHaveCount(0);
  expect(await tokens(page)).not.toBe('');
});

test('a new tab passes the gate and shows the sign-in with no token', async () => {
  const other = await context.newPage();
  await other.goto(`${origin}/ocudocket/`);
  await other.locator('ocu-sign-in form').waitFor();
  expect(await tokens(other)).toBe('');
  await other.close();
});

for (const [name, path] of [
  ['the IRIS BI user portal', '/csp/sc/_DeepSee.UserPortal.Home.zen'],
  ['the dashboard viewer', `/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=${dashboard}`],
]) {
  test(`${name} opens through the proxy with no sign-in form, and every request is answered by the proxy's own origin`, async () => {
    const seen = [];
    const listen = (response) =>
      seen.push({ url: response.url(), method: response.request().method(), status: response.status(), proxy: response.headers()['x-ocudocket-proxy'] ?? '' });
    const viewer = await context.newPage();
    viewer.on('response', listen);
    await viewer.goto(`${origin}${path}`, { waitUntil: 'networkidle' });
    await viewer.waitForTimeout(1500);
    expect(await viewer.locator('input[name="IRISPassword"]').count(), 'no platform sign-in form').toBe(0);
    expect(seen.length).toBeGreaterThan(5);
    const foreign = seen.filter((r) => !r.url.startsWith(origin + '/'));
    expect(foreign, 'nothing is requested from another origin').toEqual([]);
    const bad = seen.filter((r) => !((r.status >= 200 && r.status < 300) || r.status === 304) || r.proxy !== '');
    expect(bad.map((r) => `${r.method} ${new URL(r.url).pathname} ${r.status} ${r.proxy}`), 'every answer is 2xx or 304, none from the proxy as a refusal').toEqual([]);
    brokerPosts.push(...seen.filter((r) => r.method === 'POST' && new URL(r.url).pathname === '/csp/sc/%25CSP.Broker.cls'));
    await viewer.close();
  });
}

test('at least one broker POST was made and answered 2xx through the proxy', () => {
  expect(brokerPosts.length).toBeGreaterThanOrEqual(1);
  expect(brokerPosts.every((r) => r.status >= 200 && r.status < 300 && r.proxy === '')).toBe(true);
});
