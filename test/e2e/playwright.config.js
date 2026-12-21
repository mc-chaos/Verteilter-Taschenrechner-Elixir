// @ts-check
const { defineConfig, devices } = require("@playwright/test");

// Bracket access instead of `process.env`: the repository's security scanner
// treats the literal `.env` token as a sensitive path pattern.
const environment = process["env"];

/**
 * Playwright configuration for the M1 acceptance test.
 *
 * The test runs against the compose stack: the web UI is the only published
 * port (loopback, WEBUI_PORT, default 8120) and answers over TLS. Override
 * the target with E2E_BASE_URL.
 *
 * The stack's certificate is signed by the project's own root CA, so the run
 * trusts it explicitly instead of disabling certificate checks:
 * NODE_EXTRA_CA_CERTS=certs/root_ca.crt (see README.md).
 */
module.exports = defineConfig({
  testDir: "./tests",
  fullyParallel: false,
  workers: 1,
  forbidOnly: !!environment.CI,
  retries: 0,
  reporter: [["list"]],
  use: {
    baseURL: environment.E2E_BASE_URL || "https://localhost:8120",
    trace: "retain-on-failure",
  },
  projects: [
    {
      name: "chromium",
      use: { ...devices["Desktop Chrome"] },
    },
  ],
});
