// @ts-check
const { test, expect } = require("@playwright/test");
const {
  CALC_FORM,
  EMAIL_FIELD,
  PASSWORD_FIELD,
  TEST_USER_EMAIL,
  login,
  logout,
  openLogin,
  submitCredentials,
} = require("./support/auth");

const INVALID_LOGIN_VALUE = "synthetic-invalid-login-value";

test("an anonymous browser is redirected to the Rauthy login and blocked from the API", async ({
  page,
}) => {
  await openLogin(page);

  await expect(page).toHaveURL(/\/auth\/v1\/oidc\/authorize\?/);
  await expect(page.locator(EMAIL_FIELD).first()).toBeVisible();
  await expect(page.locator(CALC_FORM)).toHaveCount(0);

  const response = await page.request.get("/api/history");
  expect(response.status()).toBe(401);
  expect(await response.json()).toEqual({ error: "unauthorized" });
});

test("the bootstrapped test user logs in through Rauthy and reaches the calculator", async ({
  page,
}) => {
  await login(page);

  await expect(page).toHaveURL(/\/$/);
  await expect(page.locator("h1")).toHaveText("Distributed Calculator");
  await expect(page.locator(CALC_FORM)).toBeVisible();
  await expect(page.locator('button[type="submit"]')).toBeVisible();
});

test("a rejected login stays at Rauthy and grants no session", async ({
  page,
}) => {
  await openLogin(page);

  await submitCredentials(page, TEST_USER_EMAIL, INVALID_LOGIN_VALUE);

  // Rauthy shows the rejection and keeps the login form open; the calculator
  // and the API stay closed.
  await expect(page.getByText("Invalid credentials")).toBeVisible({
    timeout: 15_000,
  });
  await expect(page.locator(CALC_FORM)).toHaveCount(0);
  await expect(page).toHaveURL(/\/auth\/v1\/oidc\/authorize\?/);
  await expect(
    page.locator(EMAIL_FIELD).or(page.locator(PASSWORD_FIELD)).first(),
  ).toBeVisible({ timeout: 15_000 });

  const response = await page.request.get("/api/history");
  expect(response.status()).toBe(401);
  expect(await response.json()).toEqual({ error: "unauthorized" });

  await openLogin(page);
  await expect(page.locator(CALC_FORM)).toHaveCount(0);
});

test("logout drops the session and protects the calculator again", async ({
  page,
}) => {
  await login(page);
  await logout(page);

  await openLogin(page);
  await expect(page).toHaveURL(/\/auth\/v1\/oidc\/authorize\?/);
  await expect(page.locator(CALC_FORM)).toHaveCount(0);
});
