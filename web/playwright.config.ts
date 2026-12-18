import { defineConfig, devices } from '@playwright/test';

// The browser check of the built screen: Chromium only, against the address in OCD_SCREEN_URL (the printed address of an
// install). No server is started here; the install tier starts the instance.
export default defineConfig({
  testDir: 'browser',
  outputDir: 'test-results',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  reporter: [['list']],
  use: { trace: 'off', screenshot: 'off', video: 'off' },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
});
