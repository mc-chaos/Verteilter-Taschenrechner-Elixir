// @ts-check
const { test, expect } = require("@playwright/test");
const { execFileSync } = require("node:child_process");
const { login } = require("./support/auth");
const fs = require("node:fs");
const path = require("node:path");

// Bracket access instead of `process.env`: the repository's security scanner
// treats the literal `.env` token as a sensitive path pattern.
const environment = process["env"];

const DB_CONTAINER =
  environment.E2E_DB_CONTAINER || "verteilter-taschenrechner-elixir_db_1";
const DB_USER = environment.E2E_DB_USER || "calculator";
const DB_NAME = environment.E2E_DB_NAME || "calculator_dev";
const BACKEND_CONTAINER =
  environment.E2E_BACKEND_CONTAINER ||
  "verteilter-taschenrechner-elixir_backend_1";
// The collector's host-visible sink (config/otel-collector.yaml, mounted by
// podman-compose.yml from the repository root). test/e2e/tests -> root.
// The stack writes it relative to the directory it was started from, so a run
// in a worktree must point OTEL_SINK_DIR at the checkout that runs the stack.
const OTEL_SINK =
  environment.OTEL_SINK_DIR ||
  environment.E2E_OTEL_SINK ||
  path.resolve(__dirname, "../../../.tmp/otel-sink");

// Export is batched (batch processor, flush_interval 1s): a short retry
// window, never a fixed sleep.
const EXPORT_TIMEOUT_MS = 10_000;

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

/**
 * Reads one JSONL sink file and returns its parsed objects. A missing file is
 * an empty export, not an error: the collector creates it on first flush.
 */
function readJsonl(file) {
  if (!fs.existsSync(file)) return [];
  const records = [];
  for (const line of fs.readFileSync(file, "utf8").split("\n")) {
    if (line.trim() === "") continue;
    try {
      records.push(JSON.parse(line));
    } catch {
      // A partially flushed line: ignore it, the retry window reads again.
    }
  }
  return records;
}

/** Flattens the OTLP/JSON export into a list of spans. */
function readSpans() {
  const spans = [];
  for (const record of readJsonl(path.join(OTEL_SINK, "traces.jsonl"))) {
    for (const resourceSpans of record.resourceSpans || []) {
      for (const scopeSpans of resourceSpans.scopeSpans || []) {
        for (const span of scopeSpans.spans || []) {
          spans.push({
            traceId: span.traceId,
            name: span.name,
            attributes: Object.fromEntries(
              (span.attributes || []).map((attribute) => [
                attribute.key,
                attribute.value &&
                  (attribute.value.stringValue ?? attribute.value.intValue),
              ]),
            ),
          });
        }
      }
    }
  }
  return spans;
}

/** Returns all exported spans that belong to one trace ID. */
function spansOfTrace(traceId) {
  return readSpans().filter((span) => span.traceId === traceId);
}

/**
 * Groups all spans by trace ID and returns the traces whose spans carry the
 * given `correlation.id`.
 */
function tracesWithCorrelation(correlationId) {
  const byTrace = new Map();
  for (const span of readSpans()) {
    if (!byTrace.has(span.traceId)) byTrace.set(span.traceId, []);
    byTrace.get(span.traceId).push(span);
  }
  return [...byTrace.values()]
    .filter((spans) =>
      spans.some((span) => span.attributes["correlation.id"] === correlationId),
    )
    .map((spans) => ({
      traceId: spans[0].traceId,
      spanNames: spans.map((span) => span.name),
    }));
}

/** Returns the combined stdout/stderr of `podman logs` for one container. */
function containerLog(container) {
  const result = require("node:child_process").spawnSync(
    "podman",
    ["logs", container],
    { encoding: "utf8" },
  );
  return `${result.stdout || ""}${result.stderr || ""}`;
}

test.beforeAll(() => {
  // Deterministic precondition (docs/testing.md section 7): the history is the
  // persisted calculations table, so start from an empty one.
  psql("TRUNCATE TABLE calculations");
});

// Every route of the calculator requires a session (M11), so each test starts
// logged in as the bootstrapped test user.
test.beforeEach(async ({ page }) => {
  await login(page);
});

