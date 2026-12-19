# PDR-0004: M11 data policy and test-user provisioning

## Date/Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-62`, `TASK-64`

## Status

`accepted`

## Context

M11 turns the anonymous history into per-user history
([PDR-0001](PDR-0001-anonymous-calculator.md),
[PDR-0002](PDR-0002-auth-later.md),
[ADR-0002](../adr/ADR-0002-auth-at-m11-rauthy.md)). Two product questions
remained open: what happens to the anonymous rows written before M11, and how
tests obtain a user. The human and the Council decided them (E7, E9) on
2026-12-19; each question was accepted with 6 yes and 0 no.

## Decision

- **Anonymous history (E7):** the pre-M11 anonymous history rows are
  deleted in a migration. The rows are counted and backed up first, and the
  deletion is documented.
- **Test user (E9):** a test user is provisioned through the Rauthy
  bootstrap (`users.json`, password from the environment) together with a
  dedicated test client. The bootstrap is idempotent. The bootstrap API key
  is a rotatable secret read from the environment only.

## Consequences

- Positive: after M11 every history row has an owner; no orphan rows remain.
- Positive: the bootstrap is repeatable and idempotent, and no secret lives
  in the repository.
- Negative: the anonymous history is gone after the migration; only the
  backup keeps it.
- Risks: a migration without the backup would destroy data, so the backup
  must exist before the delete.
- Risks: a leaked bootstrap API key would allow user creation; it stays
  rotatable and outside the repository.

## Alternatives

- **Keep anonymous rows without an owner** — rejected: mixed data; queries
  would need a null-owner branch forever.
- **Assign anonymous rows to an admin** — rejected: it invents an owner for
  data that was never theirs.
- **Manual test user** — rejected: not reproducible and not idempotent.
- **Hardcoded bootstrap credentials** — rejected: a secret in the
  repository.

## References

- [ADR-0002](../adr/ADR-0002-auth-at-m11-rauthy.md)
- [ADR-0010](../adr/ADR-0010-rauthy-integration-for-m11.md)
- [PDR-0001](PDR-0001-anonymous-calculator.md)
- [PDR-0002](PDR-0002-auth-later.md)
