# Architecture — Distributed Calculator

[README](../README.md) → [docs/index.md](index.md) → **architecture.md**

## 1. Overview

The Distributed Calculator is an Elixir umbrella application with seven apps:
`calc_proto`, `calc_add`, `calc_sub`, `calc_mul`, `calc_div`, `backend` and
`frontend` (`apps/`, umbrella version `0.2.0`). This tree is the M13 Restart
v2 rebuild. The browser talks to `frontend`, which serves both a Phoenix
LiveView page and an HTTP/JSON API; the nginx `webui` sidecar terminates TLS
and is the only host-published service. Both the page and the API call the
`backend` service over gRPC, using the shared contract in `calc_proto`: the
`calculator.v1.Backend` service (`Calculate`, `Validate`, `GetResult`,
`History`) on port 50051. The backend validates the input, writes a row with
status `"pending"` to PostgreSQL, dispatches the job to the `calc_*` service
for the operator over gRPC (`calculator.v1.Calculator`, ports 50052-50055),
stores the result (`"completed"`) or the error (`"failed"`) on that row, and
publishes a completed result to a Redis Stream. The frontend reads single
results and the history from the backend's PostgreSQL store over the same gRPC
backend service; it never talks to PostgreSQL or Redis directly.

Still planned: browser polling of `GET /api/results/:id` and the frontend
reading the result stream with `XREAD`. Those are marked *planned* in this
document. The bilingual UI is implemented: an EN/DE toggle via `?lang`,
English by default (`Frontend.Locale`; covered by the frontend ExUnit tests in
`apps/frontend/test/frontend/`). M11 adds Rauthy authentication and per-user
history (section 6).
ADR-0001 keeps the external contract REST/JSON at the browser boundary;
[ADR-0011](adr/ADR-0011-grpc-replaces-erlang-distribution.md) replaced the
Erlang distribution with gRPC for the service-to-service calls.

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

| Container/Component | Responsibility | Technology | Status |
|---------------------|----------------|------------|-----------|
| frontend | Web UI, REST API, reads results and history from the backend's PostgreSQL store | Phoenix LiveView, Elixir | Web UI at `/` and the four API routes implemented; browser polling and `XREAD` planned |
| backend | Accept jobs, validate, dispatch, backpressure, persist status and result | Elixir | Implemented |
| calc_proto | Shared gRPC contract and operand validation | Elixir (umbrella library app) | Implemented |
| calc_add | Add two integers | Elixir (umbrella app) | Implemented; runs as its own compose service |
| calc_sub | Subtract two integers | Elixir (umbrella app) | Implemented; runs as its own compose service |
| calc_mul | Multiply two integers | Elixir (umbrella app) | Implemented; runs as its own compose service |
| calc_div | Truncating integer division | Elixir (umbrella app) | Implemented; runs as its own compose service |
| PostgreSQL | Durable store of calculations | PostgreSQL 16.6 | Implemented; `calculations` table with status, error and owner |
| Redis | Result stream between backend and consumers | Redis 7.4 Streams | Implemented for `XADD`; `XREAD` in the frontend planned |
| otel-collector | Collect and export telemetry | OpenTelemetry Collector Contrib 0.114.0 | Implemented; debug exporter |
| migrate | Apply database migrations once at startup | Ecto migrations | Implemented as a one-shot compose service; backend and frontend wait for it |
| rauthy | OIDC identity provider: login, roles, clients | Rauthy 0.38.4, PostgreSQL store | Implemented (M11); internal only, reached by the frontend |
| rauthy-init | Create Rauthy's database role/database and render the first-boot bootstrap JSON | `postgres:16.6-alpine`, `scripts/rauthy-bootstrap.sh` | Implemented (M11) as a one-shot compose service |
| webui | TLS terminator and reverse proxy for the frontend | nginx-unprivileged 1.27.5 with step-cli | Implemented; only host-published service |
| step-ca | Internal certificate authority for the webui leaf | smallstep/step-ca 0.28.1 | Implemented; PKI created by `scripts/step-ca-init.sh` |

