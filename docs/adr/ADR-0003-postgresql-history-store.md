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
- **The schema is a series of Ecto migrations**
  (`apps/backend/priv/repo/migrations/`): `20261219000000_create_calculations.exs`
  creates the `calculations` table with a UUID primary key, `left_operand`,
  `right_operand`, `operator` and `result` as `text` (because the values are
  arbitrary-precision), and a non-null `timestamptz` `inserted_at`;
  `20261219010000_add_status_and_error_to_calculations.exs` adds `status`
  (not null, default `"pending"`), `error` and relaxes `result` to nullable;
  `20261219020000_add_history_index_and_status_constraint.exs` adds the
  descending composite index on `inserted_at DESC, id`
  (`calculations_inserted_at_id_index`) and a check constraint limiting
  `status` to `pending`, `completed` and `failed`.
- **Write before publish:** a result is persisted before it is published to
  Redis Streams (FR-016, [architecture.md](../architecture.md) section 6).

## Consequences

- Positive: history survives restarts because it is read from PostgreSQL, not
  from process memory (FR-017).
- Positive: a unique key per calculation makes retries idempotent: a repeated
  request returns the stored row instead of creating a second one (FR-014,
  [architecture.md](../architecture.md) section 6).
- Positive: standard Ecto tooling applies. The one-shot `migrate` service in
  `podman-compose.yml` runs the backend release image with an `eval`
  entrypoint (`Ecto.Migrator.with_repo/2` and
  `Ecto.Migrator.run(repo, :up, all: true)`) before backend and frontend start
  (`depends_on` with `condition: service_completed_successfully`); a rerun is
  a no-op because Ecto records applied versions in `schema_migrations`
  ([architecture.md](../architecture.md) section 7).
- Limitation: with podman-compose 1.6.0 the `service_completed_successfully`
  condition maps to `podman wait --condition=stopped`, and `podman wait` exits
  0 even when the container failed (it only prints the container's exit code).
  A failed migration therefore does not abort startup: backend and frontend
  start anyway. After `up`, check `podman logs <project>_migrate_1` and the
  exit code if the schema looks stale (`podman-compose.yml` header).
- Negative: PostgreSQL is another service in the compose network, with its own
  container, configuration and credentials
  ([architecture.md](../architecture.md) section 7).
- Negative: storing operands and results as `text` means the database cannot
  compare or aggregate them numerically; any arithmetic comparison happens in
  the application.
- Risks: if PostgreSQL is unavailable, persistence fails and, by the
  write-before-publish rule, so does publishing. The history query ordered by
  `inserted_at DESC, id DESC` is served by `calculations_inserted_at_id_index`
  from the third migration, so it no longer needs a sequential scan as the
  table grows.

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
- `apps/backend/priv/repo/migrations/20261219010000_add_status_and_error_to_calculations.exs`
- `apps/backend/priv/repo/migrations/20261219020000_add_history_index_and_status_constraint.exs`
- `podman-compose.yml`
