# ADR-0001: REST/JSON at the edge, Erlang distribution inside

## Date and Author

- **Date:** 2026-12-18
- **Author:** governance

## Task ID

`TASK-4`

## Status

`accepted`

The internal distribution transport is superseded by
[ADR-0011](ADR-0011-grpc-replaces-erlang-distribution.md).

## Context

The Distributed Calculator is an Elixir learning project that should show a
distributed BEAM application without hiding it behind a monolith. Two
boundaries must be decided: the protocol between browser and system, and the
protocol between the BEAM nodes. The four arithmetic operations also need a
home in the code base.

## Decision

- **Outside the cluster:** the browser talks REST/JSON to the Phoenix
  frontend. The API is `POST /api/calculate`, `GET /api/results/:id`,
  `GET /api/history` and `GET /api/health`.
- **Inside the cluster:** the BEAM nodes (frontend, backend, `calc_add`,
  `calc_sub`, `calc_mul`, `calc_div`) communicate over Erlang distribution
  using named nodes.
- **Code layout:** one umbrella project with one OTP application per
  operation plus frontend and backend.

## Consequences

- Positive: one protocol per boundary. The browser sees a stable, testable
  HTTP contract; the internal nodes use plain Erlang message passing without
  an extra serialization layer.
- Positive: per-operation services make the distribution and the service
  boundary visible, which is the teaching goal.
- Negative: Erlang distribution requires node names and a shared cookie. The
  cookie (`RELEASE_COOKIE`) is a secret and must come from the local
  configuration, never from the repository.
- Negative: node discovery in containers is static. Each node gets a fixed
  name and host in the compose configuration; dynamic clustering is out of
  scope.
- Risks: a misconfigured cookie or node name breaks all internal traffic
  while the HTTP endpoint still answers. Health checks must cover the
  internal path, not only the web process.

## Alternatives

- **All-in-one Phoenix application with a GenServer pool** — rejected: it
  hides the distribution that the project is meant to demonstrate.
- **HTTP/JSON between all components** — rejected: it adds serialization and
  a second network hop without showing BEAM-specific strengths.
- **Message broker (RabbitMQ, NATS) between frontend and backend** —
  rejected for now: Redis Streams already covers the result channel, and
  Erlang distribution is the intended internal transport.
- **One umbrella app for all operations** — rejected: one service per
  operation is the point of the exercise.

## References

- [docs/architecture.md](../architecture.md)
- [docs/SPECS.md](../SPECS.md)
- [ADR-0002](ADR-0002-auth-at-m11-rauthy.md)