The frontend and backend run as separate compose services. The four
`calc_*` applications also run as their own compose services, and the backend
reaches them over gRPC: `Backend.Calculator` reads the target per operator
from `CALC_ADD_HOST`/`CALC_ADD_GRPC_PORT`, `CALC_SUB_HOST`/`CALC_SUB_GRPC_PORT`,
`CALC_MUL_HOST`/`CALC_MUL_GRPC_PORT` and `CALC_DIV_HOST`/`CALC_DIV_GRPC_PORT`
(default ports 50052-50055); without a configured host it serves the call
locally, which keeps single-node tests working. The shared contract is
`calc_proto` (`apps/calc_proto/priv/proto/calculator/v1/calculator.proto`),
which defines the `calculator.v1.Calculator` and `calculator.v1.Backend`
services. The frontend targets the backend on
`BACKEND_GRPC_HOST`/`BACKEND_GRPC_PORT` (port 50051). Hosts and ports are
configuration, not code; see
[ADR-0011](adr/ADR-0011-grpc-replaces-erlang-distribution.md).

### Modules

| App | Module | Responsibility |
|-----|--------|----------------|
| frontend | `Frontend.Application` | Starts `Frontend.PubSub` and `Frontend.Endpoint`, runs `Frontend.Telemetry.setup/0` |
| frontend | `Frontend.Endpoint` | Phoenix endpoint: LiveView socket `/live`, vendor assets, signed session cookie options and origin check |
| frontend | `Frontend.Session` | Plug that initializes `Plug.Session` with `Frontend.Endpoint.session_options/0` |
| frontend | `Frontend.Router` | Browser pipeline (locale, trace, CSRF), public API pipeline and protected API/LiveView routes |
| frontend | `Frontend.ApiController` | JSON API: 202/400/404/503 for calculations, results, history and health |
| frontend | `Frontend.CalculatorLive` | Calculator form (two operands, one operator), result and error display, synchronous gRPC call |
| frontend | `Frontend.BackendClient` | gRPC stub of `calculator.v1.Backend` (`Calculate`, `Validate`, `GetResult`, `History`); OTel span `frontend.backend_call`, 4500 ms default timeout; correlation ID in `x-correlation-id` metadata, trace context in `traceparent` |
| frontend | `Frontend.Layouts` | HTML layouts with locale switch, CSRF token and `<meta name="trace-id">` |
| frontend | `Frontend.Locale` | Resolves `?lang=en` or `?lang=de`, session locale, default English; sets the Gettext locale |
| frontend | `Frontend.Gettext` | Gettext backend and translations for English and German |
| frontend | `Frontend.Trace` | Per-request `frontend.request` span, trace ID in session, W3C `traceparent` helper |
| frontend | `Frontend.Telemetry` | Best-effort OTel exporter setup and Phoenix instrumentation |
| frontend | `Frontend.UUID` | UUIDv4 helper |
| frontend | `Frontend.ErrorView` | Error views for the endpoint |
| frontend | `Frontend.AuthController` | `/auth/login`, `/auth/callback`, `/auth/logout`; OIDC code flow with state and PKCE (S256), stores `subject`, `roles` and the ID token in the session |
| frontend | `Frontend.AuthGuard` | Server-side guards: 401/403 plugs and the LiveView `on_mount` redirect to `/auth/login` |
| frontend | `Frontend.Oidc` | OIDC client configuration: issuer, client ID and secret, exact redirect URI, token exchange, ID-token verification, end-session URI |
| backend | `Backend.Application` | Starts `Backend.TaskSupervisor`, `Backend.Server`, the gRPC server on `BACKEND_GRPC_PORT`, and outside tests `Backend.Repo` and `Backend.RedisConnection` |
| backend | `Backend.Server` | GenServer: validation, bounded worker pool, dispatch, persist status, publish |
| backend | `Backend.Validation` | Operand/operator validation, zero and division-by-zero rejection |
| backend | `Backend.Calculator` | `dispatch/3` to the `calc_*` gRPC service for the operator (`CALC_*_HOST`/`CALC_*_GRPC_PORT`), local fallback |
| backend | `Backend.Grpc.BackendServer` | gRPC server of `calculator.v1.Backend` on port 50051; delegates to `Backend.Server`, `Backend.Validation` and `Backend.Calculations` |
| backend | `Backend.Calculations` | `accept/1`, `complete/2`, `fail/2`, `get/1` and `history/1` via `Backend.Repo` |
| backend | `Backend.Calculation` | Ecto schema of the `calculations` table with `status`, `error` and `user_id` |
| backend | `Backend.Repo` | Ecto repository (PostgreSQL) |
| backend | `Backend.Redis` | `XADD calculations:results` via `Backend.RedisConnection` |
| backend | `Backend.RedisConnection` | Redix connection (`REDIS_HOST`/`REDIS_PORT`) |
| backend | `Backend.Job` | Struct of a validated job (correlation ID, operands, operator, user ID, traceparent) |
| backend | `Backend.Telemetry` | W3C trace context and correlation-ID metadata helpers |
| calc_add | `CalcAdd` | `add/2` |
| calc_sub | `CalcSub` | `subtract/2` |
| calc_mul | `CalcMul` | `multiply/2` |
| calc_div | `CalcDiv` | `divide/2` (truncates toward zero) |
| calc_add | `CalcAdd.Grpc.CalculatorServer` | gRPC server of `calculator.v1.Calculator` on `CALC_ADD_GRPC_PORT` (50052); `calc_sub`, `calc_mul` and `calc_div` have the same server on 50053-50055 |
| calc_proto | `CalcProto.Validation` | `parse_operand/2`, `parse_operands/2`: integer parsing, 100-digit limit and zero rejection |
| calc_proto | `Calculator.V1.*` | Shared `calculator.proto` contract and the generated protobuf/gRPC modules |

