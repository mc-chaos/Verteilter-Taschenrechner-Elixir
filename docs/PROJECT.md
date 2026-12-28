# Verteilter Taschenrechner (Distributed Calculator) — Project Overview

[README](../README.md) → [docs/index.md](index.md) → **PROJECT.md**

> This overview is the starting point of the project description and is kept up
> to date over the course of the project.

## 1. Short description

A distributed integer calculator on the BEAM: an Elixir umbrella with a Phoenix
LiveView frontend, one service per arithmetic operation, asynchronous jobs with
a correlation ID, PostgreSQL persistence and Redis Streams.

| Field | Value |
|------|------|
| Project name | `Verteilter Taschenrechner (Distributed Calculator)` |
| Status | `aktiv` |
| Responsible | `mc-chaos (owner)` |
| Repository | `https://github.com/mc-chaos/Verteilter-Taschenrechner-Elixir` (public) |
| Start date | `2026-12-18` |
| Target date | `not set` |

## 2. Purpose and vision

- **Problem:** Learning what a distributed system looks like end to end is
  easier on a small, complete example than on a large codebase.
- **Vision:** A working calculator whose web frontend, BEAM backend, per-operation
  services, database and stream are separate parts that communicate explicitly.
- **Benefit:** A reference for service boundaries, asynchronous processing,
  idempotent retries, durable history and observability from the first
  milestone.

## 3. Goals and non-goals

### Goals

- Demonstrate a distributed BEAM application with one service per operation.
- Keep the calculation correct for arbitrary-precision integers.
- Show an asynchronous request/response flow with a correlation ID.
- Be observable from the first milestone (OpenTelemetry traces and logs).
- Run on a single host with rootless Podman.

### Non-goals

- Free-text formulas with parentheses or operator precedence.
- Floating point or decimal arithmetic.
- Multi-user operation before M11.
- Cloud or Kubernetes deployment.
- Public exposure of the service.

## 4. Scope

### In scope

- Arithmetic over arbitrary-precision integers (`+`, `-`, `*`, `/`).
- Web UI and HTTP/JSON API.
- Asynchronous calculation, result history, health reporting.
- Local containerized deployment and observability.

### Out of scope

- Authentication and multi-user history before M11.
- External hosting and public access.
- Free-text expression parsing.

## 5. Stakeholders and roles

| Role | Name | Responsibility |
|-------|------|---------------|
| Client | `mc-chaos (owner)` | Sets goals, answers questions, accepts results |
| Project lead | `Orchestrator` | Plans, routes work, merges after green gates |
| Development | `Agent team (subagents)` | Writes, tests and reviews changes |
| Operations | `Human operator` | Runs the local Podman stack and checks health |

## 6. Architecture (overview)

An Elixir umbrella application. The Phoenix LiveView frontend serves the
browser and the REST/JSON API. The backend node accepts jobs and dispatches them
to one service per operation (`calc_add`, `calc_sub`, `calc_mul`, `calc_div`).
The services talk over gRPC; everything outside the cluster is
REST/JSON. Results are persisted to PostgreSQL and published to Redis Streams.
Only the nginx TLS sidecar `webui` is host-published; Rauthy is the OIDC
identity provider and `step-ca` issues the sidecar leaf certificate.
Details: [architecture.md](architecture.md) and [SPECS.md](SPECS.md).

### Components

| Component | Task | Technology |
|------------|---------|-------------|
| `frontend` | Web UI, REST/JSON API, reads results and history through the backend over gRPC | `Phoenix LiveView, Elixir` |
| `backend` | Accept, validate, dispatch, backpressure, persist | `Elixir` |
| `calc_proto` | Shared `calculator.v1` gRPC contract and validation helpers | `Elixir` |
| `calc_add`, `calc_sub`, `calc_mul`, `calc_div` | One arithmetic operation each | `Elixir (umbrella apps)` |
| `PostgreSQL` | Durable store of calculations | `PostgreSQL 16.6` |
| `Redis` | Result stream between backend and consumers | `Redis 7.4` Streams |
| `otel-collector` | Collect and export telemetry | `OpenTelemetry Collector Contrib 0.114.0` |
| `migrate` | Apply database migrations once at startup | `Ecto migrations` |
| `rauthy`, `rauthy-init` | OIDC identity provider and one-shot bootstrap | `Rauthy 0.38.4`, `postgres:16.6-alpine` |
| `webui`, `step-ca` | nginx TLS sidecar and internal certificate authority | `nginx-unprivileged 1.27.5`, `step-ca 0.28.1` |