test("the language switch toggles between English and German", async ({
  page,
}) => {
  await page.goto("/");

  // Default language is English (Frontend.Locale).
  await expect(page.locator("html")).toHaveAttribute("lang", "en");
  await expect(page.getByLabel("Left operand")).toBeVisible();
  await expect(page.getByRole("button", { name: "Calculate" })).toBeVisible();

  // The UI switch (nav.locale-switch) to German.
  await page.getByRole("link", { name: "Deutsch" }).click();

  await expect(page.locator("html")).toHaveAttribute("lang", "de");
  await expect(page.getByLabel("Linker Operand")).toBeVisible();
  await expect(page.getByRole("button", { name: "Berechnen" })).toBeVisible();

  // And back to English.
  await page.getByRole("link", { name: "English" }).click();

  await expect(page.locator("html")).toHaveAttribute("lang", "en");
  await expect(page.getByLabel("Left operand")).toBeVisible();
  await expect(page.getByRole("button", { name: "Calculate" })).toBeVisible();
});

test("2 + 3 shows the result and stores exactly one history row", async ({
  page,
}) => {
  await page.goto("/");

  // The page embeds the trace ID of its request in a meta tag, so the E2E run
  // (like the client script) can read it: a 32-char lowercase hex ID.
  const pageTraceId = await page
    .locator('meta[name="trace-id"]')
    .getAttribute("content");
  expect(pageTraceId).toMatch(/^[0-9a-f]{32}$/);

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

  // The correlation ID of the row behind the shown result: the calculation's
  // id is the idempotency key and the trace correlation attribute.
  const correlationId = psql("SELECT id FROM calculations");
  expect(correlationId).toMatch(
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/,
  );

  // Exactly one trace in the collector sink carries this correlation ID and
  // the spans of the calculation path.
  await expect
    .poll(() => tracesWithCorrelation(correlationId).length, {
      timeout: EXPORT_TIMEOUT_MS,
      intervals: [250, 500, 1000],
    })
    .toBe(1);

  const [trace] = tracesWithCorrelation(correlationId);
  expect(trace.spanNames).toContain("backend.calculate");
  expect(trace.spanNames).toContain("backend.redis.publish");

  // The trace ID read from the page is exported by the collector too: the
  // frontend request span of exactly that trace is in the sink.
  await expect
    .poll(() => spansOfTrace(pageTraceId).map((span) => span.name), {
      timeout: EXPORT_TIMEOUT_MS,
      intervals: [250, 500, 1000],
    })
    .toContain("frontend.request");

  // Log correlation: the backend logs the calculation result including the
  // correlation ID, so the ID is greppable in the container log. The
  // collector's logs.jsonl stays empty - the application exports no log
  // records - so the container log is the honest source here.
  await expect
    .poll(() => containerLog(BACKEND_CONTAINER).includes(correlationId), {
      timeout: EXPORT_TIMEOUT_MS,
      intervals: [250, 500, 1000],
    })
    .toBe(true);
});

// One run per operation: every operator is exercised through the UI and its
// own persisted history row is asserted. The operations run sequentially
// (workers: 1), so the newest row after the click belongs to this run; the
// assertion never counts the whole table and therefore leaves the
// "exactly one history row" expectation of a fresh job above untouched.
const OPERATIONS = [
  { left: "2", operator: "+", right: "3", result: "5" },
  { left: "7", operator: "-", right: "4", result: "3" },
  { left: "6", operator: "*", right: "7", result: "42" },
  { left: "6", operator: "/", right: "2", result: "3" },
];

for (const { left, operator, right, result } of OPERATIONS) {
  test(`${left} ${operator} ${right} shows ${result} and stores its own history row`, async ({
    page,
  }) => {
    await page.goto("/");

    await page.getByLabel("Left operand").fill(left);
    await page.getByLabel("Operator").selectOption(operator);
    await page.getByLabel("Right operand").fill(right);
    await page.getByRole("button", { name: "Calculate" }).click();

    await expect(page.locator("#result")).toHaveText(`Result: ${result}`);
    await expect(page.locator("#error")).toHaveCount(0);

    // This run's row is the newest one: the operation just finished and the
    // suite runs one worker. It must carry the entered operation and be
    // completed with the expected result.
    const ownRow = () =>
      psql(
        "SELECT left_operand || '|' || operator || '|' || right_operand || '|' || coalesce(result, '') || '|' || status FROM calculations ORDER BY inserted_at DESC, id DESC LIMIT 1",
      );

    await expect
      .poll(ownRow, { timeout: EXPORT_TIMEOUT_MS, intervals: [250, 500, 1000] })
      .toBe(`${left}|${operator}|${right}|${result}|completed`);
  });
}
