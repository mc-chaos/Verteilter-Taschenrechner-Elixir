# PDR-0001: The calculator is anonymous

> Superseded by [PDR-0005](PDR-0005-mandatory-authentication.md) (2026-12-21 directive).

## Date/Author

- **Date:** 2026-12-18
- **Author:** governance

## Task ID

`TASK-4`

## Status

`accepted`

## Context

The first milestones must show a working distributed calculation. Login,
accounts and roles would add product surface before the core flow exists.

## Decision

The calculator is anonymous until M10. There is one shared history, and no
account is needed to calculate or to read it.

## Consequences

- Positive: the core flow is built without identity overhead.
- Negative: history is shared by everyone who can reach the UI.
- Risks: anonymous data becomes mixed with later user data; M11 must define
  how old rows are treated.

## Alternatives

- **Login from day one** — rejected: it delays the distributed core.
- **Optional login** — rejected: two code paths for one feature.

## References

- [ADR-0002](../adr/ADR-0002-auth-at-m11-rauthy.md)
- [PDR-0002](PDR-0002-auth-later.md)