### Architecture diagram

```text
Browser ──HTTPS :8120──▶ webui (nginx TLS) ──HTTP :4000──▶ frontend (Phoenix LiveView)
frontend ──gRPC :50051──▶ backend
backend ──gRPC :50052-:50055──▶ calc_add | calc_sub | calc_mul | calc_div
backend ──INSERT/UPDATE──▶ PostgreSQL
backend ──XADD──▶ Redis Stream (no consumer yet)
frontend ──OTLP/gRPC──▶ otel-collector
```

## 7. Technology stack

| Area | Technology | Version |
|---------|-------------|---------|
| Language | `Elixir` | `1.20.5 (OTP 27)` |
| Framework | `Phoenix LiveView` | `Phoenix ~> 1.8`, `LiveView ~> 1.2` |
| Database | `PostgreSQL` | `16.6` (`postgres:16.6-alpine`) |
| Message/result channel | `Redis Streams` | `7.4` (`redis:7.4.1-alpine`) |
| Telemetry | `OpenTelemetry Collector Contrib` | `0.114.0` |
| Identity provider | `Rauthy` | `0.38.4` |
| Internal CA | `step-ca` | `0.28.1` |
| CI/CD | `GitHub Actions` | `.github/workflows/ci.yml`, `lint.yml`, `release.yml` |

## 8. Data and interfaces

- **Data sources:** PostgreSQL (durable store), Redis Streams (result channel).
- **Internal interfaces:** gRPC between the services (shared contract in
  `calc_proto`).
- **External systems:** OTel collector over OTLP; browser over HTTP/JSON.

## 9. Security and compliance

- **Authentication/authorization:** None before M11; M11 adds Rauthy as IdP
  (see [ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md)).
- **Data classification:** Learning project; calculation data is not personal
  data. User-related data starts with M11.
- **Compliance requirements:** None known.
- **Secret management:** Sensitive values only in the local configuration
  (`.env` for compose or `config/local-secrets.conf` for a Mix run, both
  ignored by Git; placeholders in `config/env-template`) — never in the
  repository. The services start no BEAM distribution, so there is no
  distribution cookie to keep secret.

## 10. Quality assurance

- **Linting/format:** `mix format` and the Git hooks (details in
  [quality.md](quality.md))
- **Tests:** ExUnit with StreamData property tests in `apps/*/test/unit` and
  `apps/*/test/integration` plus the frontend suites in
  `apps/frontend/test/frontend`; Bats hook tests in `tests/unit/`; Playwright
  in `test/e2e` (16 tests) and Robot OIDC in `test/robot` (4 tests). The
  current tree has 182 ExUnit tests (70 in `calc_proto` and `calc_*`,
  including 8 doctests; 37 in `backend`; 75 in `frontend`). CI runs
  `mix format --check-formatted`, `mix ecto.create`, `mix ecto.migrate` and
  `mix test` with PostgreSQL 16 and Redis 7 (`.github/workflows/ci.yml`).
- **Reviews:** A pull request is mandatory (see `.github/PULL_REQUEST_TEMPLATE.md`
  and [workflow.md](workflow.md))

## 11. Milestones

