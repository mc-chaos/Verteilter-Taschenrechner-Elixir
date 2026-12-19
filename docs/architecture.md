# Architecture — Distributed Calculator

[README](../README.md) → [docs/index.md](index.md) → **architecture.md**

## 1. Overview

The Distributed Calculator is an Elixir umbrella application with six apps:
`frontend`, `backend`, `calc_add`, `calc_sub`, `calc_mul` and `calc_div`
(`apps/`, umbrella version `0.1.0`). In the M1 path implemented so far, the
browser talks to a Phoenix LiveView page in `frontend`; the LiveView calls
`Backend.Server` on the separate `backend` BEAM node over Erlang
distribution. The backend validates the input, dispatches to the matching
`calc_*` module, persists the result in PostgreSQL and publishes it to a
Redis Stream. The BEAM nodes talk to each other over Erlang distribution.

The HTTP/JSON API, the frontend reading the result stream, browser polling
and per-user history are specified but not implemented yet; they are marked
*planned* in this document. ADR-0001 keeps the external contract
REST/JSON outside the cluster and Erlang distribution inside it.

## 2. Context and Goals

- **Business context:** a learning and reference project that shows a small
  distributed system end to end.
- **Technical goals:** clear service boundaries, asynchronous processing,
  idempotent retries, durable history and observability from the start.
- **Quality attributes:** correctness of integer arithmetic, traceability,
  restart safety, simple local deployment.

## 3. System Context (C4 Level 1)

| Actor/System | Description | Relationship |
|--------------|-------------|--------------|
| User | Person in a browser | Uses the web UI, reads results and history |
| Operator | Person running the stack | Checks health and OTel data |
| Distributed Calculator | This system | Calculates, stores and displays results |
| OTel collector | Telemetry sink | Receives OTLP traces, metrics and logs |

```text
User ──HTTPS/HTTP──▶ Distributed Calculator
Operator ──HTTP──▶ Distributed Calculator (health)
Distributed Calculator ──OTLP──▶ OTel collector
```

## 4. Containers and Components (C4 Level 2/3)

| Container/Component | Responsibility | Technology | M1 status |
|---------------------|----------------|------------|-----------|
| frontend | Web UI, REST API, browser polling, XREAD from the stream | Phoenix LiveView, Elixir | Web UI at `/` implemented; REST API, polling and XREAD planned |
| backend | Accept jobs, validate, dispatch, backpressure, persist | Elixir | Implemented |
| calc_add | Add two integers, OTel span | Elixir (umbrella app) | Implemented; runs as its own compose service |
| calc_sub | Subtract two integers | Elixir (umbrella app) | Implemented as a module; no separate compose service |
| calc_mul | Multiply two integers | Elixir (umbrella app) | Implemented as a module; no separate compose service |
| calc_div | Truncating integer division | Elixir (umbrella app) | Implemented as a module; no separate compose service |
| PostgreSQL | Durable store of calculations | PostgreSQL 16 | Implemented; `calculations` table |
| Redis | Result stream between backend and frontend | Redis 7 Streams | Implemented for `XADD`; `XREAD` in the frontend planned |
| otel-collector | Collect and export telemetry | OpenTelemetry Collector Contrib 0.114.0 | Implemented |
| migrate | Apply database migrations once at startup | Ecto migrations | Planned; no compose service, migrations are applied manually |

The frontend and backend are separate BEAM nodes in compose. `calc_add` is a
third application node, but the M1 backend dispatch calls the calc modules
inside its own umbrella node; moving the dispatch behind Erlang distribution
is left for a later milestone (`Backend.Calculator` module doc). Node names
and the shared cookie are configuration, not code; see
[ADR-0001](adr/ADR-0001-rest-frontend-erlang-distribution.md).

### Modules

| App | Module | Responsibility |
|-----|--------|----------------|
| frontend | `Frontend.Application` | Starts `Frontend.PubSub` and `Frontend.Endpoint` |
| frontend | `Frontend.Endpoint` | Phoenix endpoint: LiveView socket `/live`, static vendor assets, session |
| frontend | `Frontend.Router` | Browser pipeline and `live "/"`, `Frontend.CalculatorLive` |
| frontend | `Frontend.CalculatorLive` | Calculator form (two operands, one operator), result and error display |
| frontend | `Frontend.BackendClient` | `:rpc.call/5` to `Backend.Server.calculate/4`, OTel span `frontend.backend_call`, 4500 ms default timeout |
| frontend | `Frontend.Layouts` | HTML layouts |
| backend | `Backend.Application` | Starts `Backend.TaskSupervisor`, `Backend.Server`, and outside tests `Backend.Repo` and the Redix connection |
| backend | `Backend.Server` | GenServer: validation, bounded worker pool, dispatch, persist, publish |
| backend | `Backend.Validation` | Operand/operator validation, zero and division-by-zero rejection |
| backend | `Backend.Calculator` | `dispatch/3` to `CalcAdd`, `CalcSub`, `CalcMul`, `CalcDiv` |
| backend | `Backend.Calculations` | `persist/2` via `Backend.Repo` |
| backend | `Backend.Calculation` | Ecto schema of the `calculations` table |
| backend | `Backend.Repo` | Ecto repository (PostgreSQL) |
| backend | `Backend.Redis` | `XADD calculations:results` via `Backend.RedisConnection` |
| backend | `Backend.Job` | Struct of a validated job (correlation ID, operands, operator, traceparent) |
| backend | `Backend.Telemetry` | OTel helpers: inject/extract the W3C trace context |
| calc_add | `CalcAdd` | `add/2` with an OTel span `calc_add.add` |
| calc_sub | `CalcSub` | `subtract/2` |
| calc_mul | `CalcMul` | `multiply/2` |
| calc_div | `CalcDiv` | `divide/2` (truncates toward zero) |

