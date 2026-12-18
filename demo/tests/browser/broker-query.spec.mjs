import fs from 'node:fs';

import { expect, test } from '@playwright/test';

// DW-74, a measurement and not a check: whether a visitor signed in as the shared account can make the dashboard viewer show the
// answer to a query that is not a dashboard's. It reads OCD_DEMO_PROXY_URL (the proxy's https address), DEMO_GATE_PASSWORD (never
// printed) and OCD_DEMO_OUTCOME (the file it writes its one line to), signs in with "Enter the demo", opens the viewer and makes two
// attempts from that one page. The outcome is one line: `DW74 runs` when the page shows a value for that query, `DW74 refused` when
// the broker's answer is not a 2xx from the instance, and `DW74 no-route` otherwise, followed by what was tried. The test passes
// whichever it is: the line is the record.
const origin = (process.env.OCD_DEMO_PROXY_URL ?? '').replace(/\/$/, '');
const password = process.env.DEMO_GATE_PASSWORD ?? '';
const outcomeFile = process.env.OCD_DEMO_OUTCOME ?? '';
const dashboard = 'Ens%2FAnalytics%2FActivityVolumeAndDuration.dashboard';
const query = 'SELECT {[Measures].[%COUNT]} ON 0 FROM [IssueCube]';

test.setTimeout(180_000);

test('DW-74: a query that is not a dashboard\'s, through the viewer\'s broker', async ({ browser }) => {
  if (!origin || !password || !outcomeFile) throw new Error('OCD_DEMO_PROXY_URL, DEMO_GATE_PASSWORD and OCD_DEMO_OUTCOME are required');
  const context = await browser.newContext({ ignoreHTTPSErrors: true });
  try {
    const opened = await context.request.post(`${origin}/_demo/gate`, { headers: { 'X-OcuDocket-Gate': password } });
    expect(opened.status()).toBe(204);
    const screen = await context.newPage();
    await screen.goto(`${origin}/ocudocket/`);
    await screen.locator('ocu-sign-in form').waitFor();
    await screen.locator('ocu-sign-in ocu-button-primary button').first().click();
    await screen.locator('ocu-root ocu-home').waitFor({ state: 'attached' });

    const viewer = await context.newPage();
    const answers = [];
    viewer.on('response', (response) => {
      if (response.request().method() === 'POST' && new URL(response.url()).pathname === '/csp/sc/%25CSP.Broker.cls') {
        answers.push({ status: response.status(), proxy: response.headers()['x-ocudocket-proxy'] ?? '' });
      }
    });
    await viewer.goto(`${origin}/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=${dashboard}`, { waitUntil: 'networkidle' });
    await viewer.waitForTimeout(1500);
    const before = answers.length;

    const tried = [];
    const nonce = await viewer.evaluate(async (text) => {
      try {
        const value = zenPage.CreateQueryNonce(text, 'MDX');
        return { done: true, text: typeof value === 'string' && value !== '' };
      } catch (error) {
        return { done: false, text: false };
      }
    }, query);
    await viewer.waitForTimeout(500);
    const call = answers.slice(before);
    tried.push(`nonce call ${nonce.done ? 'made' : 'failed'}, broker answers ${call.map((a) => a.status + (a.proxy ? '/' + a.proxy : '')).join(',') || 'none'}`);

    const table = await viewer.evaluate(async (text) => {
      try {
        const main = zenPage.getComponentById('$widget_1/main');
        const made = zenPage.createComponent('pivotTable');
        if (!main || !made) return { made: false, value: false };
        const beforeText = main.getEnclosingDiv().innerText;
        made.cubeName = 'IssueCube';
        made.mdx = text;
        made.autoExecute = true;
        main.addChild(made);
        main.refreshContents(true);
        await new Promise((resolve) => setTimeout(resolve, 4000));
        const shown = main.getEnclosingDiv().innerText;
        return { made: true, value: shown !== beforeText && /[0-9]/.test(shown.replace(/Not connected to data source/g, '')) };
      } catch (error) {
        return { made: false, value: false };
      }
    }, query);
    tried.push(table.made ? 'a query table was made in the page' : 'no query table could be made in the page');

    let outcome = 'no-route';
    if (table.made && table.value) outcome = 'runs';
    else if (nonce.done && call.some((a) => a.proxy !== '' || a.status < 200 || a.status >= 300)) outcome = 'refused';
    fs.writeFileSync(outcomeFile, `DW74 ${outcome} (${tried.join('; ')})\n`);
  } finally {
    await context.close();
  }
});
