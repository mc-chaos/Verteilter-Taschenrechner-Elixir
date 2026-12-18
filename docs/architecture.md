# Architecture — Distributed Calculator

[README](../README.md) → [docs/index.md](index.md) → **architecture.md**

## 1. Overview

The Distributed Calculator is an Elixir umbrella application. A Phoenix
LiveView frontend serves the browser and the HTTP/JSON API. A backend node
accepts jobs and dispatches them to one service per operation
(`calc_add`, `calc_sub`, `calc_mul`, `calc_div`). The BEAM nodes talk to each
other over Erlang distribution; everything outside the cluster is REST/JSON.
Results are persisted to PostgreSQL and published to Redis Streams.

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

| Container/Component | Responsibility | Technology |
|---------------------|----------------|------------|
| frontend | Web UI, REST API, browser polling, XREAD from the stream | Phoenix LiveView, Elixir |
| backend | Accept jobs, validate, dispatch, backpressure, persist | Elixir |
| calc_add | Add two integers | Elixir (umbrella app) |
| calc_sub | Subtract two integers | Elixir (umbrella app) |
| calc_mul | Multiply two integers | Elixir (umbrella app) |
| calc_div | Truncating integer division | Elixir (umbrella app) |
| PostgreSQL | Durable store of calculations | PostgreSQL |
| Redis | Result stream between backend and frontend | Redis Streams |
| otel-collector | Collect and export telemetry | OpenTelemetry Collector |
| migrate | Apply database migrations once at startup | Ecto migrations |

The frontend and backend are separate BEAM nodes. The four calc services are
OTP applications of the same umbrella and are started as nodes of the
cluster. Node names and the shared cookie are configuration, not code; see
[ADR-0001](adr/ADR-0001-rest-frontend-erlang-distribution.md).

## 5. Data Model

- **Entities:** `calculations` with correlation ID (unique), operand A,
  operand B, operator, result, error, inserted timestamp.
- **Relationships:** one row per accepted calculation; history is a query
  over rows. M11 adds a user reference (see
  [ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md)).
- **Persistence:** PostgreSQL is the source of truth. Redis Streams only
  carries results to the frontend and is not the store.

## 6. Interfaces

| Interface | Type | Description |
|-----------|------|-------------|
| `POST /api/calculate` | HTTP/JSON | Submit an expression; 202 with a UUIDv4 correlation ID, 400 on invalid input |
| `GET /api/results/:id` | HTTP/JSON | Result for a correlation ID |
| `GET /api/history` | HTTP/JSON | Last 10 results, newest first, current result excluded |
| `GET /api/health` | HTTP/JSON | Health of the stack |
| frontend ↔ backend | Erlang distribution | Job dispatch and result handoff between BEAM nodes |
| backend ↔ calc_* | Erlang distribution | One service per operation |
| backend → PostgreSQL | TCP/SQL | Persist before publishing |
| backend → Redis | RESP | `XADD` a result |
| frontend ← Redis | RESP | `XREAD` results |

Request flow:

```text
Browser ──POST /api/calculate──▶ frontend
frontend ──Erlang distribution──▶ backend
backend ──Erlang distribution──▶ calc_<op>
calc_<op> ──result──▶ backend
backend ──INSERT──▶ PostgreSQL   (commit first)
backend ──XADD──▶ Redis Stream
frontend ──XREAD──▶ Redis Stream
Browser ──GET /api/results/:id (poll every 500 ms, 5 s timeout)──▶ frontend
```

A retry with the same correlation ID returns the stored result and creates no
second row, because the correlation ID is unique. If 16 workers are busy and
128 jobs are pending, the backend answers 503.

## 7. Deployment and Operations

- **Environments:** local development and a single-host demo installation.
- **Deployment:** rootless Podman with `podman-compose`. Services share
  compose networks; only the web UI is published, on loopback. The host port
  comes from the local environment configuration (`config/env-template` is
  the template, `config/local-secrets.conf` holds local values; default
  port 8090). PostgreSQL, Redis, the backend, the calc nodes and the OTel
  collector are not reachable from outside the compose network.
- **Startup:** `migrate` runs the Ecto migrations before frontend and backend
  start.
- **Observability:** see [observability.md](observability.md). OTel/OTLP is
  used from the start; the collector listens on `http://localhost:4318` on
  the host side of the compose network. Every component exports traces; logs
  are structured and carry the correlation ID.

## 8. Cross-Cutting Concerns

- **Security:** no public exposure; secrets only in the local configuration,
  never in the repository. The Erlang distribution cookie is a secret. See
  [threat-model.md](threat-model.md) and [security.md](security.md).
- **Error handling:** invalid input is rejected at the edge (400) before any
  job exists; a full queue is 503; a calculation error is stored with the
  correlation ID and returned on poll.
- **Trace propagation:** the correlation ID is created at the frontend,
  passed through distribution messages, stored in the DB row and attached to
  log lines; the OTel trace context travels with it.
- **Configuration:** node names, ports, database and Redis URLs, cookie and
  OTLP endpoint come from the environment.

## 9. Architecture Decisions

- [ADR-0001: REST/JSON at the edge, Erlang distribution inside](adr/ADR-0001-rest-frontend-erlang-distribution.md)
- [ADR-0002: Authentication at M11 with Rauthy](adr/ADR-0002-auth-at-m11-rauthy.md)
- Index: [docs/adr/README.md](adr/README.md)

## 10. Open Questions

- [ ] How the calc nodes are named and discovered in the compose network
      (static names are assumed; see ADR-0001).

## 11. References

- [docs/index.md](index.md) — documentation index
- [docs/PROJECT.md](PROJECT.md) — project overview
- [docs/adr/README.md](adr/README.md) — architecture decisions
- [docs/SPECS.md](SPECS.md) — specification
