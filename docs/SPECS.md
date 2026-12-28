# Specification — Distributed Calculator

[README](../README.md) → [docs/index.md](index.md) → **SPECS.md**

## 1. Purpose and Scope

This specification defines the behavior of the Distributed Calculator, a
learning and reference project that shows how a small Elixir/BEAM system is
split into web, queue, worker and persistence parts.

- **Scope:** arithmetic over arbitrary-precision integers, a web UI and an
  HTTP/JSON API, asynchronous calculation, result history, health reporting,
  local containerized deployment and observability.
- **Version:** `0.2.0` (see `VERSION`)
- **Status:** accepted for M0. The M5 service layer is recorded in section 4;
  later milestones refine the remaining details.

## 2. Summary

The user enters an expression with two integer operands and one operator
(`+`, `-`, `*`, `/`). The browser submits it to the web frontend, which accepts
the request and returns a correlation ID. The frontend forwards the job to the
backend over gRPC; the backend dispatches it to the service for
that operation, persists the result in PostgreSQL and publishes it to a Redis
Stream. The browser polls the frontend for the result and for the recent
history.

## 3. Goals and Non-Goals

### Goals

- Demonstrate a distributed BEAM application with one service per operation.
- Keep the calculation correct for arbitrary-precision integers.
- Show an asynchronous request/response flow with a correlation ID.
- Be observable from the first milestone (OpenTelemetry traces and logs).
- Run on a single host with rootless Podman.

### Non-Goals

- Free-text formulas with parentheses or operator precedence.
- Floating point or decimal arithmetic.
- Multi-user operation before M11.
- Cloud or Kubernetes deployment.
- Public exposure of the service.

## 4. Functional Requirements

The **M5 status** column records the implemented state of the service layer:

- **tested** — implemented and covered by an automated test.
- **implemented** — present in the code, not covered by an automated test.
- **partial** — part of the requirement exists; the rest is planned.
- **planned** — not implemented yet.

