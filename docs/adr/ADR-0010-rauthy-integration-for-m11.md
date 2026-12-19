# ADR-0010: Rauthy integration for M11 authentication

## Date and Author

- **Date:** 2026-12-19
- **Author:** governance

## Task ID

`TASK-59`, `TASK-60`, `TASK-61`, `TASK-63`

## Status

`accepted`

## Context

M11 adds authentication with Rauthy
([ADR-0002](ADR-0002-auth-at-m11-rauthy.md),
[PDR-0002](../pdr/PDR-0002-auth-later.md)). ADR-0002 fixed the identity
provider and the two roles, but left the deployment, the authorization
source, the API authentication scheme and the redirect URI open. The human
and the Council decided these questions (E4, E5, E6, E8) on 2026-12-19; each
question was accepted with 6 yes and 0 no.

## Decision

- **Deployment (E4):** Rauthy runs from the pinned image
  `ghcr.io/sebadob/rauthy:0.38.4`. It stores its data in PostgreSQL with
  `HIQLITE=false` set explicitly. There is one data store and one backup
  path for the application and the identity provider.
- **Authorization (E5):** authorization reads the `roles` claim (`admin`,
  `user`). Groups are not an authorization source.
- **API authentication (E6):** `/api/*` accepts the session cookie only,
  for the same-origin browser. Bearer tokens are added only when a
  non-browser client exists, and then they use the same validation logic.
  Cookie authentication requires CSRF protection: `SameSite` plus a CSRF
  token for state-changing requests, and the cookie is `Secure` and
  `HttpOnly`.
- **Redirect URI (E8):** the loopback HTTP redirect URI is matched exactly,
  including the port, and is derived from the configured port variable,
  never hardcoded. Real deployments use HTTPS.

## Consequences

- Positive: one PostgreSQL instance serves the application and Rauthy; one
  backup path covers both.
- Positive: the `roles` claim is the single authorization source, so groups
  cannot silently grant access.
- Positive: cookie-only API authentication keeps the browser path simple,
  and the CSRF conditions cover the state-changing requests.
- Negative: the pinned Rauthy version must be bumped deliberately, and the
  PostgreSQL storage ties Rauthy to the application database.
- Risks: bearer support added later must reuse the same validation logic,
  or the two paths diverge.
- Risks: a hardcoded redirect port would break login; the port must stay
  derived from the configuration.
- Risks: without the CSRF token and `SameSite`, cookie authentication is
  open to cross-site request forgery.

## Alternatives

- **Rauthy with its embedded Hiqlite storage** — rejected: it adds a second
  data store and a second backup path.
- **Authorization via groups** — rejected: groups are an identity-provider
  convenience, not a stable authorization source; the `roles` claim is
  explicit.
- **Bearer tokens for `/api/*` now** — rejected: there is no non-browser
  client yet; the cookie covers the browser. Bearer stays a later addition
  with the same validation.
- **Wildcard or hardcoded redirect URI** — rejected: an exact match
  including the derived port prevents redirect hijacking and configuration
  drift.
- **HTTP redirect in production** — rejected: real deployments use HTTPS;
  loopback HTTP is only for local development.

## References

- [ADR-0002](ADR-0002-auth-at-m11-rauthy.md)
- [PDR-0002](../pdr/PDR-0002-auth-later.md)
- [PDR-0004](../pdr/PDR-0004-m11-data-policy-and-test-user.md)
- [docs/SPECS.md](../SPECS.md)
- [docs/architecture.md](../architecture.md)