## 5. Data Model

- **Table:** `calculations`
  (`apps/backend/priv/repo/migrations/20261219000000_create_calculations.exs`
  plus `20261219010000_add_status_and_error_to_calculations.exs` and
  `20261219020000_add_history_index_and_status_constraint.exs`).
- **Columns:** `id` (`uuid`, primary key, the correlation ID), `left_operand`
  (`text`, not null), `right_operand` (`text`, not null), `operator` (`text`,
  not null), `result` (`text`, nullable), `status` (`text`, not null, default
  `"pending"`), `error` (`text`, nullable), `user_id` (`text`, not null),
  `inserted_at` (`timestamptz`, not null).
- **Types:** operands and result are stored as text because they are
  arbitrary-precision integers of up to 100 digits.
- **Uniqueness:** the correlation ID is the primary key, so a repeated ID
  cannot create a second row. There is no separate unique index.
- **Index and constraint:** `calculations_inserted_at_id_index` is a
  descending composite index on `inserted_at DESC, id` that serves the history
  query; a check constraint limits `status` to `pending`, `completed` and
  `failed` (`20261219020000_add_history_index_and_status_constraint.exs`).
- **Status model:** a row is inserted when a job is accepted, with
  `status = "pending"` and no result. The worker marks it `"completed"` with
  the result, or `"failed"` with the error message. The changeset allows only
  these three values and requires a result for `"completed"` and an error for
  `"failed"` (`Backend.Calculation`). `result` is therefore nullable: the
  original migration declared it `NOT NULL`, the second migration relaxes it.
  See [ADR-0006](adr/ADR-0006-calculation-status-and-errors.md).
- **Errors:** a validation error is rejected before a job exists and stores
  nothing. A failure after acceptance (unreachable calc node, persist or
  publish error) stays in the table as a `"failed"` row with its message.
- **Owner (M11):** `user_id` (`text`, not null) holds the verified OIDC `sub`
  claim of the session that created the row; there is no `users` table, so it
  has no foreign key. The column is added in
  `20261219020000_add_history_index_and_status_constraint.exs` (`NOT NULL
  DEFAULT ''`, then the default is dropped) together with
  `calculations_user_id_inserted_at_id_index`, which serves the per-user
  history query
  ([PDR-0004](pdr/PDR-0004-m11-data-policy-and-test-user.md),
  [ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md);
  [ADR-0003](adr/ADR-0003-postgresql-history-store.md) for PostgreSQL as the
  history store).
- **Persistence:** PostgreSQL is the source of truth. Redis Streams only
  carries results to consumers and is not the store. The stream
  `calculations:results` is bounded: `Backend.Redis` appends with
  `XADD ... MAXLEN ~ 10000` (`@max_length 10_000`), an approximate trim, so
  old entries are dropped once it grows past that. Nothing reads the stream
  yet (no `XREAD` in the frontend), and trimming only discards results that
  were never consumed, because every entry already has a committed
  PostgreSQL row ([ADR-0004](adr/ADR-0004-redis-streams-result-channel.md)).

