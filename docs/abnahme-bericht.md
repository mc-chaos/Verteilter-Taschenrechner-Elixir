# Abnahme-Bericht M7

[README](../README.md) → [docs/index.md](index.md) → **abnahme-bericht.md**

Filled instance of the [acceptance catalog](abnahme.md) for this project.
Product: **Verteilter Taschenrechner (Distributed Calculator)**.
Version: **0.2.0** (`VERSION`). Date: 2026-12-19.
Branch `M7/task-50-report`, based on `main` at `7e74fdd`.
Author: governance.

Every claim below is either a file reference or a recorded run result.
The run evidence was produced on `main` at `7e74fdd` and is quoted in
[§6](#6-ab5--no-open-points) with the log path
`.tmp/acceptance-20261219-135729.log`. Results that are not covered by a run
are marked *not verified* instead of being filled with invented values.

## 1. Project parameters

The placeholders of [abnahme.md](abnahme.md#projektparameter), filled for
this project.

| Placeholder | Value | Source |
| --- | --- | --- |
| `{{anzahl}}` | 4 | `docs/SPECS.md` §4 (`+`, `-`, `*`, `/`) |
| `{{operationsliste}}` | Addition, Subtraction, Multiplication, Division | `docs/SPECS.md` §4, FR-001 to FR-004 |
| `{{wertebereich}}` | Arbitrary-precision integers; the only browser run uses the fixed values 2 and 3. No random range with a seed exists (F2). | `docs/SPECS.md` §1; `test/e2e/tests/calculator.spec.js:134-136` |
| `{{einstiegspunkt}}` | `http://localhost:8090` | `podman-compose.yml:226`; `test/e2e/README.md:49` |
| `{{komponentenkette}}` | Playwright → Phoenix LiveView (frontend) → `Frontend.BackendClient` → `Backend.Server` → `calc_*` nodes → PostgreSQL / Redis Stream → OTel collector | `docs/architecture.md:8-18,79-98,169-177`; `test/e2e/tests/calculator.spec.js` |
| `{{externe Systeme}}` | OTel collector (`opentelemetry-collector-contrib:0.114.0`) | `podman-compose.yml:127-170`; `config/otel-collector.yaml` |
| `{{weboberfläche}}` | Phoenix LiveView web UI (`Frontend.CalculatorLive`) | `apps/frontend/lib/frontend/live/calculator_live.ex` |
| `{{html-tag}}` | `<meta name="trace-id" content="...">` | `apps/frontend/lib/frontend/layouts.ex:18`; `apps/frontend/lib/frontend/trace.ex:5-10` |
| `{{health-endpunkte}}` | `GET /api/health` (frontend); collector `health_check` on `0.0.0.0:13133` (internal, not published); compose health checks for PostgreSQL (`pg_isready`) and Redis (`redis-cli ping`) | `config/otel-collector.yaml:55-58`; `podman-compose.yml:88-96,116-124`; `docs/SPECS.md` FR-013 |
| `{{infrastruktur}}` | PostgreSQL 16, Redis 7, OTel collector 0.114.0, Phoenix web UI. This project has **no Nginx** and no separate reverse proxy. | `podman-compose.yml`; `docs/architecture.md:50-62` |
| `{{abnahmeszenario}}` | One calculation in the browser and a check of the history entry and of the German UI. Concrete steps in §8. | this report, §8 |
| `{{zu prüfende Vorgabe}}` | The correlation ID of the calculation appears in exactly one trace in the collector sink | `test/e2e/tests/calculator.spec.js:158-169` |
| `{{werkzeug}}` | Browser plus `grep` on `.tmp/otel-sink/traces.jsonl`. No Otel-TUI is configured in this project. | `config/otel-collector.yaml:7-13` |
| `{{projekt-spezifische Ergänzungen}}` | Elixir umbrella with one app per operation; HTTP/JSON API; bilingual UI via `?lang=de` | `docs/SPECS.md`; `docs/architecture.md` |

## 2. AB1 – Functional end-to-end runs

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB1.1 | One Playwright run per operation, random values with a documented seed | **not met** | The suite defines exactly one test, `2 + 3` (`test/e2e/tests/calculator.spec.js:129`). `-`, `*`, `/` have no browser run; the values are fixed, not drawn from a range, and there is no seed (F2). |
| AB1.2 | Entry point, trigger, result, history per run | **met for `+`** | The test opens `/`, fills the form, clicks Calculate, expects `Result: 5` and exactly one history row (`calculator.spec.js:132-149`); recorded result: `1 passed (7.3s)` for "2 + 3 shows the result and stores exactly one history row" (§6). |
| AB1.3 | Expected result computed independently and compared | **partial** | The expectation is the literal `5` and `2\|+\|3\|5` (`calculator.spec.js:140,149`); it is not computed by an independent oracle in the test. |
| AB1.4 | Evidence per run: inputs, expected/actual, trace ID | **partial** | Inputs, expected values and the correlation ID are asserted (`calculator.spec.js:153-165`); the recorded trace carries `correlation.id 84a6ec1c` (shortened) with the spans `frontend.backend_call`, `backend.calculate` and `backend.redis.publish` (§6). No per-run artifact is stored beyond the log. |

The operation-level matrix (ExUnit) covers the remaining operations; see
§9.

## 3. AB2 – Trace and context propagation

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB2.1 | Exactly one trace per full run over the component chain incl. external systems | **partial** | The e2e test asserts that exactly one trace in the collector sink carries the correlation ID (`calculator.spec.js:158-165`) and checks the spans `backend.calculate` and `backend.redis.publish` (`:168-169`). Recorded in `.tmp/otel-sink/traces.jsonl`: `correlation.id 84a6ec1c` (shortened) with the spans `frontend.backend_call`, `backend.calculate`, `backend.redis.publish` (§6). It does not assert a span for every chain member. |
| AB2.2 | Trace ID embedded in the HTML response and adopted by browser JS | **met by code** | `<meta name="trace-id">` in the layout (`layouts.ex:18`); the script forwards it as `x-trace-id` and as the LiveView connect parameter (`layouts.ex:37-52`); description in `trace.ex:5-10`. |
| AB2.3 | Every request of the web UI runs under this trace ID | **met by code** | The router stores the ID in the session (`apps/frontend/lib/frontend/router.ex:22-24`); the LiveView mounts with it (`calculator_live.ex:19-26`). |
| AB2.4 | A new transaction triggers a new trace ID per session/tab | **not verified** | No test asserts it. `Frontend.Trace.current_trace_id/0` derives the ID from the current span (`trace.ex:20-25`), but no run evidence exists. |
| AB2.5 | Complete trace, no orphan spans, no break between components | **not verified** | The e2e test checks two span names only; span linkage is not asserted. |

## 4. AB3 – Observability

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB3.1 | Traces, metrics and logs captured and transmitted via OTLP | **partial** | The collector receives OTLP for all three signals (`config/otel-collector.yaml:18-24,62-74`). Traces are instrumented across frontend, backend and `calc_*` (`docs/SPECS.md` NFR-005). The backend exports metrics over OTLP/gRPC (`apps/backend/lib/backend/metrics.ex:143-158`). The application exports **no log records**; `logs.jsonl` stays empty (`calculator.spec.js:171-174`). |
| AB3.2 | Usage per operation, durations incl. p50/p95/p99 | **partial** | Instruments exist: `backend.calculation.accepted` (counter, attributes `operator`), `backend.calculation.errors`, `backend.calculation.duration` (histogram, ms) (`metrics.ex:3-16`). Recorded metric evidence (TASK-46 lane): `backend.calculation.accepted{operator="+",status="completed"}=1`, `backend.calculation.errors{reason="invalid_input"}=1`, duration histogram count=1 sum=31ms (§6). Percentiles are not computed anywhere (F5). |
| AB3.3 | Health metrics of the services and of DB and MQ | **met by configuration** | `GET /api/health` (`docs/SPECS.md` FR-013; `fr_matrix_acceptance_test.exs:125-130`); collector `health_check` extension (`otel-collector.yaml:55-58`); PostgreSQL and Redis compose health checks (`podman-compose.yml:88-96,116-124`). The web and `calc_*` containers have no health check (`podman-compose.yml:254,304,330,356,382,408`). |
| AB3.4 | Performance metrics of the infrastructure components | **not met** | No metrics are collected for PostgreSQL, Redis or the collector beyond their health checks. |
| AB3.5 | Logs and metrics correlated with the trace via the trace ID | **partial** | Logger metadata carries the trace/correlation ID (`apps/frontend/lib/frontend/backend_client.ex:56`; `docs/SPECS.md` NFR-006). Metrics are recorded under `:otel_ctx` (`metrics.ex:111-125`), so correlation is possible, but no run verifies it. |

## 5. AB4 – Documentation complete

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB4.1 | Every position exists, is current and linked from the index: goal, plan, concept, ADR + PDR, architecture incl. drawings, process description, component description, data-flow diagram, security architecture, threat model | **met** | All positions are linked from `docs/index.md:13-37`: `PROJECT.md` (goal), `project-start.md` (plan), `SPECS.md`/`principles.md` (concept), `adr/README.md` + `pdr/README.md`, `architecture.md` (components, data flow, ASCII diagrams at `:47,169-177`), `workflow.md`/`communication.md` (process), `security.md`, `threat-model.md`. |
| AB4.2 | Each position names the project-specific additions | **partial** | The documents carry project content (for example `threat-model.md:16-22`), but template placeholders remain in `docs/testing.md:77,157` (`{{runner-befehl}}`, `{{coverage-schwelle}}`) (F3). |
| AB4.3 | The threat model covers every component from architecture.md | **met** | `docs/threat-model.md:16-22` names frontend, backend, all four `calc_*` apps, PostgreSQL, Redis, OTel collector, browser and Erlang distribution, which is the component list of `docs/architecture.md:50-62`. |

## 6. AB5 – No open points

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB5.1 | No open findings, check points or conditions in reviews and in the backlog | **not met** | Open question in `docs/SPECS.md` §10 (result delivery to the UI, unchecked); FR-018, NFR-003 and NFR-004 are `planned` (`docs/SPECS.md:83,102-103`) (F4). The backlog holds no task files in this worktree (`backlog/tasks`, `backlog/completed` and `backlog/archive/tasks` are empty), so no backlog condition can be cited or ruled out. No `TODO`/`FIXME` exists in `apps/**` (grep, no matches). |
| AB5.2 | Delimitation as table | **recorded** | See the table below. |
| AB5.3 | A point is closed when fixed or explicitly accepted with who, why and reference | **partial** | The open items above have no acceptance record. |

| Count | Cases in this project |
| --- | --- |
| Counts as open | `docs/SPECS.md` §10 open question; `planned` FR-018/NFR-003/NFR-004; AB7 not yet confirmed by a human |
| Does not count as open | The `docs/testing.md` placeholders are a documentation defect, tracked as F3 with a file reference; the collector's empty `logs.jsonl` is a documented limitation (`calculator.spec.js:171-174`), tracked as part of AB3.1 |

### Execution evidence

Recorded on `main` at `7e74fdd`. Log:
`.tmp/acceptance-20261219-135729.log`. The `.tmp/` directory is gitignored,
so the log is a local file, not a versioned proof.

| Evidence | Command | Result |
| --- | --- | --- |
| Both acceptance levels | `scripts/acceptance.sh` (`scripts/acceptance.sh:272-305`) | `EXIT=0`; summary lines: `ExUnit integration : PASS`, `Playwright e2e : PASS`, `Overall : PASS` |
| ExUnit | `MIX_HOME=.tools/mix mix test` (`docs/testing.md:133`) | Per app, all passed: backend 32, frontend 25, calc_div 11, calc_add 9, calc_mul 9, calc_sub 8 |
| Playwright e2e | `cd test/e2e && npm run acceptance` (`test/e2e/package.json:7`) | `1 passed (7.3s)` for "2 + 3 shows the result and stores exactly one history row" |
| Collector sink trace with `correlation.id` | `grep '"correlation.id":"<uuid>"' .tmp/otel-sink/traces.jsonl` (`config/otel-collector.yaml:12-13`) | `correlation.id 84a6ec1c` (shortened); span names `frontend.backend_call`, `backend.calculate`, `backend.redis.publish` |
| Metrics exported | OTLP metric reader (`metrics.ex:143-151`) | Earlier metric evidence (TASK-46 lane): `backend.calculation.accepted{operator="+",status="completed"}=1`, `backend.calculation.errors{reason="invalid_input"}=1`, duration histogram count=1 sum=31ms |
| Run log | — | `.tmp/acceptance-20261219-135729.log` |

The metrics values come from the TASK-46 lane, not from the M7 acceptance
run; they are labelled as such.

## 7. AB6 – Council evaluation and approval

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AB6.1 | Judge, Paladin, Skeptic and `governance` assess AB4; the approval is documented as a vote | **no vote recorded** | No vote on this acceptance report exists. The validator gate comments in the backlog tasks could not be read: this worktree holds no task files under `backlog/tasks`, `backlog/completed` or `backlog/archive/tasks`. The 16 gate vote files for PR-38 to PR-41 under `review/{test,judge,devil,review}/` concern the template infrastructure PRs, not AB4 of this project. |

Gate votes present (header vote of each file; later addenda are inside the
files):

| PR | Test | Judge | Devil | Review |
| --- | --- | --- | --- | --- |
| PR-38 | `pass` | `pass` | `pass` | `pass` |
| PR-39 | `pass` | `pass` | `pass` | `pass` |
| PR-40 | `pass` | `pass` | `pass` | `pass` |
| PR-41 | `pass` (Bestätigung, `review/test/PR-41.md:717`) | `pass` (Bestätigung, `review/judge/PR-41.md:552`) | `pass` | `pass` |

No vote covers this report, so AB6.1 stays open.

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
   (`calculator_live.ex:82-87`).
5. Check the history entry. The web UI shows **no history list**
   (`test/e2e/README.md:54-60`), so inspect the row in PostgreSQL:

   ```bash
   podman exec verteilter-taschenrechner-elixir_db_1 psql -U calculator \
     -d calculator_dev -tAc \
     "SELECT left_operand, operator, right_operand, result, id
        FROM calculations ORDER BY inserted_at DESC LIMIT 1"
   ```

   Expected: `2|+|3|5|<uuid>`.
6. Switch to German: open `http://localhost:8090/?lang=de`. Expected: German
   labels (*Linker Operand*, *Berechnen*) and `<html lang="de">`; the default
   page stays English (`localization_test.exs:19-39`). There is no toggle
   button in the UI; the language is selected by the query parameter and kept
   in the session (`FR-018`).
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

Test files per functional requirement. "Defined" means a test for it exists
in the file; it does not mean that it ran green in this session.

| FR | Requirement | Test file | Status |
| --- | --- | --- | --- |
| FR-001 | Addition | `apps/frontend/test/frontend/calculator_live_test.exs:51`; `apps/calc_add/test/calc_add_test.exs`; `test/e2e/tests/calculator.spec.js:129` | tested (defined) |
| FR-002 | Subtraction | `apps/frontend/test/frontend/fr_matrix_acceptance_test.exs:57`; `apps/calc_sub/test/calc_sub_test.exs` | tested (defined) |
| FR-003 | Multiplication | `fr_matrix_acceptance_test.exs:67`; `apps/calc_mul/test/calc_mul_test.exs` | tested (defined) |
| FR-004 | Division, truncating | `fr_matrix_acceptance_test.exs:78`; `apps/calc_div/test/calc_div_test.exs` | tested (defined) |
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
| FR-018 | Bilingual UI | `apps/frontend/test/frontend/localization_test.exs:19,30` | tested (defined); the toggle is not implemented |

## 10. Findings

Labels are unique for this report.

- **F1 – resolved: run evidence recorded.** `scripts/acceptance.sh` on `main`
  (`7e74fdd`) exited `0` with both levels `PASS`; the per-app ExUnit counts,
  the Playwright result, the trace and the metric values are quoted in §6.
  Log: `.tmp/acceptance-20261219-135729.log`.
- **F2 – Playwright covers only addition.** `test/e2e/tests/calculator.spec.js`
  has one test with fixed operands `2` and `3`; `-`, `*`, `/` have no browser
  run, no random range and no seed (AB1.1).
- **F3 – Template placeholders in `docs/testing.md`.** Lines 77 and 157 still
  contain `{{runner-befehl}}` and `{{coverage-schwelle}}` (AB4.2).
- **F4 – Open specification points.** `docs/SPECS.md` §10 has one unchecked
  question, and FR-018, NFR-003 and NFR-004 are `planned` (AB5.1).
- **F5 – No percentiles.** The duration histogram exists
  (`apps/backend/lib/backend/metrics.ex:12`), but p50/p95/p99 are not computed
  (AB3.2).
- **R1 – AB7 depends on the human.** The scenario in §8 cannot be confirmed
  by an agent.

## 11. References

- [abnahme.md](abnahme.md) – acceptance catalog
- [SPECS.md](SPECS.md) – requirements
- [testing.md](testing.md) – test concept
- [architecture.md](architecture.md) – component chain
- [observability.md](observability.md) – telemetry
- [index.md](index.md) – documentation index
