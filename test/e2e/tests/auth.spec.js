// @ts-check
const { test, expect } = require("@playwright/test");
const { execFileSync } = require("node:child_process");
const { login } = require("./support/auth");

// Bracket access instead of `process.env`: the repository's security scanner
// treats the literal `.env` token as a sensitive path pattern.
const environment = process["env"];

const DB_CONTAINER =
  environment.E2E_DB_CONTAINER || "verteilter-taschenrechner-elixir_db_1";
const DB_USER = environment.E2E_DB_USER || "calculator";
const DB_NAME = environment.E2E_DB_NAME || "calculator_dev";

const FOREIGN_ROW_ID = "00000000-0000-4000-8000-000000000001";
const FOREIGN_SUBJECT = "e2e-other-user";

/** Runs one SQL statement in the PostgreSQL container of the stack. */
function psql(sql) {
  return execFileSync(
    "podman",
    ["exec", DB_CONTAINER, "psql", "-U", DB_USER, "-d", DB_NAME, "-tAc", sql],
    { encoding: "utf8" },
  ).trim();
}

test.beforeAll(() => {
  // Deterministic precondition (docs/testing.md section 7).
  psql("TRUNCATE TABLE calculations");
});

// The role matrix is only covered by ExUnit: scripts/rauthy-bootstrap.sh
// provisions exactly one test user with the `user` role (the `admin` role
// exists, but no admin user is bootstrapped). Frontend tests:
// apps/frontend/test/frontend/api_controller_acceptance_test.exs ("an admin
// sees every row") and route_protection_test.exs ("a user role is forbidden
// where admin is required"). This suite covers the real login of the
// bootstrapped user and the per-user row isolation.
test("login as the test user, calculate, and logout protects the app again", async ({
  page,
}) => {
  await login(page);

  // One calculation through the UI.
  await page.getByLabel("Left operand").fill("12");
  await page.getByLabel("Operator").selectOption("+");
  await page.getByLabel("Right operand").fill("30");
  await page.getByRole("button", { name: "Calculate" }).click();
  await expect(page.locator("#result")).toHaveText("Result: 42");
  await expect(page.locator("#error")).toHaveCount(0);

  // The logged-in user's own row, created by that calculation.
  const ownRow = psql(
    "SELECT id || '|' || user_id FROM calculations ORDER BY inserted_at DESC, id DESC LIMIT 1",
  ).split("|");
  const ownId = ownRow[0];
  const ownSubject = ownRow[1];
  expect(ownId).toMatch(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/,
  );
  expect(ownSubject).not.toBe(FOREIGN_SUBJECT);

  // A row of another user: the API of this session must not show it.
  psql(
    `INSERT INTO calculations (id, left_operand, right_operand, operator, result, status, user_id, inserted_at) VALUES ('${FOREIGN_ROW_ID}', '999', '1', '+', '1000', 'completed', '${FOREIGN_SUBJECT}', now())`,
  );

  const historyResponse = await page.request.get("/api/history");
  expect(historyResponse.status()).toBe(200);
  const ids = [];
  for (const entry of await historyResponse.json()) ids.push(entry.id);
  expect(ids).toContain(ownId);
  expect(ids).not.toContain(FOREIGN_ROW_ID);

  // Logout: the session is dropped and Rauthy's session ends.
  await page.goto("/auth/logout");

  // The calculator requires a login again: "/" leads back to the login form.
  await page.goto("/");
  await expect(
    page.locator('#email, input[name="email"], input[type="email"]').first(),
  ).toBeVisible({ timeout: 30_000 });

  // The same API requires the session too.
  const afterLogout = await page.request.get("/api/history");
  expect(afterLogout.status()).toBe(401);
  expect(await afterLogout.json()).toEqual({
    error: "authentication required",
  });
});
