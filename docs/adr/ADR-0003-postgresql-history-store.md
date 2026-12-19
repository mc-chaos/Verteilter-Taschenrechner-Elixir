# ADR-0003: PostgreSQL as history store

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-12`

## Status

`accepted`

## Context

The calculator keeps a history of accepted calculations, and that history must
survive a restart (FR-017 in [SPECS.md](../SPECS.md)). Results also travel to
the frontend through Redis Streams, so the project needs a clear answer to one
question: which component owns the data, and which one only transports it?

The data itself is unusual for a relational column: operands and results are
arbitrary-precision integers with up to 100 digits, which no fixed-width SQL
integer type holds. The backend is an Ecto application, so the store should be
reachable through a standard Ecto adapter.

## Decision

- **PostgreSQL is the durable store and the source of truth** for
  calculations; history is a query over the `calculations` table, ordered by
  timestamp descending and limited to 10 rows
  ([architecture.md](../architecture.md) sections 4 and 5).
- **Redis Streams only carries results** from backend to frontend and is not
  the store ([architecture.md](../architecture.md) section 5).
- **Access goes through Ecto** with `Ecto.Adapters.Postgres`
  (`apps/backend/lib/backend/repo.ex`), using `ecto_sql ~> 3.15` and
  `postgrex ~> 0.23.1` (`apps/backend/mix.exs`).
- **The schema is an Ecto migration**
  (`apps/backend/priv/repo/migrations/20261219000000_create_calculations.exs`):
  a `calculations` table with a UUID primary key, `left_operand`,
  `right_operand`, `operator` and `result` as `text` (because the values are
  arbitrary-precision), and a non-null `timestamptz` `inserted_at`.
- **Write before publish:** a result is persisted before it is published to
  Redis Streams (FR-016, [architecture.md](../architecture.md) section 6).

## Consequences

- Positive: history survives restarts because it is read from PostgreSQL, not
  from process memory (FR-017).
- Positive: a unique key per calculation makes retries idempotent: a repeated
  request returns the stored row instead of creating a second one (FR-014,
  [architecture.md](../architecture.md) section 6).
- Positive: standard Ecto tooling applies. Migrations run once at startup via
  the `migrate` container before frontend and backend start
  ([architecture.md](../architecture.md) section 7).
- Negative: PostgreSQL is another service in the compose network, with its own
  container, configuration and credentials
  ([architecture.md](../architecture.md) section 7).
- Negative: storing operands and results as `text` means the database cannot
  compare or aggregate them numerically; any arithmetic comparison happens in
  the application.
- Risks: if PostgreSQL is unavailable, persistence fails and, by the
  write-before-publish rule, so does publishing. The initial migration defines
  only the primary key, so the history query ordered by `inserted_at` will
  need an index once the table grows.

## Alternatives

- **In-memory store (ETS or GenServer state)** — rejected: it loses history on
  restart, which FR-017 forbids.
- **File-based store (log or JSON files)** — rejected: it gives up
  transactional writes, the unique-key guarantee for idempotent retries and
  query support, all of which the history flow needs.
- **Embedded SQL database (SQLite, DETS or Mnesia)** — rejected:
  [SPECS.md](../SPECS.md) section 8 fixes PostgreSQL as the durable store, and
  the deployment already runs it in the compose network.
- **Redis Streams as the store** — rejected: the stream is the result
  channel, and [architecture.md](../architecture.md) section 5 explicitly
  separates transport from persistence.

## References

- [docs/architecture.md](../architecture.md)
- [docs/SPECS.md](../SPECS.md)
- [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md)
- [ADR-0002](ADR-0002-auth-at-m11-rauthy.md)
- `apps/backend/lib/backend/repo.ex`
- `apps/backend/priv/repo/migrations/20261219000000_create_calculations.exs`
