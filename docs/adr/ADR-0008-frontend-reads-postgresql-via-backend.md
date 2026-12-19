# ADR-0008: Results and history are read from PostgreSQL through the backend

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-51.4`

## Status

`accepted`

## Context

The frontend serves both the LiveView page and the HTTP/JSON API. A browser
wants a single result (`GET /api/results/:id`) and the recent history
(`GET /api/history`). The data lives in the backend's PostgreSQL store, while
Redis only carries completed results as an ephemeral, trimmed stream
([ADR-0003](ADR-0003-postgresql-history-store.md),
[ADR-0004](ADR-0004-redis-streams-result-channel.md)). Frontend and backend are
separate BEAM nodes, so the frontend has a choice: read the stream, open its
own database connection, or ask the backend.

The stream cannot answer either request well. It is trimmed, so an older row
may be gone; it is ordered by publication, not queryable by correlation ID or
by "newest ten rows"; and it holds no pending or failed jobs
([ADR-0006](ADR-0006-calculation-status-and-errors.md)).

## Decision

- **The frontend reads results and history from PostgreSQL through the
  backend.** `Frontend.ApiController` calls `Frontend.BackendClient.result/1`
  and `history/1`, which use `:rpc.call/5` on `Backend.Calculations.get/1` and
  `history/1` over Erlang distribution (`backend_client.ex:114-140`).
- **The backend owns the database access.** `Backend.Calculations` queries the
  `calculations` table through `Backend.Repo` (`calculations.ex:51-84`); the
  history query is newest first and limited to 10 rows, served by
  `calculations_inserted_at_id_index`.
- **The frontend never connects to Redis or PostgreSQL directly**
  (`api_controller.ex:5-6`).
- **The LiveView keeps the synchronous RPC answer.** The web UI renders no
  history list; history is the API query (`test/e2e/README.md` section "Note on
  the history", `SPECS.md` US-002).

## Consequences

- Positive: one source of truth. History survives restarts and stream
  trimming, and failed or pending jobs are visible because they are rows.
- Positive: the frontend needs no database or queue credentials, which matches
  the compose network split in [ADR-0005](ADR-0005-otel-otlp-and-compose-topology.md).
- Negative: every read is an extra RPC hop through the backend; the backend
  must be reachable for the API to answer.
- Negative: if the backend is down, the result and history endpoints answer
  503 instead of reading a local copy.
- Risks: the read path and the stream duplicate the result data. While no
  consumer reads the stream ([ADR-0007](ADR-0007-consume-redis-stream-later.md)),
  the stream is unused for reads.

## Alternatives

- **Frontend reads the Redis stream with `XREAD`** — rejected as the read path:
  the stream is ephemeral, trimmed and not queryable as history.
- **Frontend connects to PostgreSQL directly** — rejected: it duplicates Ecto
  access and breaks the service boundary; the frontend would need database
  credentials.
- **Browser polls `GET /api/results/:id` and the UI switches from the
  synchronous answer to polling** — not decided here. It remains an open
  question in [SPECS.md](../SPECS.md) section 10.

## References

- [docs/architecture.md](../architecture.md) section 6
- [docs/SPECS.md](../SPECS.md) sections 4, 7 and 10
- [ADR-0003](ADR-0003-postgresql-history-store.md)
- [ADR-0004](ADR-0004-redis-streams-result-channel.md)
- [ADR-0006](ADR-0006-calculation-status-and-errors.md)
- `apps/frontend/lib/frontend/api_controller.ex`
- `apps/frontend/lib/frontend/backend_client.ex`
- `apps/backend/lib/backend/calculations.ex`
