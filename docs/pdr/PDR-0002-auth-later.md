# PDR-0002: Authentication comes later

> Superseded by [PDR-0005](PDR-0005-mandatory-authentication.md) (2026-12-21 directive).

## Date/Author

- **Date:** 2026-12-18
- **Author:** governance

## Task ID

`TASK-4`

## Status

`accepted`

## Context

Several users are only meaningful once the calculation path is stable. But a
history that belongs to someone requires identity, so auth cannot be dropped.

## Decision

Authentication is a milestone of its own at M11, implemented with Rauthy as
the identity provider. The roles are `admin` and `user`, and each user gets a
personal history.

## Consequences

- Positive: one clear milestone for identity, after the calculator works.
- Negative: the data model changes in M11 to add an owner to each row.
- Risks: endpoints added before M11 may stay unprotected if M11 misses one.

## Alternatives

- **Never add auth** — rejected: per-user history is a goal.
- **Auth in M1** — rejected: it delays the distributed core.

## References

- [ADR-0002](../adr/ADR-0002-auth-at-m11-rauthy.md)
- [PDR-0001](PDR-0001-anonymous-calculator.md)