## 6. Interfaces

| Interface | Type | Description | Status |
|-----------|------|-------------|--------|
| Browser ↔ frontend (LiveView) | HTML/WebSocket | LiveView page `/`, socket `/live`; form submit `phx-submit="calculate"` | Implemented |
| `POST /api/calculate` | HTTP/JSON | Submit an expression; 202 `{"id": uuid, "status": "accepted"}`, 400 on invalid input, 503 when the backend is busy or unreachable | Implemented |
| `GET /api/results/:id` | HTTP/JSON | One row from PostgreSQL as JSON; 404 for an unknown ID, 503 when the backend is unreachable | Implemented |
| `GET /api/history` | HTTP/JSON | Last 10 entries, newest first; optional `?id=` excludes that row | Implemented |
| `GET /api/health` | HTTP/JSON | `{"status": "ok"}`, liveness of the web node, no authentication | Implemented |
| Browser ↔ frontend (auth) | HTTP | `/auth/login`, `/auth/callback` (state + PKCE), `/auth/logout`; session cookie for protected routes | Implemented (M11) |
| frontend → backend | gRPC | `calculator.v1.Backend` on port 50051: `Calculate`, `Validate`, `GetResult`, `History`; correlation ID in `x-correlation-id` metadata, W3C trace context in `traceparent` | Implemented |
| backend ↔ calc_* | gRPC | `calculator.v1.Calculator.Calculate` on ports 50052-50055 (`CALC_*_HOST`/`CALC_*_GRPC_PORT`), local fallback | Implemented |
| backend → PostgreSQL | TCP/SQL | Accept (insert `pending`), complete or fail the row before publishing | Implemented |
| backend → Redis | RESP | `XADD calculations:results` for completed results | Implemented |
| frontend ← Redis | RESP | `XREAD` results | Planned; the frontend reads PostgreSQL instead |

The JSON responses for a result or history row carry `id`, `left`, `right`,
`operator`, `status`, `result`, `error` and `inserted_at`
(`Backend.Calculations`). The API maps a backend error message that starts
with `"backend is busy"`, `"backend unreachable"` or `"could not"` to 503 and
every other message to 400 (`Frontend.ApiController`).

Request flow in the current build:

```text
Browser ──LiveView form (phx-submit)──▶ Frontend.CalculatorLive
Browser ──HTTP/JSON──▶ Frontend.ApiController (POST /api/calculate, GET /api/results/:id, /api/history, /api/health)
Frontend.* ──Frontend.BackendClient (gRPC stub)──▶ calculator.v1.Backend
frontend service ──gRPC :50051──▶ Backend.Grpc.BackendServer (backend service)
Backend.Grpc.BackendServer ──Backend.Validation.validate/3──▶ {:ok, operands} | {:error, message}
Backend.Grpc.BackendServer ──Backend.Calculations.accept/1──▶ PostgreSQL   (INSERT status "pending")
Backend.Server worker ──Backend.Calculator.dispatch/3──▶ calc_* service over gRPC (:50052-:50055)
Backend.Server worker ──Backend.Calculations.complete/fail──▶ PostgreSQL   (status "completed" | "failed")
Backend.Server worker ──Backend.Redis.publish/2──▶ Redis Stream calculations:results (completed only)
Backend.Grpc.BackendServer ──{:ok, %{id, result}} | {:error, message}──▶ LiveView / API controller
Frontend.ApiController ──BackendClient.result/history──▶ Backend.Calculations.get/history ──▶ PostgreSQL
```

Authentication flow in M11:

```text
Browser ──GET /auth/login──▶ Frontend.AuthController (state + PKCE verifier in the session)
Browser ──redirect──▶ Rauthy authorization endpoint (state, code_challenge, S256)
Rauthy ──redirect /auth/callback?code&state──▶ Frontend.AuthController (constant-time state check)
Frontend.AuthController ──Frontend.Oidc──▶ Rauthy token endpoint (code + code_verifier)
Frontend.AuthController ──verify ID token──▶ session: subject, roles, id_token (session renewed)
Browser ──request with session cookie──▶ Frontend.AuthGuard (401/403, or LiveView redirect to /auth/login)
Frontend.ApiController ──actor %{subject, roles}──▶ Backend.Server ──▶ calculations.user_id
```

