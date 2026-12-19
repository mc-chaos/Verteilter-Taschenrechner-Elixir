# ADR-0007: Consume the Redis result stream later

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-51.4`

## Status

`accepted`

## Context

[ADR-0004](ADR-0004-redis-streams-result-channel.md) made Redis Streams the
result channel from backend to frontend. `Backend.Redis` appends every
completed result to `calculations:results` with `XADD ... MAXLEN ~ 10000`
after the PostgreSQL row is committed (`redis.ex:15-16,43-51`), and the stream
is trimmed approximately to 10,000 entries.

No consumer reads the stream. The frontend serves results and history from
PostgreSQL through the backend instead
([ADR-0008](ADR-0008-frontend-reads-postgresql-via-backend.md)), so the stream
is currently a bounded transport with a producer and no reader. Two questions
were left: whether to add a `XREAD` consumer now, and how such a consumer would
track its position (last-read entry ID or a consumer group). The missing
consumer is visible as *planned* in
[architecture.md](../architecture.md) sections 5 and 6; the position handling
is not settled anywhere.

## Decision

- **Keep the stream as bounded transport with `MAXLEN` retention.** Trimming
  is acceptable because every entry already has a committed PostgreSQL row;
  it only discards results that were never consumed.
- **Do not add a `XREAD` consumer in this step.** The result and history read
  path stays the backend RPC read from PostgreSQL.
- **A future consumer tracks a last-read entry ID; no consumer group.** The
  human decided this on 2026-12-19 (E2, `TASK-54`). A consumer resumes from the
  last processed entry ID it stored and does not use `XGROUP`/`XREADGROUP` or
  `XACK`.
- **Keep the publish traced:** the `backend.redis.publish` span with
  `db.system = "redis"` and `correlation.id` stays unchanged.

## Consequences

- Positive: no consumer loop has to be operated and supervised while the
  durable read path already answers every request.
- Positive: the stream keeps its decoupling property. Adding a consumer later
  needs no change to the producer.
- Negative: the stream has no reader, so its entries age out unconsumed; the
  channel currently delivers nothing.
- Risks: when a consumer is added, a naive `XREAD` from `0` would replay the
  retained entries. A last-read-ID consumer must therefore start from a stored
  position and define whether a restarted consumer replays or resumes.
- Risks: a last-read-ID has no acknowledgement. An entry that was read but not
  processed is lost unless the consumer stores its position only after
  processing; a consumer group would track pending entries instead.
- Risks: the producer's failure handling stays best effort. A failed publish is
  logged and the calculation is still returned from PostgreSQL
  ([ADR-0004](ADR-0004-redis-streams-result-channel.md)).

## Alternatives

- **`XREAD` with a stored last-read ID now** — deferred: there is no consumer
  requirement yet, and the read path is already served by PostgreSQL.
- **Consumer group (`XGROUP`/`XREADGROUP` with `XACK`)** — rejected for a
  future consumer (E2, `TASK-54`): it adds acknowledgement and pending-entry
  handling that no current feature needs; a last-read entry ID is enough.
- **Remove the stream and the publish entirely** — rejected: ADR-0004 records
  it as the result channel, and removing it would discard the decoupling that
  a later asynchronous consumer can use.

## References

- [docs/architecture.md](../architecture.md) sections 5 and 6
- [docs/SPECS.md](../SPECS.md) FR-016
- [ADR-0004](ADR-0004-redis-streams-result-channel.md)
- [ADR-0006](ADR-0006-calculation-status-and-errors.md)
- [ADR-0008](ADR-0008-frontend-reads-postgresql-via-backend.md)
- `apps/backend/lib/backend/redis.ex`
- `CHANGELOG.md` (M6 entry: stream retention, no `XREAD` consumer)
