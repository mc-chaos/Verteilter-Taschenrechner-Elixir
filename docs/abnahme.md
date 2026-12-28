# Acceptance – catalog and report

[README](../README.md) → [docs/index.md](index.md) → **abnahme.md**

> **Historical record:** §1–§11 document the acceptance state of 2026-12-19,
> before the M13 Restart v2 rebuild. File references such as
> `apps/frontend/test/...` and `test/e2e/...` refer to the pre-restart tree.
> The current rebuilt state is in [PROJECT.md](PROJECT.md) and
> [testing.md](testing.md); the M13 Restart v2 acceptance matrix and its run
> evidence are in [§12](#12-m13-restart-v2-acceptance-matrix) and
> [nachweise/TASK-86.1.2.md](nachweise/TASK-86.1.2.md); the final post-review
> state and run evidence on `d462dc7` are in
> [nachweise/TASK-88.1.1.md](nachweise/TASK-88.1.1.md).

Filled instance of the acceptance catalog for this project.
Product: **Verteilter Taschenrechner (Distributed Calculator)**.
Version: **0.2.0** (`VERSION`). Date: 2026-12-19.
Author: governance. Document branch: `M8/task-51-4-abnahme`, based on `main`
at `532e0a2`.

Every claim below is either a file reference or a recorded run result with its
source. No automated acceptance run was executed while this revision was written; the
human acceptance run of 2026-12-19 is recorded in
[§8](#8-ab7--human-acceptance-checklist). Earlier
run logs live in `.tmp/` (gitignored) and are not quoted, because the Playwright
suite changed since they were recorded. Where no versioned evidence exists, the
row says *not verified* instead of quoting an unverified value. The reproducible
command is `scripts/acceptance.sh`.

## 1. Project parameters

| Placeholder | Value | Source |
| --- | --- | --- |
| `{{anzahl}}` | 4 | `docs/SPECS.md` §4 (`+`, `-`, `*`, `/`) |
| `{{operationsliste}}` | Addition, Subtraction, Multiplication, Division | `docs/SPECS.md` §4, FR-001 to FR-004 |
| `{{wertebereich}}` | Arbitrary-precision integers. The browser runs use fixed values (`2+3`, `7-4`, `6*7`, `6/2`); the Playwright suite has no random range and no seed. | `docs/SPECS.md` §1; `test/e2e/tests/calculator.spec.js:237-242` |
| `{{einstiegspunkt}}` | `https://localhost:8120` | `podman-compose.yml` (`webui`: `127.0.0.1:${WEBUI_PORT:-8120}:8443`); `test/e2e/README.md:68` |
| `{{komponentenkette}}` | Playwright → Phoenix LiveView (frontend) → `Frontend.BackendClient` → `Backend.Server` → `calc_*` nodes → PostgreSQL / Redis Stream → OTel collector | `docs/architecture.md` §4, §6, §7; `test/e2e/tests/calculator.spec.js` |
| `{{externe Systeme}}` | OTel collector (`opentelemetry-collector-contrib:0.114.0`) | `podman-compose.yml:127-128`; `config/otel-collector.yaml` |
| `{{weboberfläche}}` | Phoenix LiveView web UI (`Frontend.CalculatorLive`) | `apps/frontend/lib/frontend/live/calculator_live.ex` |
| `{{html-tag}}` | `` `<meta name="trace-id" content="...">` `` | `apps/frontend/lib/frontend/layouts.ex:24`; `apps/frontend/lib/frontend/trace.ex:5-13` |
| `{{health-endpunkte}}` | `GET /api/health` (frontend); collector `health_check` on `0.0.0.0:13133` (internal, not published) plus a compose healthcheck that validates the collector config; compose health checks for PostgreSQL (`pg_isready`) and Redis (`redis-cli ping`); the frontend and `calc_*` containers have no compose healthcheck | `config/otel-collector.yaml:55-58`; `podman-compose.yml:88-96,116-124,160-169,254`; `docs/SPECS.md` FR-013 |
| `{{infrastruktur}}` | PostgreSQL 16, Redis 7, OTel collector 0.114.0, Phoenix web UI behind an nginx TLS sidecar (`webui`) with certificates from step-ca. There is no further reverse proxy. | `podman-compose.yml`; `docs/architecture.md` §7 |
| `{{abnahmeszenario}}` | One calculation in the browser, a check of the persisted history row, a check of the EN/DE switch and a check of the trace. Concrete steps in [§8](#8-ab7--human-acceptance-checklist). | this document, §8 |
| `{{zu prüfende Vorgabe}}` | The correlation ID of the calculation appears in exactly one trace in the collector sink, and the page trace ID is exported with its `frontend.request` span | `test/e2e/tests/calculator.spec.js:198-218` |
| `{{werkzeug}}` | Browser plus `grep` on `.tmp/otel-sink/traces.jsonl`. No Otel-TUI is configured in this project. | `config/otel-collector.yaml:7-13` |
| `{{projekt-spezifische Ergänzungen}}` | Elixir umbrella with one app per operation; HTTP/JSON API; bilingual UI via `?lang=de` and the language switch | `docs/SPECS.md`; `docs/architecture.md`; [PDR-0003](pdr/PDR-0003-bilingual-ui.md) |

## 2. AB1 – Functional end-to-end runs

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB1.1 | One Playwright run per operation, random values with a documented seed | **partial** | The suite runs all four operations in the browser (`OPERATIONS` loop, `calculator.spec.js:237-269`) and the `2 + 3` flow (`calculator.spec.js:162-230`). The values are fixed, not drawn from a range, and the Playwright suite has no seed. |
| AB1.2 | Entry point, trigger, result, history per run | **met** | `2 + 3` opens `/`, fills the form, clicks Calculate, expects `Result: 5` and exactly one history row (`calculator.spec.js:162-189`). The per-operation loop asserts the result and that the newest row carries the entered operation with status `completed` (`calculator.spec.js:244-269`). |
| AB1.3 | Expected result computed independently and compared | **partial** | The expectations are literals (`Result: 5`, `2\|+\|3\|5`, and `5`, `3`, `42`, `3`); no independent oracle computes them in the test (`calculator.spec.js:180,189,237-242`). |
| AB1.4 | Evidence per run: inputs, expected/actual, trace ID | **partial** | Inputs, expected values, the page trace ID and the correlation ID are asserted (`calculator.spec.js:169-172,193-218`), and the backend log is grepped for the correlation ID (`:220-229`). No per-run artifact is stored beyond the test output. |

The operation-level matrix (ExUnit) covers the backend requirements; see
[§9](#9-fr-matrix).

## 3. AB2 – Trace and context propagation

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB2.1 | Exactly one trace per full run over the component chain incl. external systems | **partial** | Exactly one trace in the sink carries the correlation ID and contains `backend.calculate` and `backend.redis.publish` (`calculator.spec.js:198-209`); the page trace ID is exported with a `frontend.request` span (`:211-218`). It does not assert a span for every chain member (for example the `calc_*` node or the collector). |
| AB2.2 | Trace ID embedded in the HTML response and adopted by browser JS | **met by code** | `<meta name="trace-id">` in the layout (`layouts.ex:24`); the script forwards it as `x-trace-id` and as the LiveView connect parameter (`layouts.ex:38-61`); description in `trace.ex:5-13`. |
| AB2.3 | Every request of the web UI runs under this trace ID | **met by code** | The router stores the ID in the session (`apps/frontend/lib/frontend/router.ex:20-25`); the LiveView mounts with it (`calculator_live.ex:20`). |
| AB2.4 | A new transaction triggers a new trace ID per session/tab | **not verified** | No test asserts it. `Frontend.Trace.current_trace_id/0` derives the ID from the current span (`trace.ex:20-25`), but no run evidence exists. |
| AB2.5 | Complete trace, no orphan spans, no break between components | **not verified** | The e2e test checks selected span names only; span linkage is not asserted. |

## 4. AB3 – Observability

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB3.1 | Traces, metrics and logs captured and transmitted via OTLP | **partial** | The collector receives OTLP for all three signals (`config/otel-collector.yaml:18-24,62-74`). Traces are instrumented across frontend, backend and `calc_*` (`docs/SPECS.md` NFR-005). The backend exports metrics over OTLP/gRPC (`apps/backend/lib/backend/metrics.ex:143-158`). The application exports **no log records**; `logs.jsonl` stays empty (`calculator.spec.js:220-223`). |
| AB3.2 | Usage per operation, durations incl. p50/p95/p99 | **partial** | Instruments exist: `backend.calculation.accepted` (counter, attributes `operator` and `status`), `backend.calculation.errors`, `backend.calculation.duration` (histogram, ms) (`metrics.ex:7-13`). `apps/backend/test/backend/metrics_test.exs:38-49` asserts the counters for one valid and one invalid request. Percentiles are not computed anywhere (F5). |
| AB3.3 | Health metrics of the services and of DB and MQ | **met by configuration** | `GET /api/health` (`fr_matrix_acceptance_test.exs:125-130`); collector `health_check` extension (`otel-collector.yaml:55-58`) and a compose healthcheck that validates the collector config (`podman-compose.yml:160-169`); PostgreSQL and Redis compose health checks (`podman-compose.yml:88-96,116-124`). The frontend and `calc_*` containers have no health check (`podman-compose.yml:254,304,330,356,382,408`). |
| AB3.4 | Performance metrics of the infrastructure components | **not met** | No metrics are collected for PostgreSQL, Redis or the collector beyond their health checks. |
| AB3.5 | Logs and metrics correlated with the trace via the trace ID | **partial** | Logger metadata carries the trace and correlation IDs (`apps/frontend/lib/frontend/backend_client.ex:56,74-78`; `docs/SPECS.md` NFR-006). Metrics are recorded under `:otel_ctx` (`metrics.ex:113,125`), so correlation is possible, but no run verifies it. |

## 5. AB4 – Documentation complete

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB4.1 | Every position exists, is current and linked from the index: goal, plan, concept, ADR + PDR, architecture incl. drawings, process description, component description, data-flow diagram, security architecture, threat model | **met** | All positions are linked from `docs/index.md:11-39`: `PROJECT.md` (goal), `project-start.md` (plan), `SPECS.md`/`principles.md` (concept), `adr/README.md` + `pdr/README.md`, `architecture.md` (components, data flow, ASCII diagrams in §3 and §6), `workflow.md`/`communication.md` (process), `security.md`, `threat-model.md`. |
| AB4.2 | Each position names the project-specific additions | **met** | The former template placeholders in `docs/testing.md` are gone (no `{{...}}` match). Remaining `{{...}}` occurrences are intentional command or template syntax (for example `workflow.md:16`, the empty template rows in `threat-model.md`). |
| AB4.3 | The threat model covers every component from architecture.md | **met** | `docs/threat-model.md:16-22` names frontend, backend, all four `calc_*` apps, PostgreSQL, Redis, OTel collector, browser and Erlang distribution, which is the component list of `docs/architecture.md` §4. |

## 6. AB5 – No open points

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB5.1 | No open findings, check points or conditions in reviews and in the backlog | **not met** | Open: the `docs/SPECS.md` §10 question about result delivery to the UI, and NFR-003/NFR-004 are `planned` (`docs/SPECS.md:102-103`). FR-018 is implemented (`docs/SPECS.md:83`). The backlog in this worktree holds only milestone and config files, no task files, so no backlog condition can be cited or ruled out. No `TODO`/`FIXME` exists in `apps/**` (grep, no matches). |
| AB5.2 | Delimitation as table | **recorded** | See the table below. |
| AB5.3 | A point is closed when fixed or explicitly accepted with who, why and reference | **partial** | The open items above have no acceptance record. |

| Count | Cases in this project |
| --- | --- |
| Counts as open | `docs/SPECS.md` §10 result-delivery question; `planned` NFR-003/NFR-004; AB6 without a vote |
| Does not count as open | The collector's empty `logs.jsonl` is a documented limitation (`calculator.spec.js:220-223`), tracked in AB3.1; intentional template placeholders (`workflow.md`, `threat-model.md`) |

### Execution evidence

No run log is versioned in the repository: `.tmp/` is gitignored. This revision
quotes no numeric run result because the Playwright suite changed since the last
recorded run and no fresh run was executed. The commands below reproduce the
evidence:

| Evidence | Command | Source |
| --- | --- | --- |
| Both acceptance levels | `scripts/acceptance.sh` | `scripts/acceptance.sh:272-305` |
| ExUnit | `MIX_HOME=.tools/mix mix test` | `docs/testing.md` |
| Playwright e2e | `cd test/e2e && npm run acceptance` | `test/e2e/package.json` |
| Collector sink trace with `correlation.id` | `grep '"correlation.id":"<uuid>"' .tmp/otel-sink/traces.jsonl` | `config/otel-collector.yaml:12-13` |

The script prints one `PASS`/`FAIL` line per level and `Overall : PASS` only
when both levels pass (`scripts/acceptance.sh:284-305`).

## 7. AB6 – Council evaluation and approval

**Status: PENDING THE HUMAN VOTE.** No vote on this acceptance document exists.

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB6.1 | Judge, Paladin, Skeptic and `governance` assess AB4; the approval is documented as a vote | **pending the human vote** | No vote covers this document. The 16 gate vote files for PR-38 to PR-41 under `review/{test,judge,devil,review}/` do not refer to AB4 of this project. |

Gate votes present (header vote of each file; later addenda are inside the
files):

| PR | Test | Judge | Devil | Review |
| --- | --- | --- | --- | --- |
| PR-38 | `pass` | `pass` | `pass` | `pass` |
| PR-39 | `pass` | `pass` | `pass` | `pass` |
| PR-40 | `pass` | `pass` | `pass` | `pass` |
| PR-41 | `pass` | `pass` | `pass` | `pass` |

No vote covers this document, so AB6.1 stays open until the human votes.

## 8. AB7 – Human acceptance checklist

Status: **executed by the human on 2026-12-19: passed, no findings.** The human
ran the checklist against the running stack and reported "acceptance performed
successfully, no findings" (original: "abnahme erfolgreich vorgenommen, keine
findings"). Each row below is a check a human runs in a browser, with `curl` or
with the database client, and then marks *passed* or with a finding label (see
[§8.6](#86-findings)). The individual per-FR results were not reported; the
table records the outcome as a summary, not as individually verified values.
Rows a human cannot check by hand stay *pending*.

### 8.1 Preconditions

1. Provide a real `SECRET_KEY_BASE` of at least 64 bytes and a
   `LIVE_VIEW_SIGNING_SALT` of at least 8 bytes before starting the stack.
   `podman-compose.yml` requires both (`${SECRET_KEY_BASE:?required...}`,
   `${LIVE_VIEW_SIGNING_SALT:?required}`), and `config/runtime.exs` rejects
   the placeholder `replace-me` and values shorter than the minimum, so the
   stack fails closed instead of serving HTTP 500. (This replaces the earlier
   note that the 10-byte placeholder from `config/env-template` passed through
   and produced HTTP 500.) For example, export random values in the shell that
   runs `podman-compose` (never commit them):

   ```bash
   export SECRET_KEY_BASE=$(head -c 64 /dev/urandom | base64)
   export LIVE_VIEW_SIGNING_SALT=$(head -c 32 /dev/urandom | base64)
   ```

   The other variables in `config/env-template` are described there.
2. Start the stack from the checkout that should serve the UI. The collector
   writes its sink relative to this directory, so run it here:

   ```bash
   podman-compose up -d
   ```

   The web UI is the only host-published port, on loopback and behind the
   nginx TLS sidecar: `https://localhost:8120` (`podman-compose.yml`, `webui`
   service, `127.0.0.1:${WEBUI_PORT:-8120}:8443`). Browser and `curl` must trust
   the project root CA `certs/root_ca.crt`; never disable certificate checks.
   The Elixir project owns the port block 8120-8129 with the WebUI on 8120
   (directive 2026-12-21); 8090 is no longer used.
3. Wait until the web node answers (command C2 below). If the stack runs from a
   different checkout than this document, use that checkout for the sink path
   in C9 (`test/e2e/README.md:77-84`).
4. The commands below use the compose container names
   `verteilter-taschenrechner-elixir_db_1` and
   `verteilter-taschenrechner-elixir_mq_1`. If `podman-compose` chose other
   names, look them up with
   `podman ps --filter label=io.podman.compose.service=db --format '{{.Names}}'`
   (use `mq` for Redis) and substitute them.
5. Optional, before the manual pass: run the automated acceptance and keep its
   output: `scripts/acceptance.sh` (both levels, one `PASS`/`FAIL` line per
   level).

### 8.2 Command reference

```bash
# C1  UI: open in a browser (trust certs/root_ca.crt, see 8.1)
https://localhost:8120

# C2  Health of the web node
curl --cacert certs/root_ca.crt -fsS https://localhost:8120/api/health

# C3  Submit a calculation; copy the returned id
curl --cacert certs/root_ca.crt -sS https://localhost:8120/api/calculate \
  -H 'content-type: application/json' \
  -d '{"left":"2","right":"3","operator":"+"}'

# C4  Fetch one result by id
curl --cacert certs/root_ca.crt -sS https://localhost:8120/api/results/<id>

# C5  Fetch the history (optionally excluding one id)
curl --cacert certs/root_ca.crt -sS https://localhost:8120/api/history
curl --cacert certs/root_ca.crt -sS 'https://localhost:8120/api/history?id=ID'

# C6  Newest persisted row (the history is this table, there is no UI list)
podman exec verteilter-taschenrechner-elixir_db_1 psql -U calculator \
  -d calculator_dev -tAc \
  "SELECT left_operand, operator, right_operand, result, status, id
     FROM calculations ORDER BY inserted_at DESC, id DESC LIMIT 1"

# C7  Number of persisted rows
podman exec verteilter-taschenrechner-elixir_db_1 psql -U calculator \
  -d calculator_dev -tAc "SELECT count(*) FROM calculations"

# C8  Length of the result stream
podman exec verteilter-taschenrechner-elixir_mq_1 redis-cli XLEN calculations:results

# C9  Trace of one calculation (the <uuid> is the id from C6 / C3)
# Filter by the correlation.id attribute first: the bare id also appears in
# other records, so a plain grep '<uuid>' lists several trace IDs.
tid=$(grep -hE '"correlation\.id"[^}]*"<uuid>"' .tmp/otel-sink/traces.jsonl \
  | grep -o '"traceId":"[^"]*"' | sort -u | cut -d'"' -f4)
echo "$tid"
# expected: exactly one line, a 32-character lowercase hex trace ID

# Span names of that trace
grep -h "\"traceId\":\"$tid\"" .tmp/otel-sink/traces.jsonl \
  | grep -o '"name":"[^"]*"' | sort -u
# expected: the calculation spans of one trace, including
#           frontend.backend_call, backend.calculate and backend.redis.publish

# C10 Restart the data and application services (keeps the pgdata volume)
podman-compose restart db backend frontend
```

### 8.3 FR checklist

The UI is `https://localhost:8120` (C1). Fill the last column for every row.

| FR | What to do | Expected | Passed / finding |
| --- | --- | --- | --- |
| FR-001 | UI: left `2`, operator `+`, right `3`, *Calculate* | `Result: 5`, no `#error` | passed (human run, no findings reported) |
| FR-002 | UI: `7`, `-`, `4` | `Result: 3` | passed (human run, no findings reported) |
| FR-003 | UI: `6`, `*`, `7` | `Result: 42` | passed (human run, no findings reported) |
| FR-004 | UI: `7`, `/`, `2`; then `-7`, `/`, `2` | `Result: 3`; then `Result: -3` (truncates toward zero) | passed (human run, no findings reported) |
| FR-005 | UI: `-4`, `+`, `2` | `Result: -2` | passed (human run, no findings reported) |
| FR-006 | UI: `0 + 5`; then `5 + 0`; then `5 / 0` | `Error: left operand must not be zero`; `Error: right operand must not be zero`; `Error: division by zero is not allowed` | passed (human run, no findings reported) |
| FR-007 | UI: left = 101 digits (`1` followed by 100 `0`), right `1`, `+` | `Error: left operand must have at most 100 digits` | passed (human run, no findings reported) |
| FR-008 | UI: `3`, `-`, `3` | `Result: 0` (a result, not an error) | passed (human run, no findings reported) |
| FR-009 | UI: left `abc`, right `1`, `+`; then C3 with `"operator":"%"` | UI: `Error: left operand must be an integer`; API: HTTP 400 `{"error":"operator must be one of +, -, *, /"}` | passed (human run, no findings reported) |
| FR-010 | Run C3 | HTTP 202, `{"id":"<uuidv4>","status":"accepted"}` | passed (human run, no findings reported) |
| FR-011 | Run C4 with the id from C3; then with `00000000-0000-0000-0000-000000000000` | 200 with the row (`id`, `left`, `right`, `operator`, `status`, `result`, `error`, `inserted_at`); then 404 `{"error":"calculation not found"}` | passed (human run, no findings reported) |
| FR-012 | Do 11 UI calculations, then run C5; run C5 with `?id=ID` | JSON array, newest first, at most 10 entries; the `?id=` row is not in the list | passed (human run, no findings reported) |
| FR-013 | Run C2 | `{"status":"ok"}` (liveness of the web node only, not backend/DB/collector) | passed (human run, no findings reported) |
| FR-014 | See [§8.5](#85-not-checkable-by-a-human) | Cannot be checked by hand: the API has no retry path (FR-014 is `partial` in `docs/SPECS.md`). Record as *pending*, not *passed*. Automated coverage: `apps/frontend/test/frontend/fr_matrix_acceptance_test.exs:132` (partial). | pending (not checkable by hand) |
| FR-015 | See [§8.5](#85-not-checkable-by-a-human) | Not practical by hand (needs 128 pending jobs). Covered by `api_controller_acceptance_test.exs:83`. | pending (not checkable by hand) |
| FR-016 | Run C8, calculate once, then run C8 and C6 again | The stream length increased by one and the newest row is `completed` with a result. That both entries exist is checkable; the order (row before publish) is not observable afterwards. The order is covered automatically: `apps/frontend/test/frontend/calculator_live_test.exs:72-77`. | passed (human run, no findings reported) |
| FR-017 | Calculate, note the id, run C10, wait for C2, then C5 and C6 | The row with the noted id is still returned after the restart. | passed (human run, no findings reported) |
| FR-018 | UI: click *Deutsch*, then *English*; also open `https://localhost:8120/?lang=de` in a new tab | The page's `lang` attribute switches `en`↔`de`, labels become *Linker Operand* / *Rechter Operand* / *Berechnen* / *Ergebnis*, the choice persists for the session, default is English | passed (human run, no findings reported) |

### 8.4 Error cases and their FRs

| Input | Where | Expected message | FR |
| --- | --- | --- | --- |
| operator `%` | API only (the select offers `+ - * /`) | `operator must be one of +, -, *, /` | FR-009 |
| operand `0` | UI / API | `left operand must not be zero` / `right operand must not be zero` | FR-006 |
| `5 / 0` | UI / API | `division by zero is not allowed` | FR-006 |
| operand with 101 digits | UI / API | `<left/right> operand must have at most 100 digits` | FR-007 |
| non-integer operand | UI / API | `<left/right> operand must be an integer` | FR-009 |

Messages come from `apps/backend/lib/backend/validation.ex`. An invalid input
creates no queue job and no database row (check with C7 before and after).

### 8.5 Not checkable by a human

- **FR-014 (idempotent retry):** the correlation ID is the primary key, but the
  API has no retry path, so a human cannot exercise it end to end.
- **FR-015 (backpressure):** the 503 needs a full pool (128 pending jobs); it
  is asserted by the automated test, not by hand.
- **FR-016 ordering:** only the presence of the row and of the stream entry is
  observable, not their order.
- **AB2.4/AB2.5 (trace completeness):** C9 confirms that the correlation ID is
  in one trace with the expected span names, not that every chain member has a
  span and no span is orphaned. No automated test asserts them either (§3), so
  C9 does not close this gap.

Record these as *pending* and name the automated test that covers them.

### 8.6 Findings

Write one finding per failed or unexpected row. Short findings go to
[§10](#10-findings) with the next free `F` label; long evidence goes to
`docs/nachweise/<task-id>.md` and is linked from §10. Template:

```text
- **F<n> – <short title>.**
  - Row: FR-0xx (step)
  - Input: <operands and operator, or the command>
  - Expected: <from the row>
  - Actual: <what happened: HTTP status, message, UI text>
  - Correlation / trace ID: <uuid, if available>
  - Date and environment: <date>, <browser>, <podman version>
  - Blocking: <yes|no>
```

A row a human cannot check is *pending*, never *passed*.

### 8.7 AB6 vote (Q37, TASK-52)

The vote on this acceptance document is question **Q37**, tracked as
**TASK-52**. Fill this in after the vote:

| Field | Value |
| --- | --- |
| Question | Q37 |
| Task | TASK-52 |
| Vote | ja |
| Voter | Mensch |
| Date | 2026-12-19 |
| Rationale | Accepted by the human after the AB7 acceptance run of 2026-12-19 passed without findings (§8.8). |

### 8.8 AB7 outcome

| ID | Criterion | Outcome |
| --- | --- | --- |
| AB7.1 | A human performs the checklist (§8.3) | **passed** (human run on 2026-12-19, no findings reported) |
| AB7.2 | The human checks the correlation ID in the tool (C9) | **passed** (human run on 2026-12-19, no findings reported; correlation ID: not reported, span names seen: not reported) |
| AB7.3 | The result is documented (§8.6 findings, §8.7 vote) | **passed** (no findings recorded in §8.6; the AB6 vote in §8.7 was given as *ja* by the human, see AB6) |

## 9. FR matrix

Test files per functional requirement. "Defined" means a test for it exists in
the file; it does not mean that it ran green in this session.

| FR | Requirement | Test file | Status |
| --- | --- | --- | --- |
| FR-001 | Addition | `apps/frontend/test/frontend/calculator_live_test.exs:51`; `apps/calc_add/test/calc_add_test.exs`; `test/e2e/tests/calculator.spec.js:162,244` | tested (defined) |
| FR-002 | Subtraction | `apps/frontend/test/frontend/fr_matrix_acceptance_test.exs:57`; `apps/calc_sub/test/calc_sub_test.exs`; `calculator.spec.js:244` | tested (defined) |
| FR-003 | Multiplication | `fr_matrix_acceptance_test.exs:67`; `apps/calc_mul/test/calc_mul_test.exs`; `calculator.spec.js:244` | tested (defined) |
| FR-004 | Division, truncating | `fr_matrix_acceptance_test.exs:78`; `apps/calc_div/test/calc_div_test.exs`; `calculator.spec.js:244` | tested (defined) |
| FR-005 | Negative operands | `fr_matrix_acceptance_test.exs:84` | tested (defined) |
| FR-006 | Zero operand invalid | `fr_matrix_acceptance_test.exs:91`; `apps/backend/test/backend/validation_test.exs` | tested (defined) |
| FR-007 | Operand length limit | `fr_matrix_acceptance_test.exs:104`; `apps/backend/test/backend/fr_matrix_test.exs:26,44` (property) | tested (defined) |
| FR-008 | Zero result valid | `fr_matrix_acceptance_test.exs:116` | tested (defined) |
| FR-009 | Invalid input rejected | `apps/frontend/test/frontend/api_controller_acceptance_test.exs:74` | tested (defined) |
| FR-010 | Submit a calculation | `api_controller_acceptance_test.exs:48` | tested (defined) |
| FR-011 | Fetch a result | `api_controller_acceptance_test.exs:48,143,151` | tested (defined) |
| FR-012 | Fetch history | `api_controller_acceptance_test.exs:116` | tested (defined) |
| FR-013 | Health endpoint | `fr_matrix_acceptance_test.exs:125` | tested (defined) |
| FR-014 | Idempotent retry | `fr_matrix_acceptance_test.exs:132` | partial (no retry path, `docs/SPECS.md:79`) |
| FR-015 | Backpressure | `api_controller_acceptance_test.exs:83` | tested (defined) |
| FR-016 | Durable ordering | `calculator_live_test.exs:72-77` | tested (defined) |
| FR-017 | History across restarts | `fr_matrix_acceptance_test.exs:154`; `apps/frontend/test/frontend/api_failure_test.exs` | tested (defined) |
| FR-018 | Bilingual UI | `apps/frontend/test/frontend/localization_test.exs:19,30,41`; `calculator.spec.js:137-160` | implemented (`?lang` parameter, session, language switch; `docs/SPECS.md:83`) |

## 10. Findings

Labels are unique for this document.

- **F1 – resolved.** The acceptance command is `scripts/acceptance.sh`; it
  runs both levels and exits non-zero on any failure. No run log is versioned,
  and this revision quotes no unverified numbers.
- **F2 – obsolete (withdrawn).** The old claim that Playwright covers only
  addition is gone: the `OPERATIONS` loop runs `+`, `-`, `*`, `/`
  (`calculator.spec.js:237-269`). The remaining limitation (fixed values, no
  seed) is noted in AB1.1.
- **F3 – resolved.** `docs/testing.md` no longer contains `{{runner-befehl}}`
  or `{{coverage-schwelle}}`; it has no `{{...}}` placeholder left.
- **F4 – Open specification points.** `docs/SPECS.md` §10 has one open
  question (result delivery to the UI), and NFR-003 and NFR-004 are `planned`
  (`docs/SPECS.md:102-103`). FR-018 is implemented.
- **F5 – No percentiles.** The duration histogram exists
  (`apps/backend/lib/backend/metrics.ex:12,47-51`), but p50/p95/p99 are not
  computed (AB3.2).
- **R1 – AB6 depends on the human.** The acceptance scenario (AB7) was
  confirmed by the human on 2026-12-19; the vote on this document (AB6) cannot
  be given by an agent.

## 11. References

- [SPECS.md](SPECS.md) – requirements
- [testing.md](testing.md) – test concept
- [architecture.md](architecture.md) – component chain
- [observability.md](observability.md) – telemetry
- [adr/README.md](adr/README.md) – architecture decisions
- [pdr/README.md](pdr/README.md) – product decisions
- [index.md](index.md) – documentation index

## 12. M13 Restart v2 acceptance matrix

This section summarizes the acceptance matrix of the rebuilt M13 tree. The
durable evidence (commands, exit codes, counts, state invariant, full ADR/PDR
and FR matrices) is in [nachweise/TASK-86.1.2.md](nachweise/TASK-86.1.2.md);
that file is the single source for the M13 run results on `5941cc4`. The
post-review fixes (PRs #162–#164) changed checked files, so this matrix is
historical for `5941cc4`; the final run evidence on `d462dc7` (ExUnit 189:
calc 70 incl. 8 doctests, backend 39, frontend 80; Playwright 16; Robot 4;
Bats 8; 14 compose containers) is in
[nachweise/TASK-88.1.1.md](nachweise/TASK-88.1.1.md).

State: `main` `5941cc4`, checked paths last changed in `9d6f151`; the checked
paths are unchanged since then. Regenerate the evidence if a checked file
changes. Final post-review state: `main` `d462dc7` (see
[nachweise/TASK-88.1.1.md](nachweise/TASK-88.1.1.md) §1 for its invariant).

| Area | Result |
| --- | --- |
| Suites | ExUnit 182 (calc 70 incl. 8 doctests, backend 37, frontend 75), Playwright 16, Robot 4, Bats 8 — all green |
| Stack | 13 compose services healthy, `/api/health` HTTP 200, collector proof recorded (173 `frontend.request`, 54 `frontend.backend_call`, 54 `correlation_id`, 402 `Trace ID`) |
| ADR/PDR | ADR-0001 met/superseded; ADR-0002/0003/0006/0008/0009/0010/0011 green; ADR-0004/0005/0007 partial; PDR-0001/0002 superseded; PDR-0003/0005 green; PDR-0004 partial |
| FR | FR-001..013, FR-015, FR-016, FR-018 green; FR-014 partial (no retry path); FR-017 partial (no restart test) |
| NFR | NFR-001/002 green; NFR-003/004 planned (ADR-0009); NFR-005/006 partial; NFR-007 config-verified |
| AB1–AB4 | partial (fixed values/no per-run artifact; backend/calc spans absent; log/metric correlation proof absent; threat-model placeholders, `webui`/`step-ca` not covered) |
| AB5 | not met (open FR/NFR items, open SPECS §10 question, no M13 vote) |
| AB6 | not verified (historical pre-restart vote only; M13 approval pending) |
| AB7 | not verified (human checklist not re-run on the rebuilt stack) |

No red test and no product blocker was found. The open points are listed in
[nachweise/TASK-86.1.2.md](nachweise/TASK-86.1.2.md) section 6 and need
follow-up by governance and the human.
