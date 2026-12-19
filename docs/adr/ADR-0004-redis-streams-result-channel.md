# ADR-0004: Redis Streams as the result channel

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-13`

## Status

`accepted`

## Context

The backend accepts a job, dispatches it to the operation nodes, persists the
result in PostgreSQL and must then get that result to the frontend, which the
browser polls for it ([architecture.md](../architecture.md) section 6). The
store and the transport are already separated: PostgreSQL is the source of
truth and Redis Streams only carries results ([architecture.md](../architecture.md)
section 5, [ADR-0003](ADR-0003-postgresql-history-store.md)).

Two requirements shape the channel:

- **Durable ordering (FR-016):** a result is persisted to PostgreSQL before it
  is published ([docs/SPECS.md](../SPECS.md)).
- **Asynchronous processing and idempotent retries** are stated technical
  goals ([architecture.md](../architecture.md) section 2). The channel must not
  block the backend on a slow or absent reader, and a retried job must not
  create a second history row ([architecture.md](../architecture.md) section 6).

Redis is already part of the deployment ([architecture.md](../architecture.md)
section 7), so the question is which Redis mechanism to use as the channel.

## Decision

- **Redis Streams is the result channel** from backend to frontend; it is not
  the store ([architecture.md](../architecture.md) section 5).
- **One stream, named `calculations:results`**
  (`apps/backend/lib/backend/redis.ex`).
- **The backend appends with `XADD`** and an automatic entry ID (`*`). Each
  entry carries `correlation_id`, `left_operand`, `right_operand`, `operator`
  and `result` as fields (`apps/backend/lib/backend/redis.ex`).
- **Publish after commit:** `Backend.Server` calls the publisher only after the
  row is committed to PostgreSQL (FR-016,
  `apps/backend/lib/backend/redis.ex` moduledoc).
- **Access goes through Redix.** The connection is registered as
  `Backend.RedisConnection`, started in the backend supervision tree, and
  configured from `config :backend, :redis` with host and port from
  `REDIS_HOST` and `REDIS_PORT` (`apps/backend/lib/backend/application.ex`,
  `config/runtime.exs`).
- **The frontend is planned to read the stream with `XREAD`** and serve the
  result to the browser through `GET /api/results/:id`, which the browser polls
  every 500 ms with a 5 s timeout ([architecture.md](../architecture.md)
  section 6). The reader is not implemented yet; the frontend currently reads
  PostgreSQL through the backend instead.
- **Redis holds no durable state:** persistence is off (`--save ""`,
  `--appendonly no`) and there is no authentication
  (`podman-compose.yml`, `config/runtime.exs`). PostgreSQL is the durable
  store and the stream is ephemeral transport, so losing the queue on restart
  loses no record; the service is reachable only on `core_net`, an internal
  compose network without a published port, so it needs no credentials.
- **The publish is traced:** it runs in an OpenTelemetry span
  `backend.redis.publish` with the attributes `db.system = "redis"` and
  `correlation.id` (`apps/backend/lib/backend/redis.ex`).

## Consequences

- Positive: producer and consumer are decoupled. The backend appends an entry
  and moves on; it does not wait for the frontend or the browser.
- Positive: a stream keeps its entries, so a reader can fetch them by ID range
  instead of losing everything it missed while disconnected. The integration
  test relies on this and reads the stream with `XRANGE`
  (`apps/frontend/test/frontend/calculator_live_test.exs`).
- Positive: the `correlation_id` field ties each entry to its PostgreSQL row and
  to the OTel trace, which supports the trace-propagation goal
  ([architecture.md](../architecture.md) section 8).
- Positive: Redis is a single small service that the deployment already runs;
  no additional broker is needed ([architecture.md](../architecture.md)
  section 7).
- Negative: Redis is another service in the compose network, with its own
  container, configuration and credentials
  ([architecture.md](../architecture.md) section 7).
- Negative: the publisher trims the stream with an approximate `MAXLEN` of
  10,000 entries (`XADD ... MAXLEN ~ 10000`,
  `apps/backend/lib/backend/redis.ex`), so old entries are dropped once the
  stream grows past that. This is acceptable because the stream is transport,
  not storage: every entry corresponds to a row already committed in
  PostgreSQL, and trimming only discards results that were never consumed.
- Negative: the stream is transport, not storage. A delivered entry is not the
  durable record; history and single-result lookups come from PostgreSQL
  ([ADR-0003](ADR-0003-postgresql-history-store.md)).
- Risks: if Redis is unavailable, publishing fails after the commit. The result
  is already durable in PostgreSQL, but the frontend does not receive it
  through the channel. `Backend.Server` only logs the `Redix` error as a
  warning and still returns the result
  (`apps/backend/lib/backend/server.ex`); there is no retry or fallback for
  the stream entry.
- Risks: the frontend reader is described in
  [architecture.md](../architecture.md) section 6 but is not yet implemented in
  `apps/frontend/lib`; the integration test reads the stream directly. Entry
  offset handling (last-read ID, consumer group) is therefore still a design
  detail, not settled code.

## Alternatives

- **PostgreSQL polling (frontend queries `calculations` for new rows, or
  `LISTEN`/`NOTIFY`)** — rejected: it couples the transport to the store, adds
  read load to the database and contradicts the separation in
  [architecture.md](../architecture.md) section 5. Redis is already deployed,
  so a second transport in the database buys nothing.
- **RabbitMQ or another message broker** — rejected: it is a heavier service to
  operate than Redis for one small result channel, and
  [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md) already records the
  decision against a broker between frontend and backend because Redis Streams
  covers the result channel.
- **Plain Redis pub/sub** — rejected: pub/sub does not retain messages, so a
  frontend that is disconnected at publish time misses the result entirely. A
  stream keeps entries that a reader can fetch later, which is what the
  `XRANGE`-based test exercises.
- **In-memory broadcast inside one BEAM node (ETS or `Phoenix.PubSub`)** —
  rejected: frontend and backend are separate BEAM nodes
  ([architecture.md](../architecture.md) section 4), so a node-local buffer
  cannot carry results across the boundary.

## References

- [docs/architecture.md](../architecture.md)
- [docs/SPECS.md](../SPECS.md)
- [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md)
- [ADR-0003](ADR-0003-postgresql-history-store.md)
- `apps/backend/lib/backend/redis.ex`
- `apps/backend/lib/backend/application.ex`
- `config/runtime.exs`
- `apps/frontend/test/frontend/calculator_live_test.exs`