Because the gRPC call returns synchronously, the LiveView shows the result or
the error without polling. The API returns the correlation ID from `POST
/api/calculate` and the caller fetches the row from `GET /api/results/:id`;
the frontend serving that row does not poll either, it reads PostgreSQL.
Browser polling of the result endpoint (every 500 ms, 5 s timeout) and
`XREAD` for the UI are still planned.

**Bounded worker pool:** `Backend.Server` runs at most 16 jobs at the same time
(`@default_max_workers 16`, overridable with `BACKEND_MAX_WORKERS`) and keeps
up to 128 jobs waiting (`@default_max_pending 128`, `BACKEND_MAX_PENDING`); a
job beyond that is answered with `{:error, "backend is busy, try again later"}`,
which the API returns as HTTP 503. This meets SPECS NFR-001/NFR-002. The
pending row is written only for a job that is really accepted; a rejected
request leaves no row behind.

**Validation:** an operand must be an integer with at most 100 digits and must
not be zero; the operator must be one of `+`, `-`, `*`, `/`; a zero divisor is
rejected. Rejections carry a message naming the field.

## 7. Deployment and Operations

The runtime topology is defined by `podman-compose.yml`:

| Service | Image | Networks | Notes |
|---------|-------|----------|-------|
| `frontend` | `localhost/vt-elixir-frontend:0.2.0` (built) | `app_net` | No published port (M12): the `webui` TLS sidecar is the only host-facing service and proxies to `frontend:4000`; hostname `frontend`; gRPC client to the backend via `BACKEND_GRPC_HOST=backend`, `BACKEND_GRPC_PORT=50051` |
| `backend` | `localhost/vt-elixir-backend:0.2.0` (built) | `core_net`, `app_net` | Hostname `backend`; gRPC server on `BACKEND_GRPC_PORT=50051`; waits for healthy `db` and `mq` and for the completed `migrate` service; `CALC_*_HOST`/`CALC_*_GRPC_PORT` per operator |
| `migrate` | `localhost/vt-elixir-backend:0.2.0` (built, entrypoint overridden) | `core_net` | One-shot: `eval` runs `Ecto.Migrator.run(repo, :up, all: true)`; `restart: "no"` |
| `calc_add` | `localhost/vt-elixir-calc-add:0.2.0` (built) | `app_net` | Hostname `calc-add`; gRPC server on `CALC_ADD_GRPC_PORT=50052` |
| `calc_sub` | `localhost/vt-elixir-calc-sub:0.2.0` (built) | `app_net` | Hostname `calc-sub`; gRPC server on `CALC_SUB_GRPC_PORT=50053` |
| `calc_mul` | `localhost/vt-elixir-calc-mul:0.2.0` (built) | `app_net` | Hostname `calc-mul`; gRPC server on `CALC_MUL_GRPC_PORT=50054` |
| `calc_div` | `localhost/vt-elixir-calc-div:0.2.0` (built) | `app_net` | Hostname `calc-div`; gRPC server on `CALC_DIV_GRPC_PORT=50055` |
| `db` | `postgres:16.6-alpine` | `core_net` | Volume `pgdata` |
| `mq` | `redis:7.4.1-alpine` | `core_net` | Persistence off (`--save "" --appendonly no`), no authentication (internal network only) |
| `rauthy-init` | `postgres:16.6-alpine` (psql only) | `core_net` | One-shot: creates Rauthy's database role and database, renders the bootstrap JSON into a volume; `restart: "no"` |
| `rauthy` | `ghcr.io/sebadob/rauthy:0.38.4` (digest pinned) | `core_net`, `app_net` | Identity provider; `HIQLITE=false` with PostgreSQL on `db`; `PUB_URL`/`RP_ORIGIN` follow `WEBUI_SCHEME` and `WEBUI_PORT`; not host-published |
| `webui` | `localhost/vt-elixir-webui:0.2.0` (built) | `edge_net`, `app_net` | nginx TLS sidecar; only published port `127.0.0.1:${WEBUI_PORT:-8120}:8443`; terminates TLS and proxies to `frontend:4000`; leaf from step-ca, renewed in the background |
| `step-ca` | `docker.io/smallstep/step-ca:0.28.1` | `app_net` | Internal certificate authority for the `webui` leaf; no host port; PKI created by `scripts/step-ca-init.sh` |
| `otel-collector` | `opentelemetry-collector-contrib:0.114.0` | `app_net`, `core_net` | Config `config/otel-collector.yaml` |