## 5. Data Model

- **Table:** `calculations`
  (`apps/backend/priv/repo/migrations/20261219000000_create_calculations.exs`).
- **Columns:** `id` (`uuid`, primary key, the correlation ID), `left_operand`
  (`text`, not null), `right_operand` (`text`, not null), `operator` (`text`,
  not null), `result` (`text`, not null), `inserted_at` (`timestamptz`, not
  null).
- **Types:** operands and result are stored as text because they are
  arbitrary-precision integers of up to 100 digits.
- **Uniqueness:** the correlation ID is the primary key, so a repeated ID
  cannot create a second row. There is no separate unique index.
- **Errors:** there is no `error` column in M1. Only successful calculations
  are stored; a validation error is returned to the LiveView and stores
  nothing.
- **Relationships:** one row per accepted calculation; history is a query
  over rows. M11 adds a user reference (see
  [ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md), and
  [ADR-0003](adr/ADR-0003-postgresql-history-store.md) for PostgreSQL as the
  history store).
- **Persistence:** PostgreSQL is the source of truth. Redis Streams only
  carries results to consumers and is not the store.

## 6. Interfaces

| Interface | Type | Description | M1 status |
|-----------|------|-------------|-----------|
| Browser ↔ frontend (LiveView) | HTML/WebSocket | LiveView page `/`, socket `/live`; form submit `phx-submit="calculate"` | Implemented |
| `POST /api/calculate` | HTTP/JSON | Submit an expression; 202 with a UUIDv4 correlation ID, 400 on invalid input | Planned |
| `GET /api/results/:id` | HTTP/JSON | Result for a correlation ID | Planned |
| `GET /api/history` | HTTP/JSON | Last 10 results, newest first, current result excluded | Planned |
| `GET /api/health` | HTTP/JSON | Health of the stack | Planned |
| frontend → backend | Erlang distribution | `:rpc.call/5` on `Backend.Server.calculate/4` with `left`, `right`, `operator`, `traceparent` | Implemented |
| backend ↔ calc_* | In-process call | `Backend.Calculator.dispatch/3` calls the `calc_*` modules in the same umbrella node | Implemented; distribution planned |
| backend → PostgreSQL | TCP/SQL | Persist before publishing | Implemented |
| backend → Redis | RESP | `XADD calculations:results` | Implemented |
| frontend ← Redis | RESP | `XREAD` results | Planned |

Request flow in M1:

```text
Browser ──LiveView form (phx-submit)──▶ Frontend.CalculatorLive
Frontend.CalculatorLive ──Frontend.BackendClient──▶ :rpc.call/5
frontend node ──Erlang distribution──▶ Backend.Server.calculate/4 (backend node)
Backend.Server ──Backend.Validation.validate/3──▶ {:ok, operands} | {:error, message}
Backend.Server worker ──Backend.Calculator.dispatch/3──▶ CalcAdd | CalcSub | CalcMul | CalcDiv
Backend.Server worker ──Backend.Calculations.persist/2──▶ PostgreSQL   (commit first)
Backend.Server worker ──Backend.Redis.publish/2──▶ Redis Stream calculations:results
Backend.Server ──{:ok, %{id, result}} | {:error, message}──▶ LiveView
```

Because `:rpc.call/5` returns synchronously, the M1 LiveView shows the result
or the error without polling. The planned flow adds browser polling
(`GET /api/results/:id`, every 500 ms, 5 s timeout) and `XREAD` for the HTTP
API.

**Bounded worker pool:** `Backend.Server` runs at most 2 jobs at the same
time (`@max_workers 2`) and keeps up to 128 jobs waiting; a job beyond that
is answered with `{:error, "backend is busy, try again later"}`. The
specification targets 16 workers and 128 pending jobs (SPECS NFR-001/NFR-002);
M1 runs 2 workers.

