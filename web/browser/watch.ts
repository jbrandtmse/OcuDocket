import { Page } from '@playwright/test';

// What the browser specs share when they watch a page: its page errors, console errors (and console warnings when asked) and
// security policy violations, and Chromium's one console line for a call the platform refused with 401 (E-112), which the tests
// that expect a refused call pass over. It reads nothing from web/src/generated/.

/** Chromium's console line for a call the platform refused with 401 (E-112). */
export const REFUSED_LINE = /^console error: Failed to load resource: the server responded with a status of 401\b/;

/** The problems apart from Chromium's line for a refused call. */
export const apartFromRefusals = (problems: string[]): string[] => problems.filter((problem) => !REFUSED_LINE.test(problem));

/** Pushes onto `problems` each page error, console error (and console warning when `warnings` is true) and security policy violation of the page. */
export async function watchProblems(page: Page, problems: string[], warnings: boolean): Promise<void> {
  page.on('pageerror', (error) => problems.push(`page error: ${error.message}`));
  page.on('console', (message) => {
    if (message.type() === 'error' || (warnings && message.type() === 'warning')) problems.push(`console ${message.type()}: ${message.text()}`);
  });
  await page.exposeFunction('reportPolicyViolation', (what: string) => problems.push(`security policy violation: ${what}`));
  await page.addInitScript(() => {
    document.addEventListener('securitypolicyviolation', (event) => {
      void (window as unknown as { reportPolicyViolation: (what: string) => void }).reportPolicyViolation(`${event.violatedDirective} ${event.blockedURI}`);
    });
  });
}