- **Networks:** `edge_net` is a host-facing bridge; `core_net` and `app_net`
  are internal. The frontend never sees the database or the queue. Rauthy is
  internal-only (`core_net` for PostgreSQL, `app_net` for the frontend); only
  the `webui` TLS sidecar is host-published, on loopback.
- **TLS:** `webui` (nginx) terminates TLS on 8443 and is the only published
  port (`127.0.0.1:${WEBUI_PORT:-8120}:8443`); Phoenix keeps plain HTTP on
  4000 inside `app_net`. Leaves come from the internal `step-ca` (24 h profile,
  1 h minimum) and are renewed in the background by the sidecar entrypoint,
  which reloads nginx afterwards (`config/webui/nginx.conf`,
  `podman-compose.yml`). `certs/root_ca.crt` is the exported dev trust anchor
  from `scripts/step-ca-init.sh`; clients trust it explicitly and never
  disable certificate checks. It is never shipped to production.
  `WEBUI_SCHEME` (`http`/`https`) sets the public OIDC origin scheme; behind
  the sidecar it is `https`. The Elixir project owns the port block 8120-8129
  with the WebUI on 8120 (directive 2026-12-21); 8090 is no longer used.
- **Service connectivity:** gRPC over the compose networks. The frontend
  reaches the backend at `backend:50051` (`BACKEND_GRPC_HOST`/
  `BACKEND_GRPC_PORT`); the backend reaches the calc services at
  `calc-add:50052`, `calc-sub:50053`, `calc-mul:50054` and `calc-div:50055`
  (`CALC_*_HOST`/`CALC_*_GRPC_PORT`). The releases start no BEAM distribution
  (`RELEASE_DISTRIBUTION=none`); the launcher still reads `RELEASE_COOKIE`,
  but with no distribution running it is not a secret and need not match
  anything.
- **Configuration:** gRPC host/port pairs, database, Redis, web port, OTLP
  endpoint and the Rauthy OIDC values (issuer, client ID/secret, redirect URI)
  come from the
  environment (`podman-compose` reads `.env`); the repository only carries
  placeholders in `config/env-template`. Defaults are in
  `config/runtime.exs`. The issuer and the exact redirect URI derive from
  `WEBUI_SCHEME`, `PHX_HOST` and `WEBUI_PORT`, never from a literal port.
- **Startup:** the one-shot `migrate` service runs the backend release with an
  `eval` entrypoint that applies all pending migrations
  (`Ecto.Migrator.with_repo/2`, `Ecto.Migrator.run(repo, :up, all: true)`);
  backend and frontend use `depends_on` with
  `condition: service_completed_successfully`. A rerun is a no-op because
  applied versions are recorded in `schema_migrations`. podman-compose 1.6.0
  maps that condition to `podman wait --condition=stopped`, and `podman wait`
  exits 0 even for a failed container, so a failed migration does not abort
  startup; check `podman logs <project>_migrate_1` and the exit code
  (`podman-compose.yml` header).
- **Database backup:** `scripts/db-backup.sh` and
  `scripts/db-restore.sh` dump and restore the
  compose database; the default backup directory is `.tmp/db-backups/`
  (git-ignored). See [observability.md](observability.md) section 11.
- **Hardening:** pinned image tags, read-only root filesystem, `/tmp` as
  tmpfs, `cap_drop: [ALL]` where the image allows it, `no-new-privileges`.
- **Observability:** see [observability.md](observability.md). The frontend
  instruments Phoenix and its gRPC calls with OpenTelemetry and exports
  OTLP/gRPC to `otel-collector:4317` (`http://localhost:4317` locally);
  `OTEL_SERVICE_NAME` is set per compose service (`frontend`, `backend`,
  `calc_add`, `calc_sub`, `calc_mul`, `calc_div`, `migrate`). The backend and
  `calc_*` apps forward `traceparent` metadata and the correlation ID and put
  the correlation ID and trace ID into Logger metadata, but in this M13
  rebuild they have no OTel exporter dependency and no metric instrumentation.
  The collector bounds its memory with `memory_limiter` (256 MiB limit, 64 MiB
  spike), batches, exports with the `debug` exporter and exposes the
  `health_check` extension on port 13133, which is internal only
  (`config/otel-collector.yaml`).