| ID | Milestone | Target date | Status |
|---------|-------------|------------|--------|
| `M0` | `Skeleton` | `not set` | `abgeschlossen` |
| `M1` | `Walking Skeleton` | `not set` | `abgeschlossen` |
| `M2` | `Concept and specifications` | `not set` | `abgeschlossen` |
| `M3` | `Repository infrastructure` | `not set` | `abgeschlossen` |
| `M4` | `Calc core` | `not set` | `abgeschlossen` |
| `M5` | `Services` | `not set` | `abgeschlossen` |
| `M6` | `Database, queue and collector` | `not set` | `abgeschlossen` |
| `M7` | `Acceptance tests including E2E observability` | `not set` | `abgeschlossen` |
| `M8` | `Documentation` | `not set` | `abgeschlossen` |
| `M9` | `GitHub CI` | `not set` | `abgeschlossen` |
| `M10` | `Human acceptance` | `not set` | `abgeschlossen` |
| `M11` | `Authentication (Rauthy IdP)` | `not set` | `abgeschlossen` |
| `M12` | `Directive 2026-12-21` | `not set` | `abgeschlossen (archiviert)` |
| `M13` | `Restart v2` | `not set` | `aktiv` |

The active milestone is M13 (Restart v2), tracked as TASK-85 in the backlog
(Restart v2: software artifacts deleted and rebuilt from the existing
documentation).
Branch protection on `main` is configured: the required status checks, the
`strict=false` setting and the required conversation resolution are documented
in [docs/quality.md](quality.md#branch-protection-on-main).

Current technical state of the M13 rebuild:

- Umbrella under `apps/` with seven apps: `calc_proto`, `calc_add`, `calc_sub`,
  `calc_mul`, `calc_div`, `backend`, `frontend` (version `0.2.0`).
- Configuration and operations: `config/`, `container/`, `podman-compose.yml`
  and the scripts `acceptance.sh`, `db-backup.sh`, `db-restore.sh`,
  `rauthy-bootstrap.sh`, `step-ca-init.sh`; CI runs ExUnit with PostgreSQL 16
  and Redis 7.
- Tests in the current tree: 182 ExUnit tests (70 in `calc_proto` and `calc_*`
  including 8 doctests; 37 in `backend`; 75 in `frontend`), two Bats hook
  tests under `tests/unit/`, 16 Playwright tests in `test/e2e` and 4 Robot
  OIDC tests in `test/robot` (`scripts/acceptance.sh` runs ExUnit and
  Playwright).
- Open in M13: the M13 acceptance matrix and overall test run (TASK-86.1.2).
  Backend and `calc_*` apps currently forward trace context and log metadata
  but ship no OTel exporter or metric instrumentation.

The ID follows the pattern `M<number>` or `M<number>.<number>` (for example
`M1` or `M1.1`). Allowed status values are `geplant`, `aktiv`, `abgeschlossen`
and `abgebrochen`. The milestone rules are in
[docs/task-management.md](task-management.md) and
[docs/project-start.md](project-start.md).

## 12. Risks and assumptions

| Risk | Impact | Measure |
|--------|------------|----------|
| `Distributed BEAM setup is hard to debug` | `Slower progress` | `Build up in small milestones (M0–M11) with a walking skeleton first` |

### Assumptions

- The host provides Podman and `podman-compose`.
- The deployment is not publicly reachable.
- The project is a learning and reference artifact.

## 13. Open questions

The current state of the wire format and of the milestone scope is tracked in
[SPECS.md](SPECS.md) section 10 and is not duplicated here.

## 14. References

- `README.md` — entry point and setup
- `AGENTS.md` — project rules and workflow
- `docs/` — further documentation ([index](index.md), [specification](SPECS.md), [architecture](architecture.md))

## 15. Change history

| Date | Version | Change | Author |
|-------|---------|----------|-------|
| `2026-12-18` | `0.0.0` | Initial skeleton | `governance` |
| `2026-12-28` | `0.2.0` | Record M13 Restart v2 technical state, tests, ops artifacts and open items | `governance` |
| `2026-12-28` | `0.2.0` | Align test inventory and runner commands with the rebuilt M13 suites (TASK-86.1.2.1) | `governance` |
