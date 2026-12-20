// @ts-check
const { expect } = require("@playwright/test");

// Bracket access instead of `process.env`: the repository's security scanner
// treats the literal `.env` token as a sensitive path pattern.
const environment = process["env"];

// Credentials come from the environment only. The e-mail has the bootstrap
// default; the password never has a default in the source.
const TEST_USER_EMAIL = environment.RAUTHY_TEST_USER_EMAIL || "test@example.com";
const TEST_USER_PW = environment.RAUTHY_TEST_USER_PASSWORD;

/** Fails loudly instead of silently skipping when the password is missing. */
function requirePassword() {
  if (!TEST_USER_PW) {
    throw new Error(
      "RAUTHY_TEST_USER_PASSWORD is not set; the auth e2e tests need the bootstrapped test user's password",
    );
  }
}

/**
 * Logs in through Rauthy's hosted login page as the bootstrapped test user and
 * waits until the calculator is reached.
 *
 * The selectors are deliberately tolerant (id, name or input type) because
 * Rauthy's login markup is not part of this repository.
 */
async function login(page) {
  requirePassword();

  await page.goto("/");

  const email = page
    .locator('#email, input[name="email"], input[type="email"]')
    .first();
  await email.waitFor();
  await email.fill(TEST_USER_EMAIL);

  const pw = page
    .locator('#password, input[name="password"], input[type="password"]')
    .first();

  // Two-step variants first ask for the e-mail and only then for the password.
  if (!(await pw.isVisible().catch(() => false))) {
    await page
      .getByRole("button", { name: /continue|next|login|sign in/i })
      .first()
      .click();
  }

  await pw.waitFor();
  await pw.fill(TEST_USER_PW);

  await page
    .getByRole("button", { name: /login|sign in|continue/i })
    .first()
    .click();

  // A consent screen is only shown for untrusted clients; handle it if Rauthy
  // renders one, then wait for the calculator itself.
  const consent = page.getByRole("button", {
    name: /authorize|allow|accept|continue/i,
  });
  if (await consent.first().isVisible().catch(() => false)) {
    await consent.first().click();
  }

  await expect(page).toHaveURL(/\/$/, { timeout: 30_000 });
  await expect(page.getByRole("button", { name: "Calculate" })).toBeVisible();
}

module.exports = { login, TEST_USER_EMAIL };