## 8. Cross-Cutting Concerns

- **Security:** no public exposure; secrets only in the local configuration,
  never in the repository. The services start no BEAM distribution, so there
  is no distribution cookie to protect; the remaining secrets are the database,
  Redis and OIDC credentials.
  Authentication is Rauthy OIDC (M11) with a signed session cookie; see
  [security.md](security.md) section 7 and [threat-model.md](threat-model.md).
- **Error handling:** invalid input is rejected by `Backend.Validation`
  before any job exists; the LiveView shows the message and the API returns
  HTTP 400. A full queue returns `"backend is busy, try again later"` (HTTP
  503), an unreachable backend also 503, and an unknown result ID 404. A
  failure after acceptance (unreachable calc node, persist or publish error)
  is stored as a `"failed"` row with its message; a completed result is
  published to the stream, a failed one is not.
- **Trace propagation:** `Frontend.Trace` starts a `frontend.request` span and
  `Frontend.BackendClient` starts a `frontend.backend_call` span, injects the
  W3C trace context and passes it in the `traceparent` gRPC metadata;
  `Backend.Telemetry` extracts `traceparent` and `x-correlation-id` in
  `Backend.Grpc.BackendServer`, the backend worker attaches correlation ID and
  trace ID to Logger metadata, and `Backend.Calculator` forwards the metadata
  to the selected `calc_*` service. The `calc_*` apps have no OTel spans in
  the current rebuild. The correlation ID is a UUIDv4 created in
  `Backend.Server` when a job is accepted; it is attached to Logger metadata,
  stored in the database row, carried in the `x-correlation-id` gRPC metadata
  and in the stream entry.
- **Configuration:** gRPC targets, ports, database and Redis URLs and the
  OTLP endpoint come from the environment.

## 9. Architecture Decisions

- [ADR-0001: REST/JSON at the edge, Erlang distribution inside](adr/ADR-0001-rest-frontend-erlang-distribution.md) (the internal transport is superseded by ADR-0011)
- [ADR-0002: Authentication at M11 with Rauthy](adr/ADR-0002-auth-at-m11-rauthy.md)
- [ADR-0003: PostgreSQL as history store](adr/ADR-0003-postgresql-history-store.md)
- [ADR-0004: Redis Streams as the result channel](adr/ADR-0004-redis-streams-result-channel.md)
- [ADR-0005: OTel/OTLP export and the rootless Podman compose topology](adr/ADR-0005-otel-otlp-and-compose-topology.md)
- [ADR-0006: Calculation status and errors on the row](adr/ADR-0006-calculation-status-and-errors.md)
- [ADR-0007: Consume the Redis result stream later](adr/ADR-0007-consume-redis-stream-later.md)
- [ADR-0008: Results and history are read from PostgreSQL through the backend](adr/ADR-0008-frontend-reads-postgresql-via-backend.md)
- [ADR-0010: Rauthy integration for M11 authentication](adr/ADR-0010-rauthy-integration-for-m11.md)
- [ADR-0011: gRPC replaces the Erlang distribution for internal service communication](adr/ADR-0011-grpc-replaces-erlang-distribution.md)
- Index: [docs/adr/README.md](adr/README.md)

## 10. Open Questions

- [x] How the calc services are named and discovered in the compose network:
      compose service names with explicit gRPC ports
      (`CALC_*_HOST`/`CALC_*_GRPC_PORT`, section 7).
- [x] When the calc dispatch moved from in-process calls to a remote service
      call: done in M5 (`Backend.Calculator` dispatches to the `calc_*`
      services); the transport is gRPC since M12.
- [ ] When browser polling and frontend `XREAD` replace the synchronous path
      for the web UI. The HTTP API exists; the UI still returns the gRPC answer
      directly.

## 11. References

- [docs/index.md](index.md) — documentation index
- [docs/PROJECT.md](PROJECT.md) — project overview
- [docs/adr/README.md](adr/README.md) — architecture decisions
- [docs/SPECS.md](SPECS.md) — specification
