// @ts-check
const { expect } = require("@playwright/test");
const { waitForCalculator } = require("./auth");

const UUID_V4 =
  /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;

async function gotoCalculator(page) {
  await page.goto("/");
  await waitForCalculator(page);
}

async function calculate(page, left, operator, right) {
  await page.locator('input[name="left"]').fill(left);
  await page.locator('select[name="operator"]').selectOption(operator);
  await page.locator('input[name="right"]').fill(right);
  await page.locator('button[type="submit"]').click();
}

async function csrfToken(page) {
  const token = await page
    .locator('meta[name="csrf-token"]')
    .getAttribute("content");
  expect(token).toBeTruthy();
  return token;
}

async function getHistory(page) {
  const response = await page.request.get("/api/history");
  expect(response.status()).toBe(200);
  const body = await response.json();
  expect(Array.isArray(body)).toBe(true);
  return body;
}

async function submitViaApi(page, { left, right, operator }) {
  const token = await csrfToken(page);
  const response = await page.request.post("/api/calculate", {
    headers: { "x-csrf-token": token },
    data: { left, right, operator },
  });
  expect(response.status()).toBe(202);
  const body = await response.json();
  expect(body.status).toBe("accepted");
  expect(body.id).toMatch(UUID_V4);
  return body;
}

module.exports = {
  UUID_V4,
  calculate,
  csrfToken,
  getHistory,
  gotoCalculator,
  submitViaApi,
};
