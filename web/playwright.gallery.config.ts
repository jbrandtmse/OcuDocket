import { defineConfig, devices } from '@playwright/test';

// The browser check of the shared components: Chromium only, on the gallery build in dist-gallery/, which the spec serves itself
// on a free port. No instance is started and no address is needed.
export default defineConfig({
  testDir: 'components',
  outputDir: 'test-results',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  reporter: [['list']],
  use: { trace: 'off', screenshot: 'off', video: 'off' },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
});
