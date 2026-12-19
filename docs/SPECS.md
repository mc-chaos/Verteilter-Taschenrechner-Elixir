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
- **Status:** accepted for M0; details are refined per milestone.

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

| ID | Requirement | Priority | Acceptance criterion |
|----|-------------|----------|----------------------|
| FR-001 | Addition of two integers | must | `+` returns the exact sum |
| FR-002 | Subtraction of two integers | must | `-` returns the exact difference |
| FR-003 | Multiplication of two integers | must | `*` returns the exact product |
| FR-004 | Truncating integer division | must | `7 / 2` returns `3` |
| FR-005 | Negative operands | must | `-4 + 2` returns `-2` |
| FR-006 | Zero as operand is invalid | must | an operand `0` is rejected, including as divisor |
| FR-007 | Operand length limit | must | an operand with more than 100 digits is rejected |
| FR-008 | Zero as result is valid | must | `3 - 3` returns `0` and is a success |
| FR-009 | Invalid input rejected | must | HTTP 400 with a clear message; no queue job, no DB entry |
| FR-010 | Submit a calculation | must | `POST /api/calculate` returns 202 with a UUIDv4 correlation ID |
| FR-011 | Fetch a result | must | `GET /api/results/:id` returns the result for the ID |
| FR-012 | Fetch history | must | `GET /api/history` returns the last 10 entries, newest first |
| FR-013 | Health endpoint | must | `GET /api/health` reports service health |
| FR-014 | Idempotent retry | must | a retry with the same correlation ID returns the same result and creates no second DB row |
| FR-015 | Backpressure | must | the backend runs 16 parallel workers with 128 pending jobs and answers 503 when full |
| FR-016 | Durable ordering | must | a result is persisted to PostgreSQL before it is published to Redis Streams |
| FR-017 | History across restarts | must | history survives a restart because it is read from PostgreSQL |
| FR-018 | Bilingual UI | should | the web UI has an EN/DE toggle, default English |

### Input validation rules

An operand is an integer written as optional sign and digits. It is invalid if
it is `0`, if it has more than 100 digits, or if it is not an integer. An
invalid request is answered with HTTP 400 and a message naming the offending
field. It creates no queue job and no database entry.

Division truncates toward zero: `7 / 2 = 3` and `-7 / 2 = -3`. The result `0`
is valid.

## 5. Non-Functional Requirements

| ID | Requirement | Category | Target |
|----|-------------|----------|--------|
| NFR-001 | Parallel calculation | capacity | 16 workers |
| NFR-002 | Pending queue | capacity | 128 jobs, then 503 |
| NFR-003 | Browser poll interval | latency | every 500 ms |
| NFR-004 | Poll timeout | latency | 5 s |
| NFR-005 | Traceability | observability | OTel/OTLP traces across all components |
| NFR-006 | Correlation in logs | observability | every log line carries the correlation ID |
| NFR-007 | Single host exposure | security | only the web UI listens on loopback |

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
- **Implementing tasks:** none yet; task IDs are added when M1 tasks exist.

### US-002: See history

- **Actor:** user in a browser
- **Goal:** see the last results
- **Benefit:** review and compare recent calculations
- **Acceptance criteria:**
  - [ ] `GET /api/history` returns the last 10 entries, newest first.
  - [ ] The current result is not part of the list.
  - [ ] The list survives a restart.
- **Epic:** TASK-4 (no dedicated epic exists yet)
- **Implementing tasks:** none yet.

### US-003: Check health

- **Actor:** operator
- **Goal:** know whether the stack is running
- **Benefit:** fast diagnosis before investigating an error
- **Acceptance criteria:**
  - [ ] `GET /api/health` returns a success status when the service runs.
  - [ ] The endpoint needs no authentication.
- **Epic:** TASK-4 (no dedicated epic exists yet)
- **Implementing tasks:** none yet.

## 7. Interfaces and Data

- **Interfaces:** see [architecture.md](architecture.md), section 6.
- **Data model:** a `calculations` table holds the correlation ID, the
  operands, the operator, the result or error, and a timestamp. The
  correlation ID is unique and is the idempotency key. History is a query over
  this table, ordered by timestamp descending, limited to 10 rows. The data
  model is extended for per-user history in M11 (see
  [ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md)).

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
