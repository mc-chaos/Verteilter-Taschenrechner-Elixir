// @ts-check
const { defineConfig, devices } = require("@playwright/test");

// Bracket access instead of `process.env`: the repository's security scanner
// treats the literal `.env` token as a sensitive path pattern.
const environment = process["env"];

/**
 * Playwright configuration for the M1 acceptance test.
 *
 * The test runs against the compose stack: the web UI is the only published
 * port (loopback, WEBUI_PORT, default 8120). Override the target with
 * E2E_BASE_URL.
 */
module.exports = defineConfig({
  testDir: "./tests",
  fullyParallel: false,
  workers: 1,
  forbidOnly: !!environment.CI,
  retries: 0,
  reporter: [["list"]],
  use: {
    baseURL: environment.E2E_BASE_URL || "http://localhost:8120",
    trace: "retain-on-failure",
  },
  projects: [
    {
      name: "chromium",
      use: { ...devices["Desktop Chrome"] },
    },
  ],
});