**Validation:** an operand must be an integer with at most 100 digits and must
not be zero; the operator must be one of `+`, `-`, `*`, `/`; a zero divisor is
rejected. Rejections carry a message naming the field.

## 7. Deployment and Operations

The M1 runtime topology is defined by `podman-compose.yml`:

| Service | Image | Networks | Notes |
|---------|-------|----------|-------|
| `frontend` | `localhost/vt-elixir-frontend:0.1.0` (built) | `edge_net`, `app_net` | Only published port `127.0.0.1:${WEBUI_PORT:-8090}:4000`; hostname `frontend`; `RELEASE_NODE=frontend@frontend` |
| `backend` | `localhost/vt-elixir-backend:0.1.0` (built) | `core_net`, `app_net` | Hostname `backend`; `RELEASE_NODE=backend@backend`; waits for healthy `db` and `mq` |
| `calc_add` | `localhost/vt-elixir-calc-add:0.1.0` (built) | `app_net` | Hostname `calc-add`; `RELEASE_NODE=calc_add@calc-add` |
| `db` | `postgres:16-alpine` | `core_net` | Volume `pgdata` |
| `mq` | `redis:7-alpine` | `core_net` | Persistence off (`--save "" --appendonly no`) |
| `otel-collector` | `opentelemetry-collector-contrib:0.114.0` | `app_net`, `core_net` | Config `config/otel-collector.yaml` |

- **Networks:** `edge_net` is a host-facing bridge; `core_net` and `app_net`
  are internal. The frontend never sees the database or the queue.
- **Distribution:** all application nodes share `RELEASE_COOKIE` and use
  short names (`RELEASE_DISTRIBUTION=sname`) resolved by compose DNS; the
  frontend targets the backend via `BACKEND_NODE`, which equals the backend's
  own `RELEASE_NODE`.
- **Configuration:** database, Redis, port, node names and OTLP endpoint come
  from the environment (`podman-compose` reads `.env`); the repository only
  carries placeholders in `config/env-template`. Defaults are in
  `config/runtime.exs`.
- **Startup:** there is no `migrate` service in M1. The database starts empty
  and migrations are applied once against the running backend container
  (`Ecto.Migrator`, command in the compose header).
- **Hardening:** pinned image tags, read-only root filesystem, `/tmp` as
  tmpfs, `cap_drop: [ALL]` where the image allows it, `no-new-privileges`.
- **Observability:** see [observability.md](observability.md). OTel/OTLP is
  used from the start; the exporter uses gRPC to `otel-collector:4317`
  (`http://localhost:4317` locally). Service names are `frontend`, `backend`,
  `calc_add`. Logs carry the correlation ID and the trace ID where a span
  exists.

## 8. Cross-Cutting Concerns

- **Security:** no public exposure; secrets only in the local configuration,
  never in the repository. The Erlang distribution cookie is a secret. No
  authentication before M11. See [threat-model.md](threat-model.md) and
  [security.md](security.md).
- **Error handling:** invalid input is rejected by `Backend.Validation`
  before any job exists; the LiveView shows the message (HTTP 400 is planned
  with the API). A full queue returns an error message (HTTP 503 planned). A
  persistence error is returned as `{:error, message}`; the M1 schema stores
  no error rows.
- **Trace propagation:** `Frontend.BackendClient` starts a span, injects the
  W3C trace context and passes it as the `traceparent` RPC argument;
  `Backend.Telemetry` extracts it in the worker process and the `calc_*`
  spans become children. The correlation ID is a UUIDv4 created in
  `Backend.Server` when a job is accepted; it is attached to Logger metadata,
  stored in the database row and carried in the stream entry.
- **Configuration:** node names, ports, database and Redis URLs, cookie and
  OTLP endpoint come from the environment.

## 9. Architecture Decisions

- [ADR-0001: REST/JSON at the edge, Erlang distribution inside](adr/ADR-0001-rest-frontend-erlang-distribution.md)
- [ADR-0002: Authentication at M11 with Rauthy](adr/ADR-0002-auth-at-m11-rauthy.md)
- [ADR-0003: PostgreSQL as history store](adr/ADR-0003-postgresql-history-store.md)
- Index: [docs/adr/README.md](adr/README.md)

## 10. Open Questions

- [x] How the calc nodes are named and discovered in the compose network:
      compose DNS with explicit hostnames and short names
      (`RELEASE_NODE=<name>@<hostname>`, section 7).
- [ ] When the calc dispatch moves from in-process calls to Erlang
      distribution (`Backend.Calculator` module doc names it as a later
      milestone).
- [ ] When the HTTP/JSON API, frontend `XREAD` and browser polling replace
      the synchronous LiveView path.

## 11. References

- [docs/index.md](index.md) — documentation index
- [docs/PROJECT.md](PROJECT.md) — project overview
- [docs/adr/README.md](adr/README.md) — architecture decisions
- [docs/SPECS.md](SPECS.md) — specification