The status column records the implemented state of the service layer. The
current M13 Restart v2 tree carries ExUnit tests in
`apps/<app>/test/unit/` and `apps/<app>/test/integration/` for `calc_proto`,
`calc_add`, `calc_sub`, `calc_mul`, `calc_div` and `backend`; the frontend
test suite and the Playwright/Robot end-to-end suites under `test/` are still
being rebuilt (TASK-85.4.2, TASK-86.1.1). Requirements without a dedicated
test stay `implemented`. The current test inventory is in
[testing.md](testing.md#6-tools-and-commands).

| ID | Requirement | Priority | Acceptance criterion | M5 status |
|----|-------------|----------|----------------------|-----------|
| FR-001 | Addition of two integers | must | `+` returns the exact sum | tested |
| FR-002 | Subtraction of two integers | must | `-` returns the exact difference | implemented |
| FR-003 | Multiplication of two integers | must | `*` returns the exact product | implemented |
| FR-004 | Truncating integer division | must | `7 / 2` returns `3` | implemented |
| FR-005 | Negative operands | must | `-4 + 2` returns `-2` | implemented |
| FR-006 | Zero as operand is invalid | must | an operand `0` is rejected, including as divisor | implemented |
| FR-007 | Operand length limit | must | an operand with more than 100 digits is rejected | implemented |
| FR-008 | Zero as result is valid | must | `3 - 3` returns `0` and is a success | implemented |
| FR-009 | Invalid input rejected | must | HTTP 400 with a clear message; no queue job, no DB entry | tested: HTTP 400, message, no row, no stream entry |
| FR-010 | Submit a calculation | must | `POST /api/calculate` returns 202 with a UUIDv4 correlation ID | tested: 202 `{"id", "status": "accepted"}` |
| FR-011 | Fetch a result | must | `GET /api/results/:id` returns the result for the ID | tested: 200 with the row, 404 for unknown or malformed ID |
| FR-012 | Fetch history | must | `GET /api/history` returns the last 10 entries, newest first | tested: 10 rows, newest first, `?id=` excluded |
| FR-013 | Health endpoint | must | `GET /api/health` reports service health | implemented: `{"status": "ok"}`, liveness of the web node |
| FR-014 | Idempotent retry | must | a retry with the same correlation ID returns the same result and creates no second DB row | partial: the correlation ID is the primary key, so a second row is impossible, but the backend generates the ID per job and the API has no retry path |
| FR-015 | Backpressure | must | the backend runs 16 parallel workers with 128 pending jobs and answers 503 when full | implemented: 16/128 are the defaults (`BACKEND_MAX_WORKERS`, `BACKEND_MAX_PENDING`); the 503 path is tested |
| FR-016 | Durable ordering | must | a result is persisted to PostgreSQL before it is published to Redis Streams | implemented: the row is completed before the publish (`Backend.Server`); the integration test checks both the row and the stream entry |
| FR-017 | History across restarts | must | history survives a restart because it is read from PostgreSQL | implemented: `GET /api/history` reads PostgreSQL; a restart test is missing |
| FR-018 | Bilingual UI | should | the web UI has an EN/DE toggle, default English | implemented: `?lang` toggle, session-remembered; `localization_test.exs` |

### Input validation rules

An operand is an integer written as optional sign and digits. It is invalid if
it is `0`, if it has more than 100 digits, or if it is not an integer.
`Backend.Validation` rejects it with a message naming the offending field; the
LiveView displays that message, the API answers HTTP 400, and no queue job and
no database entry are created.

Division truncates toward zero: `7 / 2 = 3` and `-7 / 2 = -3`. The result `0`
is valid.

## 5. Non-Functional Requirements

| ID | Requirement | Category | Target | M5 status |
|----|-------------|----------|--------|-----------|
| NFR-001 | Parallel calculation | capacity | 16 workers | implemented: 16 is the default (`BACKEND_MAX_WORKERS`) |
| NFR-002 | Pending queue | capacity | 128 jobs, then 503 | implemented: 128 pending default (`BACKEND_MAX_PENDING`); 503 tested |
| NFR-003 | Browser poll interval | latency | every 500 ms | planned: the UI shows the synchronous RPC answer |
| NFR-004 | Poll timeout | latency | 5 s | planned; the RPC timeout is 4500 ms to stay within the budget |
| NFR-005 | Traceability | observability | OTel/OTLP traces across all components | implemented for frontend, backend and the `calc_*` apps |
| NFR-006 | Correlation in logs | observability | every log line carries the correlation ID | implemented via Logger metadata |
| NFR-007 | Single host exposure | security | only the web UI listens on loopback | implemented in `podman-compose.yml` |

## 6. User Stories

User stories use sequential IDs `US-001`, `US-002`, and so on.

### US-001: Calculate an expression

- **Actor:** user in a browser
- **Goal:** enter two operands and an operator and receive the result
- **Benefit:** quick, exact integer arithmetic in the browser
- **Acceptance criteria:**
  - [ ] `POST /api/calculate` accepts a valid expression and returns 202
        with a correlation ID.
  - [ ] The browser shows the result after polling, within the 5 s timeout.
  - [ ] An invalid expression returns HTTP 400 with a clear message.
- **Epic:** TASK-4 (no dedicated epic exists yet)
- **Implementing tasks:** tracked in the backlog; the requirement status is in
  section 4.
- **M5 note:** the HTTP API implements the submit and fetch endpoints; the
  LiveView form submits the expression and shows the result or the error
  without polling.

### US-002: See history

- **Actor:** user in a browser
- **Goal:** see the last results
- **Benefit:** review and compare recent calculations
- **Acceptance criteria:**
  - [ ] `GET /api/history` returns the last 10 entries, newest first.
  - [ ] The current result is not part of the list.
  - [ ] The list survives a restart.
- **Epic:** TASK-4 (no dedicated epic exists yet)
- **Implementing tasks:** tracked in the backlog; the requirement status is in
  section 4.
- **M5 note:** `GET /api/history` returns the rows from the `calculations`
  table; the web UI has no history list yet.

### US-003: Check health

- **Actor:** operator
- **Goal:** know whether the stack is running
- **Benefit:** fast diagnosis before investigating an error
- **Acceptance criteria:**
  - [ ] `GET /api/health` returns a success status when the service runs.
  - [ ] The endpoint needs no authentication.
- **Epic:** TASK-4 (no dedicated epic exists yet)
- **Implementing tasks:** tracked in the backlog; the requirement status is in
  section 4.
- **M5 note:** `GET /api/health` answers `{"status": "ok"}` for the web node;
  it does not probe the backend, database or collector.

## 7. Interfaces and Data

- **Interfaces:** see [architecture.md](architecture.md), section 6.
- **Data model:** a `calculations` table holds the correlation ID (uuid
  primary key), the operands as text, the operator, a nullable result as text,
  a `status` (`pending`, `completed`, `failed`), a nullable `error` message and
  a timestamp (`inserted_at`). The row is written when the job is accepted and
  updated when it completes or fails; `result` is required for `completed`,
  `error` for `failed` ([ADR-0006](adr/ADR-0006-calculation-status-and-errors.md)).
  The correlation ID is the idempotency key. History is a query over this
  table, ordered by timestamp descending, limited to 10 rows, served by
  `GET /api/history`; `GET /api/results/:id` reads one row. The data model is
  extended for per-user history in M11 (see
  [ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md)). Exact schema:
  [architecture.md](architecture.md) section 5.
- **Result stream:** completed results are appended to the Redis Stream
  `calculations:results` with `XADD ... MAXLEN ~ 10000`
  (`Backend.Redis`, `@max_length 10_000`). The trim is approximate, so the
  stream holds about 10,000 entries. No consumer reads it yet: the frontend
  has no `XREAD` loop and reads PostgreSQL instead. The stream is transport,
  not storage: PostgreSQL is the durable record, Redis runs without
  persistence, and trimming only drops results that were never consumed
  ([ADR-0004](adr/ADR-0004-redis-streams-result-channel.md)).
- **Migration lifecycle:** the schema is applied by the one-shot `migrate`
  compose service, which runs the backend release with an `eval` entrypoint
  (`Ecto.Migrator.with_repo/2`, `Ecto.Migrator.run(repo, :up, all: true)`)
  before `backend` and `frontend` start; both wait with
  `condition: service_completed_successfully`. A rerun is a no-op because
  applied versions are recorded in `schema_migrations`. Limitation of
  podman-compose 1.6.0: it maps that condition to
  `podman wait --condition=stopped`, and `podman wait` exits 0 even for a
  failed container, so a failed migration does not abort startup. Check
  `podman logs <project>_migrate_1` and the exit code if the schema looks
  stale (`podman-compose.yml` header,
  [ADR-0003](adr/ADR-0003-postgresql-history-store.md)).
- **Backup and restore:** `scripts/db-backup.sh`
  runs `pg_dump --format=custom` inside the running `db` container and writes
  `<database>-<UTC timestamp>.dump` to `.tmp/db-backups/` (git-ignored,
  overridable with `--dir`);
  `scripts/db-restore.sh` feeds such a dump to
  `pg_restore --clean --if-exists` in the same container. The restore is
  destructive, requires `--yes` on a non-interactive stdin, and needs
  `backend` and `frontend` stopped first so open connections cannot block the
  drops. Both scripts find the container through the compose service label
  `io.podman.compose.service=db`; details in
  [observability.md](observability.md) section 11.

## 8. Constraints and Assumptions

- **Technical constraints:** Elixir on the BEAM; PostgreSQL as durable store;
  Redis Streams as the result channel; Phoenix LiveView for the web UI; a
  single host with rootless Podman.
- **Assumptions:** the host provides Podman and `podman-compose`; the
  deployment is not publicly reachable; the project is a learning and
  reference artifact.

## 9. Acceptance Criteria

- [ ] All `must` requirements in section 4 are covered by tests.
- [ ] The API contract in section 7 is implemented as documented.
- [ ] A trace for one calculation spans browser request, backend, calc
      service, database and stream.

M5 evidence: the pre-restart evidence is historical; the current M13 tree has
ExUnit coverage in `apps/*/test/` as listed in section 4 and
[testing.md](testing.md). The rebuilt frontend has OTel spans on requests and
gRPC calls, while the backend and `calc_*` apps forward trace context and log
metadata without spans; FR-002 to FR-008, FR-013, FR-014 and FR-017 still lack
dedicated tests.

## 10. Open Questions

- [x] Wire format of the calculation request. Settled: the frontend calls the
      backend over gRPC (`calculator.v1.Backend` with `left`, `right`,
      `operator` and the actor); the backend calls the `calc_*` service over
      gRPC (`calculator.v1.Calculator`). The transport was Erlang distribution
      in M5 and is gRPC since M12
      ([ADR-0011](adr/ADR-0011-grpc-replaces-erlang-distribution.md)). The
      external interface is HTTP/JSON
      ([architecture.md](architecture.md) section 6).
- [x] Exact JSON field names and response shape of the HTTP API. The request is
      `{"left", "right", "operator"}`; a result or history row carries `id`,
      `left`, `right`, `operator`, `status`, `result`, `error`,
      `inserted_at` ([architecture.md](architecture.md) section 6).
- [x] Final worker count. 16 workers and 128 pending jobs are the defaults
      (NFR-001/NFR-002, `Backend.Server`).
- [ ] Result delivery to the UI. The HTTP result endpoint reads
      PostgreSQL via the backend; whether the web UI switches from the
      synchronous RPC answer to browser polling and `XREAD` is still open.
- [x] Milestone content. Status is tracked in [PROJECT.md](PROJECT.md)
      section 11; the scope of each milestone is maintained in the backlog,
      not in this specification.

## 11. References

- [docs/index.md](index.md) — documentation index
- [docs/PROJECT.md](PROJECT.md) — project overview
- [docs/architecture.md](architecture.md) — architecture
- [docs/adr/README.md](adr/README.md) — architecture decisions
- [docs/pdr/README.md](pdr/README.md) — product decisions

## 12. Change History

| Date | Version | Change | Author |
|------|---------|--------|--------|
| 2026-12-18 | 0.0.0 | Initial specification for M0 | governance |
| 2026-12-19 | 0.0.0 | Record the implemented M1 path and reconcile requirements with code and tests | governance |
| 2026-12-19 | 0.0.0 | Record the M5 service layer: HTTP API, status/error model, distributed dispatch, 16/128 defaults | governance |
| 2026-12-19 | 0.0.0 | Document the migration lifecycle, the result stream retention and the database backup/restore procedure | governance |
