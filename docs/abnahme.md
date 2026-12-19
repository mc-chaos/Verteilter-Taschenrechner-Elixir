# Acceptance – catalog and report

[README](../README.md) → [docs/index.md](index.md) → **abnahme.md**

Filled instance of the acceptance catalog for this project.
Product: **Verteilter Taschenrechner (Distributed Calculator)**.
Version: **0.2.0** (`VERSION`). Date: 2026-12-19.
Author: governance. Document branch: `M8/task-51-4-abnahme`, based on `main`
at `532e0a2`.

Every claim below is either a file reference or a recorded run result with its
source. No acceptance run was executed while this revision was written. Earlier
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
| `{{einstiegspunkt}}` | `http://localhost:8090` | `podman-compose.yml:226`; `test/e2e/README.md:49` |
| `{{komponentenkette}}` | Playwright → Phoenix LiveView (frontend) → `Frontend.BackendClient` → `Backend.Server` → `calc_*` nodes → PostgreSQL / Redis Stream → OTel collector | `docs/architecture.md` §4, §6, §7; `test/e2e/tests/calculator.spec.js` |
| `{{externe Systeme}}` | OTel collector (`opentelemetry-collector-contrib:0.114.0`) | `podman-compose.yml:127-128`; `config/otel-collector.yaml` |
| `{{weboberfläche}}` | Phoenix LiveView web UI (`Frontend.CalculatorLive`) | `apps/frontend/lib/frontend/live/calculator_live.ex` |
| `{{html-tag}}` | `` `<meta name="trace-id" content="...">` `` | `apps/frontend/lib/frontend/layouts.ex:24`; `apps/frontend/lib/frontend/trace.ex:5-13` |
| `{{health-endpunkte}}` | `GET /api/health` (frontend); collector `health_check` on `0.0.0.0:13133` (internal, not published) plus a compose healthcheck that validates the collector config; compose health checks for PostgreSQL (`pg_isready`) and Redis (`redis-cli ping`); the frontend and `calc_*` containers have no compose healthcheck | `config/otel-collector.yaml:55-58`; `podman-compose.yml:88-96,116-124,160-169,254`; `docs/SPECS.md` FR-013 |
| `{{infrastruktur}}` | PostgreSQL 16, Redis 7, OTel collector 0.114.0, Phoenix web UI. This project has **no Nginx** and no separate reverse proxy. | `podman-compose.yml`; `docs/architecture.md` §7 |
| `{{abnahmeszenario}}` | One calculation in the browser, a check of the persisted history row, a check of the EN/DE switch and a check of the trace. Concrete steps in [§8](#8-ab7--human-acceptance-test-pending). | this document, §8 |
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
| Counts as open | `docs/SPECS.md` §10 result-delivery question; `planned` NFR-003/NFR-004; AB6 without a vote; AB7 not yet confirmed by a human |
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

## 8. AB7 – Human acceptance test (pending)

Status: **pending the human's confirmation**. The scenario is written out
below; nobody has executed it yet.

1. Start the stack from the repository root: `podman-compose up -d`. The web UI
   is published only on loopback: `http://localhost:8090`
   (`podman-compose.yml:226`).
2. Open `http://localhost:8090` in a browser.
3. Enter `2` in *Left operand*, select `+` as *Operator*, enter `3` in
   *Right operand* and click *Calculate*.
4. Expected: `Result: 5` appears (`#result`), and no error appears (`#error`)
   (`calculator_live.ex:85-90`).
5. Check the history entry. The web UI shows **no history list**
   (`test/e2e/README.md:71-77`), so inspect the row in PostgreSQL:

   ```bash
   podman exec verteilter-taschenrechner-elixir_db_1 psql -U calculator \
     -d calculator_dev -tAc \
     "SELECT left_operand, operator, right_operand, result, id
        FROM calculations ORDER BY inserted_at DESC LIMIT 1"
   ```

   Expected: `2|+|3|5|<uuid>`.
6. Switch the language: click *Deutsch* in the language switch (or open
   `http://localhost:8090/?lang=de`). Expected: German labels (*Linker
   Operand*, *Berechnen*) and `<html lang="de">`; the choice stays for the
   session. Click *English* to switch back; the default is English
   (`localization_test.exs:19-49`, switch at `layouts.ex:30-33`, parameter
   handling at `locale.ex:29-41`).
7. Check the trace: take the UUID from step 5 and run
   `grep '"correlation.id":"<uuid>"' .tmp/otel-sink/traces.jsonl` in the
   repository root. Expected: the spans of exactly one trace, including
   `backend.calculate` and `backend.redis.publish`. No Otel-TUI is part of this
   project; the collector sink and the collector log are the available tools.
8. Record the outcome here: **pending** (passed / findings).

| ID | Criterion | Status |
| --- | --- | --- |
| AB7.1 | A human performs the scenario | **pending** |
| AB7.2 | The human checks the correlation ID in the tool | **pending** |
| AB7.3 | The result (passed / findings) is documented | **pending** |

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
- **R1 – AB6 and AB7 depend on the human.** Neither the vote nor the acceptance
  scenario can be confirmed by an agent.

## 11. References

- [SPECS.md](SPECS.md) – requirements
- [testing.md](testing.md) – test concept
- [architecture.md](architecture.md) – component chain
- [observability.md](observability.md) – telemetry
- [adr/README.md](adr/README.md) – architecture decisions
- [pdr/README.md](pdr/README.md) – product decisions
- [index.md](index.md) – documentation index
