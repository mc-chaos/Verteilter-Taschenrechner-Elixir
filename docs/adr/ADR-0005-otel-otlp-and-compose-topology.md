# ADR-0005: OTel/OTLP export and the rootless Podman compose topology

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-14`

## Status

`accepted`

## Context

The project must be observable from the start. [observability.md](../observability.md)
section 4 fixes OpenTelemetry as the standard, OTLP as the export path and a
collector as the decoupling point between instrumented components and
downstream systems. It also leaves the backend open ("No specific backend is
mandatory") and puts the concrete choice of signals, export path, backend and
responsible roles into [architecture.md](../architecture.md).

The application consists of several BEAM nodes that already have to reach each
other over Erlang distribution, plus infrastructure services (PostgreSQL, Redis).
That raises two coupled questions:

- How does each application node ship its telemetry, and to where?
- How are the services networked so that the BEAM nodes can find each other
  while nothing beyond the web UI is exposed to the host?

[architecture.md](../architecture.md) section 7 already lists the M1 topology;
this record captures the reasoning behind it so it is not re-litigated from the
compose file alone.

## Decision

- **OTLP export per application, one collector.** Each application service
  (`frontend`, `backend`, `calc_add`) exports over OTLP to a single
  `otel-collector` service. `podman-compose.yml` sets
  `OTEL_EXPORTER_OTLP_ENDPOINT` (default `http://otel-collector:4317`) and
  `OTEL_SERVICE_NAME` per service; [runtime.exs](../../config/runtime.exs) sets
  `traces_exporter: :otlp`, `otlp_protocol: :grpc` and the endpoint from
  `OTEL_EXPORTER_OTLP_ENDPOINT`, with `span_processor: :batch`.
- **The collector receives OTLP over gRPC and HTTP.** `config/otel-collector.yaml`
  configures the `otlp` receiver on `0.0.0.0:4317` (gRPC) and `0.0.0.0:4318`
  (HTTP), a `batch` processor and a `debug` exporter for all three pipelines
  (traces, metrics, logs). The exporter is a placeholder; a real backend is
  added later and the receivers stay the same.
- **Six compose services:** `db` (PostgreSQL), `mq` (Redis), `otel-collector`,
  `frontend`, `backend`, `calc_add` (`podman-compose.yml`).
- **Only the web UI is published, and only on loopback.** `frontend` maps
  `127.0.0.1:${WEBUI_PORT:-8090}:4000`. No other service declares `ports`:
  PostgreSQL, Redis and the collector are reachable only inside the compose
  networks.
- **Three networks with distinct exposure:**
  - `edge_net` (bridge, host-facing) carries the published web UI; only
    `frontend` is attached to it.
  - `core_net` (bridge, `internal: true`) carries `db`, `mq`, `backend` and
    `otel-collector`. Infrastructure has no outbound internet access.
  - `app_net` (bridge, `internal: true`) carries `frontend`, `backend`,
    `calc_add` and `otel-collector`, and is the BEAM distribution network.
- **Rootless-friendly container runtime.** The runtime image runs as UID/GID
  `10001` (non-root), writes only under `/tmp` (tmpfs), and the root filesystem
  is read-only; `podman-compose` runs the stack. The `container/Containerfile`
  documents this intent, and every compose service sets `read_only: true`,
  `tmpfs: /tmp`, `no-new-privileges` and `cap_drop: [ALL]` where the image
  allows it.

## Consequences

- **Node connectivity for Erlang distribution:** the BEAM nodes find each other
  through compose DNS on `app_net`. Each application container has an explicit
  `hostname` (`frontend`, `backend`, `calc-add`), `RELEASE_DISTRIBUTION=sname`,
  and `RELEASE_NODE=<name>@<hostname>`. `frontend` targets `backend` through
  `BACKEND_NODE`, which equals the backend's own `RELEASE_NODE`. All nodes
  share `RELEASE_COOKIE`. `frontend` and `backend` sit on both `app_net` and
  `core_net`; `calc_add` is only on `app_net`.
- **Positive:** one collector decouples the applications from the backend; a
  new export target is a collector config change, not an application change
  ([observability.md](../observability.md) section 4).
- **Positive:** batch processing keeps export off the request path, so an
  unreachable collector never blocks a calculation (`config/runtime.exs`).
- **Positive:** publishing only the loopback web UI and leaving `core_net`
  internal means the database and queue are not reachable from the host or the
  internet.
- **Secret handling:** the compose file carries no real secrets. Passwords,
  `SECRET_KEY_BASE`, `LIVE_VIEW_SIGNING_SALT` and `RELEASE_COOKIE` come from the
  environment (`podman-compose` reads `.env`); `config/env-template` only ships
  neutral placeholders, and the release cookie baked in by `mix release` is
  removed in the `Containerfile` so `RELEASE_COOKIE` must be supplied.
- **Negative:** no database or queue port is published, so `psql`/`redis-cli`
  from the host must go through `podman exec` into the container.
- **Negative:** the collector image is distroless and ships no probe tool, so
  `otel-collector` has no compose healthcheck; the `health_check` extension on
  `13133` is for operators, not a compose probe.
- **Risks:** the debug exporter drops telemetry once a real workload arrives
  (no durable backend yet); a misconfigured `RELEASE_COOKIE` or node name
  breaks internal traffic while the web UI still answers. See
  [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md).

## Alternatives

- **Host telemetry agent (a collector or agent on the host) instead of a
  compose service** — rejected: the applications run in containers, and a
  host agent would require publishing collector ports or mounting host sockets,
  breaking the "no ports beyond the web UI" rule and the internal-network
  isolation.
- **No collector, applications export directly to a backend** — rejected:
  [observability.md](../observability.md) section 4 names the collector as the
  decoupling point, and a direct export would bake the backend choice into every
  application's configuration and complicate retries and batching.
- **A single flat bridge network for all services** — rejected: it would let the
  frontend (and anything exposed through it) reach the database and queue. The
  split into `edge_net`, `core_net` and `app_net` keeps infrastructure off the
  host-facing network and gives the BEAM nodes a dedicated distribution
  network ([architecture.md](../architecture.md) section 7).
- **Publishing database and queue ports for local tooling** — rejected:
  convenience for developers does not justify exposing stateful services;
  `podman exec` covers the same need without a published port.

## References

- [docs/observability.md](../observability.md)
- [docs/architecture.md](../architecture.md)
- [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md)
- `podman-compose.yml`
- `container/Containerfile`
- `config/runtime.exs`
- `config/otel-collector.yaml`
- `config/env-template`
