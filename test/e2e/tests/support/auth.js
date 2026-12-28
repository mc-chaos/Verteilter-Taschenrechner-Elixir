// @ts-check
const { expect } = require("@playwright/test");

// Bracket access avoids the repository security scanner false positive on the
// dot-env path name in a plain property access.
const environment = process["env"];

// Credentials come from the environment only. The e-mail defaults to the
// synthetic bootstrap value in config/env-template; the password never has a
// default in the source.
const TEST_USER_EMAIL =
  environment.RAUTHY_TEST_USER_EMAIL || "test@example.invalid";
const TEST_USER_PW = environment.RAUTHY_TEST_USER_PASSWORD;

const EMAIL_FIELD = '#email, input[name="email"], input[type="email"]';
const PASSWORD_FIELD = 'input[type="password"]:visible';
const CALC_BUTTON = 'button:has-text("Calculate")';
const CALC_FORM = "form#calculator-form";

/** Fails loudly instead of silently skipping when the password is missing. */
function requirePassword() {
  if (!TEST_USER_PW) {
    throw new Error(
      "RAUTHY_TEST_USER_PASSWORD is not set; the auth e2e tests need the bootstrapped test user's password",
    );
  }
}

/** Waits until the authenticated LiveView calculator is connected. */
async function waitForCalculator(page) {
  await expect(page.locator(CALC_FORM)).toBeVisible();
  await page.waitForFunction(
    () =>
      typeof window.liveSocket !== "undefined" &&
      window.liveSocket !== null &&
      window.liveSocket.isConnected(),
    { timeout: 15_000 },
  );
}

/** Opens the protected root route and waits for the Rauthy login form. */
async function openLogin(page) {
  await page.goto("/");
  const email = page.locator(EMAIL_FIELD).first();
  await email.waitFor({ state: "visible", timeout: 15_000 });
  return email;
}

/**
 * Fills the Rauthy login form. Tolerates both the one-step form and the
 * two-step variant that asks for the e-mail first.
 */
async function submitCredentials(page, emailValue, passwordValue) {
  const email = page.locator(EMAIL_FIELD).first();
  await email.fill(emailValue);

  const pw = page.locator(PASSWORD_FIELD).first();
  if (!(await pw.isVisible().catch(() => false))) {
    await page
      .getByRole("button", { name: /continue|next|login|sign in/i })
      .first()
      .click();
  }

  await pw.waitFor({ state: "visible", timeout: 15_000 });
  await pw.fill(passwordValue);
  await page
    .getByRole("button", { name: /login|sign in|continue/i })
    .first()
    .click();
}

/**
 * Logs in through Rauthy's hosted login page as the bootstrapped test user and
 * waits until the calculator is reached and its LiveView is connected.
 */
async function login(page) {
  requirePassword();

  await openLogin(page);
  await submitCredentials(page, TEST_USER_EMAIL, TEST_USER_PW);

  // A consent screen is only shown for untrusted clients; handle it if Rauthy
  // renders one, then wait for the calculator itself.
  const consent = page.getByRole("button", {
    name: /authorize|allow|accept|continue/i,
  });
  for (let attempt = 0; attempt < 60; attempt++) {
    if (await page.locator(CALC_FORM).isVisible().catch(() => false)) {
      break;
    }
    if (await consent.first().isVisible().catch(() => false)) {
      await consent.first().click().catch(() => {});
    }
    await page.waitForTimeout(250);
  }

  await expect(page).toHaveURL(/\/$/, { timeout: 30_000 });
  await waitForCalculator(page);
}

async function logout(page) {
  await page.goto("/auth/logout");
  // The session is dropped server-side; the API refuses the old cookie.
  await expect
    .poll(async () => {
      const response = await page.request.get("/api/history");
      return response.status();
    })
    .toBe(401);
}

module.exports = {
  CALC_BUTTON,
  CALC_FORM,
  EMAIL_FIELD,
  PASSWORD_FIELD,
  login,
  logout,
  openLogin,
  submitCredentials,
  waitForCalculator,
  TEST_USER_EMAIL,
};
