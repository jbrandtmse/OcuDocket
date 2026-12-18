import { expect, test } from '@playwright/test';

// The integration row of the screen: the address an install prints opens the sign-in, and a sign-in with the install's account opens
// the built screen: the frame's header with Sign out, and an empty home view. It needs OCD_SCREEN_URL, the printed address with its trailing slash, and the account in
// OCD_SCREEN_USER and OCD_SCREEN_PASSWORD (never printed).
test('the printed address opens the sign-in, and signing in opens the shell with its header and an empty home view', async ({ page }) => {
  const address = process.env['OCD_SCREEN_URL'];
  if (!address) {
    throw new Error('OCD_SCREEN_URL is required: the address the install printed');
  }
  const user = process.env['OCD_SCREEN_USER'];
  const password = process.env['OCD_SCREEN_PASSWORD'];
  if (!user || !password) {
    throw new Error('OCD_SCREEN_USER and OCD_SCREEN_PASSWORD are required: the account the install printed');
  }
  const origin = new URL(address).origin;
  const problems: string[] = [];
  const requests: string[] = [];
  page.on('pageerror', (error) => problems.push(`page error: ${error.message}`));
  page.on('console', (message) => {
    if (message.type() === 'error') problems.push(`console error: ${message.text()}`);
  });
  page.on('request', (request) => requests.push(request.url()));

  await page.goto(address);

  await expect(page.locator('ocu-root ocu-sign-in')).toHaveCount(1);
  await expect(page.locator('ocu-root ocu-home')).toHaveCount(0);
  await page.locator('#ocu-sign-in-name').fill(user);
  await page.locator('#ocu-sign-in-password').fill(password);
  await page.locator('ocu-sign-in ocu-button-primary button').click();

  await expect(page.locator('ocu-root ocu-home')).toHaveCount(1);
  await expect(page.locator('ocu-root ocu-app-header header button.link-standalone')).toHaveCount(1);
  await expect(page).toHaveURL(/#\/$/);
  expect(problems).toEqual([]);
  const foreign = requests.filter((url) => /^https?:/.test(url) && new URL(url).origin !== origin);
  expect(foreign).toEqual([]);
});
