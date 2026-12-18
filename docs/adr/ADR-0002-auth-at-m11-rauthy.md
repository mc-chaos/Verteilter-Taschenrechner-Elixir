# ADR-0002: Authentication at M11 with Rauthy

## Date and Author

- **Date:** 2026-12-18
- **Author:** governance

## Task ID

`TASK-4`

## Status

`accepted`

## Context

The calculator is a single-user learning project. Adding login early would
slow down the core flow (calculate, persist, display) and mix two concerns:
distributed calculation and identity. At the same time the history is
personal data as soon as several people use the system, so authentication
cannot be postponed forever.

## Decision

- **Until M10:** the system is anonymous. Everyone who can reach the web UI
  shares one history.
- **From M11:** Rauthy is the identity provider. The frontend delegates login
  to Rauthy (OIDC) and enforces two roles: `admin` and `user`.
- **History:** from M11 each user sees only their own history; `admin` sees
  all entries.

## Consequences

- Positive: the calculation path is built and understood before identity is
  added; the auth milestone can be planned as an isolated change.
- Positive: Rauthy is a self-hosted IdP that fits the single-host Podman setup.
- Negative: the `calculations` table needs a nullable user reference from the
  start of M11; the migration and the history query change. Anonymous rows
  from earlier runs have no owner and need a documented rule.
- Negative: a second service (Rauthy) and its database join the deployment.
- Risks: retrofitting authorization into existing endpoints can leave
  unprotected routes. M11 needs a route inventory as an acceptance criterion.

## Alternatives

- **No authentication** — rejected: per-user history is a stated goal.
- **Built-in password login** — rejected: it means storing and resetting
  credentials ourselves instead of using an IdP.
- **Keycloak** — rejected for this project: heavier than needed on a single
  host; Rauthy is the chosen IdP.
- **Authentication in M0/M1** — rejected: it delays the distributed core.

## References

- [docs/SPECS.md](../SPECS.md)
- [docs/architecture.md](../architecture.md)
- [PDR-0002](../pdr/PDR-0002-auth-later.md)
- [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md)
