# Specification — Distributed Calculator

[README](../README.md) → [docs/index.md](index.md) → **SPECS.md**

## 1. Purpose and Scope

This specification defines the behavior of the Distributed Calculator, a
learning and reference project that shows how a small Elixir/BEAM system is
split into web, queue, worker and persistence parts.

- **Scope:** arithmetic over arbitrary-precision integers, a web UI and an
  HTTP/JSON API, asynchronous calculation, result history, health reporting,
  local containerized deployment and observability.
- **Version:** `0.0.0` (see `VERSION`)
- **Status:** accepted for M0. The M1 path is recorded in section 4; later
  milestones refine the remaining details.

## 2. Summary

The user enters an expression with two integer operands and one operator
(`+`, `-`, `*`, `/`). The browser submits it to the web frontend, which accepts
the request and returns a correlation ID. The frontend forwards the job to the
backend over Erlang distribution; the backend dispatches it to the service for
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

The **M1 status** column records the implemented state after M1:

- **tested** — implemented and covered by an automated test.
- **implemented** — present in the code, not covered by an automated test.
- **partial** — part of the requirement exists; the rest is planned.
- **planned** — not implemented yet.

The two tests that cover behavior are the ExUnit integration test
`apps/frontend/test/frontend/calculator_live_test.exs` (LiveView form through
the real `Backend.Server` and `CalcAdd`, PostgreSQL and the Redis stream) and
the Playwright test `test/e2e/tests/calculator.spec.js` (browser against the
compose stack). Both exercise `2 + 3`; no other requirement has a dedicated
test yet.

| ID | Requirement | Priority | Acceptance criterion | M1 status |
|----|-------------|----------|----------------------|-----------|
| FR-001 | Addition of two integers | must | `+` returns the exact sum | tested |
| FR-002 | Subtraction of two integers | must | `-` returns the exact difference | implemented |
| FR-003 | Multiplication of two integers | must | `*` returns the exact product | implemented |
| FR-004 | Truncating integer division | must | `7 / 2` returns `3` | implemented |
| FR-005 | Negative operands | must | `-4 + 2` returns `-2` | implemented |
| FR-006 | Zero as operand is invalid | must | an operand `0` is rejected, including as divisor | implemented |
| FR-007 | Operand length limit | must | an operand with more than 100 digits is rejected | implemented |
| FR-008 | Zero as result is valid | must | `3 - 3` returns `0` and is a success | implemented |
| FR-009 | Invalid input rejected | must | HTTP 400 with a clear message; no queue job, no DB entry | partial: the message is shown in the LiveView and nothing is stored; HTTP 400 needs the API |
| FR-010 | Submit a calculation | must | `POST /api/calculate` returns 202 with a UUIDv4 correlation ID | planned as HTTP; the LiveView form is the M1 submit path |
| FR-011 | Fetch a result | must | `GET /api/results/:id` returns the result for the ID | planned |
| FR-012 | Fetch history | must | `GET /api/history` returns the last 10 entries, newest first | planned as API; history is the `calculations` table |
| FR-013 | Health endpoint | must | `GET /api/health` reports service health | planned |
| FR-014 | Idempotent retry | must | a retry with the same correlation ID returns the same result and creates no second DB row | partial: the correlation ID is the primary key, so a second row is impossible; the M1 UI generates a new ID per submit and has no retry path |
| FR-015 | Backpressure | must | the backend runs 16 parallel workers with 128 pending jobs and answers 503 when full | implemented with 2 workers and 128 pending jobs; the pool is bounded; 16 workers and HTTP 503 are planned |
| FR-016 | Durable ordering | must | a result is persisted to PostgreSQL before it is published to Redis Streams | implemented (persist, then publish); the integration test checks both the row and the stream entry |
| FR-017 | History across restarts | must | history survives a restart because it is read from PostgreSQL | partial: rows persist in PostgreSQL; there is no history API or UI |
| FR-018 | Bilingual UI | should | the web UI has an EN/DE toggle, default English | planned |

### Input validation rules

An operand is an integer written as optional sign and digits. It is invalid if
it is `0`, if it has more than 100 digits, or if it is not an integer. In M1
`Backend.Validation` rejects it with a message naming the offending field; the
LiveView displays that message and no queue job and no database entry are
created. HTTP 400 for the same rejection is part of the planned HTTP API.

Division truncates toward zero: `7 / 2 = 3` and `-7 / 2 = -3`. The result `0`
is valid.

## 5. Non-Functional Requirements

| ID | Requirement | Category | Target | M1 status |
|----|-------------|----------|--------|-----------|
| NFR-001 | Parallel calculation | capacity | 16 workers | 2 workers implemented |
| NFR-002 | Pending queue | capacity | 128 jobs, then 503 | 128 pending implemented; HTTP 503 planned |
| NFR-003 | Browser poll interval | latency | every 500 ms | planned |
| NFR-004 | Poll timeout | latency | 5 s | planned; the M1 RPC timeout is 4500 ms to stay within the budget |
| NFR-005 | Traceability | observability | OTel/OTLP traces across all components | implemented for frontend, backend, calc_add |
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
- **M1 note:** the LiveView form submits the expression and shows the result
  or the error without the HTTP API; polling is planned.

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
- **M1 note:** there is no history list in the UI; the rows are stored in the
  `calculations` table and asserted by the integration and e2e tests.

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
- **M1 note:** no health endpoint exists yet; container restart policies cover
  crashes in the compose stack.

## 7. Interfaces and Data

- **Interfaces:** see [architecture.md](architecture.md), section 6.
- **Data model:** a `calculations` table holds the correlation ID (uuid
  primary key), the operands as text, the operator, the result as text, and a
  timestamp (`inserted_at`). There is no error column in M1; only successful
  calculations are stored. The correlation ID is the idempotency key. History
  is a query over this table, ordered by timestamp descending, limited to 10
  rows; the query and its API are planned, the rows already exist. The data
  model is extended for per-user history in M11 (see
  [ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md)). Exact schema:
  [architecture.md](architecture.md) section 5.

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

M1 evidence: only the `2 + 3` path is covered by tests (section 4). The
trace spans frontend, backend and calc_add; the criterion stays open until
the remaining `must` requirements are tested.

## 10. Open Questions

- [x] Wire format of the calculation request. Settled for the M1 path: the
      frontend calls the backend with an Erlang term over Erlang distribution
      (`:rpc.call/5` on `Backend.Server.calculate/4` with `left`, `right`,
      `operator` and `traceparent`); the backend calls the `calc_*` app in the
      same umbrella directly. The external interface is HTTP/JSON, specified
      in [architecture.md](architecture.md) section 6.
- [ ] Exact JSON field names and response shape of the HTTP API. Not fixed
      yet: the M1 UI uses the LiveView form and no HTTP route is implemented.
      The endpoint list is in [architecture.md](architecture.md) section 6.
- [ ] Final worker count. The specification targets 16 workers (NFR-001);
      M1 runs 2 (`Backend.Server`). The value is settled in a later milestone.
- [ ] Result delivery to the frontend. M1 returns the result synchronously
      over `:rpc.call/5`; whether the HTTP API path uses browser polling and
      `XREAD` from the Redis stream is decided with the API.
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
