# ADR-0006: Calculation status and errors on the row

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-33`

## Status

`accepted`

## Context

The M5 service layer turns the synchronous LiveView path into an HTTP/JSON
API: `POST /api/calculate` accepts a job, `GET /api/results/:id` fetches one
result and `GET /api/history` lists recent ones ([SPECS.md](../SPECS.md)
section 4, [architecture.md](../architecture.md) section 6). Acceptance
returns before the worker has calculated, so the caller polls for an answer
and must be able to see three things: that the job exists, that it finished
with a result, or that it failed with a reason.

Before M5 a row was written only for a successful calculation: the original
migration declared `result` `NOT NULL` and there was no error column
([ADR-0003](ADR-0003-postgresql-history-store.md)). A failure after
acceptance then had nowhere durable to go, and a poll for an in-flight job
found nothing.

## Decision

- **A row is inserted when the job is accepted**, with a generated UUIDv4
  correlation ID and `status = "pending"` (`Backend.Calculations.accept/1`).
- **The `calculations` table carries the lifecycle** in `status`
  (`"pending"`, `"completed"`, `"failed"`) plus a nullable `error` message;
  `result` becomes nullable
  (`apps/backend/priv/repo/migrations/20261219010000_add_status_and_error_to_calculations.exs`).
- **Completion and failure update the row:** `complete/2` sets
  `"completed"`, the result text and clears the error; `fail/2` sets
  `"failed"` and the message (`Backend.Calculations`).
- **The changeset enforces the payload:** `status` must be one of the three
  values, a `"completed"` row requires `result`, a `"failed"` row requires
  `error` (`Backend.Calculation`).
- **Only completed results are published** to the Redis Stream; a failed row
  stays in PostgreSQL and is not sent to the stream (`Backend.Server`).
- **The row is written only for an accepted job.** A validation error or a
  full pool is rejected before the insert, so no orphan `pending` row remains.
- **`GET /api/results/:id` reads PostgreSQL, not the stream.** The frontend
  asks the backend over Erlang distribution for the row
  (`BackendClient.result/1` → `Backend.Calculations.get/1`), returns it as JSON
  with `id`, `left`, `right`, `operator`, `status`, `result`, `error` and
  `inserted_at`, and answers 404 for an unknown or malformed ID. History is the
  same query ordered newest first and limited to 10.

This narrows the role of the Redis Stream to a notification channel for
consumers; it is no longer needed to read a single result
([ADR-0004](ADR-0004-redis-streams-result-channel.md)).

## Consequences

- Positive: one durable lifecycle per correlation ID. The API can answer a
  poll at any time with `pending`, `completed` or `failed`, and history shows
  failed jobs too.
- Positive: errors survive a restart and are visible to the operator through
  the result and history endpoints, not only in logs.
- Positive: the client sees the same row whether the result came from the
  stream or from a direct read; PostgreSQL stays the single source of truth
  ([ADR-0003](ADR-0003-postgresql-history-store.md)).
- Negative: a row exists before a result does, so readers must handle
  `result == nil` together with `status`.
- Negative: `result` lost its `NOT NULL` guarantee; the check moved into the
  changeset, which a direct SQL write can bypass.
- Risks: a worker that dies between accept and update leaves a `pending` row.
  The `:DOWN` handler marks it `"failed"`, but a backend crash in that window
  leaves it `pending` forever; a cleanup job is not implemented.

## Alternatives

- **Stream-only error field (keep the table success-only and carry errors in
  the Redis entry)** — rejected: the stream is transport, not the store
  ([ADR-0003](ADR-0003-postgresql-history-store.md)); an error would vanish
  for a reader that was disconnected, and `GET /api/results/:id` would need a
  second source besides PostgreSQL. A pending job has no entry at all.
- **Separate jobs table (a `jobs` row for lifecycle, `calculations` for
  results)** — rejected: it doubles the writes and the correlation between two
  tables for a lifecycle of three states, and history would have to join them.
  One row with `status` is simpler and keeps the history query flat.
- **In-memory status in `Backend.Server`** — rejected: it is lost on restart
  and is not visible to the frontend node, which serves the read endpoints.
- **Returning the result synchronously and never storing failures** (the M1
  behavior) — rejected: the asynchronous API accepts before the result exists,
  so the caller needs a durable state to poll.

## References

- [docs/architecture.md](../architecture.md)
- [docs/SPECS.md](../SPECS.md)
- [ADR-0003](ADR-0003-postgresql-history-store.md)
- [ADR-0004](ADR-0004-redis-streams-result-channel.md)
- `apps/backend/lib/backend/calculation.ex`
- `apps/backend/lib/backend/calculations.ex`
- `apps/backend/lib/backend/server.ex`
- `apps/frontend/lib/frontend/api_controller.ex`
- `apps/backend/priv/repo/migrations/20261219010000_add_status_and_error_to_calculations.exs`
