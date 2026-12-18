// The browser check of the demo's proxy: Chromium only, one worker, against the address in OCD_DEMO_PROXY_URL (the proxy's
// https address, with no trailing slash). The proxy's certificate comes from a local authority, so certificate errors are
// ignored. No server is started here; demo/tests/stack.test.sh and demo/tests/proxy.test.sh start what they need and run this file
// from a scratch folder whose node_modules links to web/node_modules. OCD_DEMO_SPEC names the one spec to run (gate.spec.mjs when unset).
import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
  testDir: '.',
  testMatch: process.env.OCD_DEMO_SPEC || 'gate.spec.mjs',
  outputDir: 'test-results',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  reporter: [['list']],
  use: {
    baseURL: process.env.OCD_DEMO_PROXY_URL,
    ignoreHTTPSErrors: true,
    trace: 'off',
    screenshot: 'off',
    video: 'off',
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'], launchOptions: { args: ['--disable-quic'] } } }],
});
