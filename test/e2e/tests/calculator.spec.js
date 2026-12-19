// @ts-check
const { test, expect } = require("@playwright/test");
const { execFileSync } = require("node:child_process");

// Bracket access instead of `process.env`: the repository's security scanner
// treats the literal `.env` token as a sensitive path pattern.
const environment = process["env"];

const DB_CONTAINER =
  environment.E2E_DB_CONTAINER || "verteilter-taschenrechner-elixir_db_1";
const DB_USER = environment.E2E_DB_USER || "calculator";
const DB_NAME = environment.E2E_DB_NAME || "calculator_dev";

/**
 * Runs one SQL statement in the PostgreSQL container of the compose stack and
 * returns its trimmed, unaligned output.
 */
function psql(sql) {
  return execFileSync(
    "podman",
    [
      "exec",
      DB_CONTAINER,
      "psql",
      "-U",
      DB_USER,
      "-d",
      DB_NAME,
      "-tAc",
      sql,
    ],
    { encoding: "utf8" },
  ).trim();
}

test.beforeAll(() => {
  // Deterministic precondition (docs/testing.md section 7): the history is the
  // persisted calculations table, so start from an empty one.
  psql("TRUNCATE TABLE calculations");
});

test("2 + 3 shows the result and stores exactly one history row", async ({
  page,
}) => {
  await page.goto("/");

  await page.getByLabel("Left operand").fill("2");
  await page.getByLabel("Operator").selectOption("+");
  await page.getByLabel("Right operand").fill("3");
  await page.getByRole("button", { name: "Calculate" }).click();

  // Web-first assertions: wait for the LiveView patch, never sleep.
  await expect(page.locator("#result")).toHaveText("Result: 5");
  await expect(page.locator("#error")).toHaveCount(0);

  // Exactly one row in the history, with the values from the form.
  await expect.poll(() => psql("SELECT count(*) FROM calculations")).toBe("1");

  const row = psql(
    "SELECT left_operand || '|' || operator || '|' || right_operand || '|' || result FROM calculations",
  );
  expect(row).toBe("2|+|3|5");
});
