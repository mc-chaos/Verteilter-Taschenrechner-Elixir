# ADR-0011: gRPC replaces the Erlang distribution for internal service communication

## Date and Author

- **Date:** 2026-12-21
- **Author:** governance

## Task ID

`TASK-71`

## Status

`accepted`

Supersedes the Erlang-distribution part of
[ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md). The REST/JSON
decision for the browser boundary remains valid.

## Context

Today the BEAM nodes talk over Erlang distribution: the frontend reaches the
backend with `:rpc.call/5`, the backend dispatches to the `calc_*` nodes, and
the frontend reads results and history through the backend
([ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md),
[ADR-0008](ADR-0008-frontend-reads-postgresql-via-backend.md)). That transport
needs node names, a shared cookie and a matching Erlang/OTP setup on every
node; the cookie is a secret that must stay out of the repository
([docs/architecture.md](../architecture.md) section 7).

The human decided on 2026-12-21 (Q38) that gRPC replaces Erlang distribution
for communication between the services. This record captures that decision
and its consequences; the choice itself is settled and is not re-argued here.

## Decision

- **gRPC with protobuf is the transport for all service-to-service calls**:
  frontend → backend and backend → `calc_add`, `calc_sub`, `calc_mul`,
  `calc_div`. It replaces Erlang distribution; it is not added alongside it.
- **The frontend keeps HTTP/JSON to the browser.** The external contract from
  [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md) is unchanged.
- **One proto contract per operation** defines the request and response
  messages and the service methods; the contract is the single source for the
  generated Elixir code.
- **Each `calc_*` app runs a gRPC server**, and the backend runs a gRPC client
  that calls the operator's server. The frontend talks to the backend over
  the same mechanism.

## Consequences

- Positive: the interface is an explicit, versioned schema instead of
  implicit Erlang message passing. The contract can be reviewed and tested on
  its own.
- Positive: no shared distribution cookie and no node names. The services
  address each other by host and port, which fits the compose network, and a
  secret disappears from the configuration.
- Positive: the transport is language-neutral. A service could later be
  written outside the BEAM without changing the contract.
- Negative: a proto toolchain and a code-generation step enter the build.
  Generated code must be regenerated whenever a contract changes and must not
  be edited by hand.
- Negative: gRPC is an additional dependency in every participating app, and
  the servers must be started and supervised in the `calc_*` and backend
  applications.
- Negative: `podman-compose.yml` changes. The node name and cookie settings
  go away, and the services need gRPC ports and health checks that cover the
  gRPC path, not only the web process.
- Positive: tests can call the gRPC servers in-process or over a socket, and
  the proto messages can be asserted directly.
- Observability: the correlation ID travels in the gRPC metadata, alongside
  the W3C trace context, so spans and logs stay tied to a calculation and the
  trace propagation of [docs/architecture.md](../architecture.md) section 8
  keeps working.

## Alternatives

- **Keep Erlang distribution and add gRPC for new services** — rejected by
  the directive: gRPC replaces the distribution, so running both would keep
  the cookie and node configuration it is meant to remove.

## References

- [docs/architecture.md](../architecture.md)
- [docs/SPECS.md](../SPECS.md)
- [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md)
- [ADR-0004](ADR-0004-redis-streams-result-channel.md)
- [ADR-0008](ADR-0008-frontend-reads-postgresql-via-backend.md)
