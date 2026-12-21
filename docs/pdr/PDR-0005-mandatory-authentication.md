# PDR-0005: Authentication is mandatory

## Date/Author

- **Date:** 2026-12-21
- **Author:** governance

## Task ID

`TASK-68`

## Status

`accepted`

## Supersedes

This record supersedes [PDR-0001](PDR-0001-anonymous-calculator.md) and
[PDR-0002](PDR-0002-auth-later.md). Both described a phase in which the
calculator was anonymous and auth was optional or postponed. The human's
directive of 2026-12-21 ends that phase: anonymous use is no longer allowed.
The two old records stay in place as history and carry a supersede marker;
their text is not rewritten.

## Context

PDR-0001 made the calculator anonymous until M10, with one shared history.
PDR-0002 put authentication at M11 and treated it as a later milestone. ADR-0002
implemented that plan with Rauthy as the identity provider.

The human's directive of 2026-12-21 overrides those decisions. The auth
service must block anonymous access to the calculator: a visitor who is not
authenticated may neither open the WebUI nor call the API. Per-user history is
no longer a later goal but the only mode of operation.

## Decision

- **Auth is mandatory.** Anonymous use of the calculator is not allowed. There
  is no anonymous fallback and no shared history.
- **The auth service guards access.** Rauthy is the identity provider, and the
  WebUI and the API are reached only through OIDC authentication (see
  [ADR-0002](../adr/ADR-0002-auth-at-m11-rauthy.md)). Unauthenticated requests
  are rejected, not served.
- **History is per user.** Each user sees only their own history; `admin` sees
  all entries. The separation is enforced by the service, not by the UI alone.
- **The roles stay** `admin` and `user`.

## Consequences

- Positive: every request and every history row has an owner; there is no
  anonymous data to reconcile.
- Positive: one access model for WebUI and API, guarded by a single IdP.
- Negative: the calculator is unusable without the auth service; Rauthy and its
  database are part of every deployment.
- Risks: a route that is not protected stays reachable. The route inventory and
  its protection check remain an acceptance criterion.
- Risks: a Rauthy outage blocks the calculator. Availability of the auth
  service is part of availability of the product.

## Alternatives

- **Keep anonymous access** — rejected: contradicts the 2026-12-21 directive.
- **Optional login** — rejected: two code paths and a shared history remain.
- **Built-in password login** — rejected: the project uses Rauthy as IdP
  instead of storing credentials itself (see ADR-0002).

## References

- [PDR-0001](PDR-0001-anonymous-calculator.md) (superseded)
- [PDR-0002](PDR-0002-auth-later.md) (superseded)
- [PDR-0004](PDR-0004-m11-data-policy-and-test-user.md)
- [ADR-0002](../adr/ADR-0002-auth-at-m11-rauthy.md)
- [ADR-0010](../adr/ADR-0010-rauthy-integration-for-m11.md)
