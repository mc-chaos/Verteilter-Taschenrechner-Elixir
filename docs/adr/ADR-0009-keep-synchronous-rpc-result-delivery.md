# ADR-0009: Keep the synchronous RPC result delivery

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-53`

## Status

`accepted`

## Context

The LiveView sends a calculation to the backend over Erlang distribution and
renders the result from the synchronous RPC reply
([ADR-0008](ADR-0008-frontend-reads-postgresql-via-backend.md)). The HTTP API
reads a single result and the history from PostgreSQL through the backend as
well. The Redis result stream has no consumer
([ADR-0007](ADR-0007-consume-redis-stream-later.md)).

[SPECS.md](../SPECS.md) section 10 left one question open: whether the web UI
keeps the synchronous answer or switches to browser polling of
`GET /api/results/:id` backed by a Redis `XREAD` consumer. The human decided on
2026-12-19 (E1) to keep the synchronous RPC answer.

## Decision

- **The web UI keeps the synchronous RPC reply for result delivery.** The
  LiveView renders the result that `Backend.Server.calculate/4` returns; no
  polling loop and no `XREAD` consumer are added for it.
- **No browser polling and no Redis consumer are introduced** for the UI
  result path. The HTTP result and history endpoints keep reading PostgreSQL
  through the backend.

## Consequences

- Positive: the simplest path. One request, one answer, no polling interval,
  no consumer loop to supervise, and no extra state for a last-read position.
- Positive: the UI shows the result as soon as the calculation is done, with no
  polling delay.
- Negative: a slow calculation ties the request. The LiveView process waits
  for the RPC answer, and a long-running job keeps the browser request open.
- Risks: if latency becomes a problem, the polling or stream-consumer variant
  has to be revisited. The stream stays available for that
  ([ADR-0007](ADR-0007-consume-redis-stream-later.md)).

## Alternatives

- **Browser polling of `GET /api/results/:id`** — rejected: it adds a polling
  loop, an interval and extra requests for no current benefit.
- **Redis `XREAD` consumer feeding the UI** — rejected: it needs a consumer
  with position tracking ([ADR-0007](ADR-0007-consume-redis-stream-later.md))
  while the synchronous answer already delivers the result.

## References

- [docs/SPECS.md](../SPECS.md) section 10
- [ADR-0004](ADR-0004-redis-streams-result-channel.md)
- [ADR-0007](ADR-0007-consume-redis-stream-later.md)
- [ADR-0008](ADR-0008-frontend-reads-postgresql-via-backend.md)
- `apps/frontend/lib/frontend/live/calculator_live.ex`
- `apps/frontend/lib/frontend/backend_client.ex`
