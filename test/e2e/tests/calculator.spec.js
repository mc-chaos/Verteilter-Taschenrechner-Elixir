// @ts-check
const { test, expect } = require("@playwright/test");
const { login, waitForCalculator } = require("./support/auth");
const {
  UUID_V4,
  calculate,
  getHistory,
  gotoCalculator,
  submitViaApi,
} = require("./support/app");
const { containerLog, runningContainer } = require("./support/collector");

const OPERATIONS = [
  { left: "2", operator: "+", right: "3", result: "5" },
  { left: "7", operator: "-", right: "4", result: "3" },
  { left: "6", operator: "*", right: "7", result: "42" },
  { left: "6", operator: "/", right: "2", result: "3" },
];

const EXPORT_TIMEOUT_MS = 30_000;

test.describe("public health endpoint", () => {
  test("GET /api/health answers 200 with status ok without a session", async ({
    page,
  }) => {
    const response = await page.request.get("/api/health");
    expect(response.status()).toBe(200);
    expect(await response.json()).toEqual({ status: "ok" });
  });
});

test.describe("calculator (authenticated)", () => {
  test.beforeEach(async ({ page }) => {
    await login(page);
  });

  test("the HTML page carries a trace ID and the calculator form is rendered", async ({
    page,
  }) => {
    await gotoCalculator(page);

    const traceId = await page
      .locator('meta[name="trace-id"]')
      .getAttribute("content");
    expect(traceId).toMatch(/^[0-9a-f]{32}$/);

    await expect(page.locator("form#calculator-form")).toBeVisible();
    await expect(page.locator('input[name="left"]')).toBeVisible();
    await expect(page.locator('select[name="operator"]')).toBeVisible();
    await expect(page.locator('input[name="right"]')).toBeVisible();
    await expect(page.locator('button[type="submit"]')).toBeVisible();
  });

  for (const { left, operator, right, result } of OPERATIONS) {
    test(`${left} ${operator} ${right} = ${result} in the browser shows the result and history row`, async ({
      page,
    }) => {
      await gotoCalculator(page);
      await calculate(page, left, operator, right);

      await expect(page.locator("#result")).toHaveText(`Result: ${result}`);
      await expect(page.locator("#error")).toHaveCount(0);

      // The correlation ID of the calculation is the persisted row ID. The
      // rows endpoint returns it together with the stored operation.
      const rows = await getHistory(page);
      const newest = rows[0];
      expect(newest.id).toMatch(UUID_V4);
      expect(newest.left).toBe(left);
      expect(newest.operator).toBe(operator);
      expect(newest.right).toBe(right);
      expect(newest.result).toBe(result);
      expect(newest.status).toBe("completed");
      expect(newest.error).toBeNull();

      const resultResponse = await page.request.get(`/api/results/${newest.id}`);
      expect(resultResponse.status()).toBe(200);
      const row = await resultResponse.json();
      expect(row.id).toBe(newest.id);
      expect(row.result).toBe(result);
    });
  }

  test("POST /api/calculate returns a correlation ID that resolves to the result", async ({
    page,
  }) => {
    await gotoCalculator(page);

    const accepted = await submitViaApi(page, {
      left: "2",
      right: "3",
      operator: "+",
    });
    expect(accepted.id).toMatch(UUID_V4);

    const resultResponse = await page.request.get(
      `/api/results/${accepted.id}`,
    );
    expect(resultResponse.status()).toBe(200);
    const row = await resultResponse.json();
    expect(row).toMatchObject({
      id: accepted.id,
      left: "2",
      right: "3",
      operator: "+",
      status: "completed",
      result: "5",
      error: null,
    });

    const rows = await getHistory(page);
    expect(rows.map((entry) => entry.id)).toContain(accepted.id);
  });

  test("an invalid operand shows an error, stores nothing and returns 400 from the API", async ({
    page,
  }) => {
    await gotoCalculator(page);
    const before = await getHistory(page);

    await calculate(page, "abc", "+", "1");
    await expect(page.locator("#error")).toHaveText(
      "Error: left must be an integer",
    );
    await expect(page.locator("#result")).toHaveText("Result:");

    const after = await getHistory(page);
    expect(after.map((entry) => entry.id)).toEqual(
      before.map((entry) => entry.id),
    );

    const token = await page
      .locator('meta[name="csrf-token"]')
      .getAttribute("content");
    const invalid = await page.request.post("/api/calculate", {
      headers: { "x-csrf-token": token },
      data: { left: "abc", right: "1", operator: "+" },
    });
    expect(invalid.status()).toBe(400);
    expect(await invalid.json()).toEqual({
      error: "left must be an integer",
    });
  });

  test("zero as divisor is rejected with the documented error message", async ({
    page,
  }) => {
    await gotoCalculator(page);
    await calculate(page, "7", "/", "0");
    await expect(page.locator("#error")).toHaveText(
      "Error: right must not be zero",
    );
    await expect(page.locator("#result")).toHaveText("Result:");
  });

  test("rows endpoint returns newest first and excludes the row named by ?id=", async ({
    page,
  }) => {
    await gotoCalculator(page);

    await calculate(page, "10", "+", "5");
    await expect(page.locator("#result")).toHaveText("Result: 15");
    await calculate(page, "20", "*", "2");
    await expect(page.locator("#result")).toHaveText("Result: 40");

    const rows = await getHistory(page);
    expect(rows.length).toBeGreaterThanOrEqual(2);
    expect(rows[0]).toMatchObject({
      left: "20",
      operator: "*",
      right: "2",
      result: "40",
      status: "completed",
    });
    expect(rows[1]).toMatchObject({
      left: "10",
      operator: "+",
      right: "5",
      result: "15",
      status: "completed",
    });
    expect(rows[0].id).toMatch(UUID_V4);
    expect(rows[1].id).toMatch(UUID_V4);
    expect(rows[0].id).not.toBe(rows[1].id);
    for (let index = 1; index < rows.length; index++) {
      expect(rows[index - 1].inserted_at >= rows[index].inserted_at).toBe(true);
    }

    const excluded = await page.request.get(`/api/history?id=${rows[0].id}`);
    expect(excluded.status()).toBe(200);
    const remaining = await excluded.json();
    expect(remaining.length).toBeLessThanOrEqual(10);
    expect(remaining.map((entry) => entry.id)).not.toContain(rows[0].id);
    expect(remaining[0]).toMatchObject({
      id: rows[1].id,
      left: "10",
      operator: "+",
      right: "5",
      result: "15",
    });
  });

  test("the language switch toggles between English and German", async ({
    page,
  }) => {
    await gotoCalculator(page);

    // Default language is English (Frontend.Locale).
    await expect(page.locator("html")).toHaveAttribute("lang", "en");
    await expect(page.getByLabel("Left operand")).toBeVisible();
    await expect(page.getByLabel("Right operand")).toBeVisible();
    await expect(page.getByRole("button", { name: "Calculate" })).toBeVisible();

    // Switch to German through the UI link.
    await page.getByRole("link", { name: "Deutsch" }).click();
    await expect(page.locator("html")).toHaveAttribute("lang", "de");
    await expect(page.getByLabel("Linker Operand")).toBeVisible();
    await expect(page.getByLabel("Rechter Operand")).toBeVisible();
    await expect(page.getByRole("button", { name: "Berechnen" })).toBeVisible();
    await expect(page.locator("#result")).toHaveText("Ergebnis:");
    await waitForCalculator(page);

    // German gettext labels also cover the error prefix.
    await page.locator('input[name="left"]').fill("");
    await page.locator('input[name="right"]').fill("1");
    await page.getByRole("button", { name: "Berechnen" }).click();
    await expect(page.locator("#error")).toHaveText(
      "Fehler: left must be an integer",
    );

    // The choice persists across a reload (session locale).
    await page.reload();
    await expect(page.locator("html")).toHaveAttribute("lang", "de");
    await expect(page.getByRole("button", { name: "Berechnen" })).toBeVisible();

    // And back to English.
    await page.getByRole("link", { name: "English" }).click();
    await expect(page.locator("html")).toHaveAttribute("lang", "en");
    await expect(page.getByLabel("Left operand")).toBeVisible();
    await expect(page.getByRole("button", { name: "Calculate" })).toBeVisible();
  });

  test("the calculation trace and correlation ID are exported to the OTel collector", async ({
    page,
  }) => {
    await gotoCalculator(page);

    const pageTraceId = await page
      .locator('meta[name="trace-id"]')
      .getAttribute("content");
    expect(pageTraceId).toMatch(/^[0-9a-f]{32}$/);

    await calculate(page, "2", "+", "3");
    await expect(page.locator("#result")).toHaveText("Result: 5");

    const rows = await getHistory(page);
    const correlationId = rows[0].id;
    expect(correlationId).toMatch(UUID_V4);

    const collector = runningContainer(
      "otel-collector",
      "E2E_OTEL_COLLECTOR_CONTAINER",
    );

    // The collector debug exporter writes received spans to its log. Export
    // is batched, so poll until both IDs have arrived.
    await expect
      .poll(() => containerLog(collector), {
        timeout: EXPORT_TIMEOUT_MS,
        intervals: [500, 1000, 2000],
      })
      .toContain(pageTraceId);

    await expect
      .poll(() => containerLog(collector), {
        timeout: EXPORT_TIMEOUT_MS,
        intervals: [500, 1000, 2000],
      })
      .toContain(correlationId);

    const logs = containerLog(collector);
    expect(logs).toContain(pageTraceId);
    expect(logs).toContain(correlationId);
    expect(logs).toMatch(/frontend\.request/);
    expect(logs).toMatch(/frontend\.backend_call/);
  });
});
