# Security

[README](../README.md) → [docs/index.md](index.md) → **security.md**

Security rules for all agents and contributors.
Backlink: [AGENTS.md](../AGENTS.md)

## 1. Secrets

- **No secrets** (passwords, tokens, API keys, IP addresses) in the repository.
- Sensitive values belong exclusively in the local configuration file that is
  listed in `.gitignore` — never in Markdown, code or commit history.
- Use placeholders (e.g. `{{api-key}}`).

## 2. Commands

- No destructive commands (recursive deletes, global permission changes,
  `sudo` without need) without explicit confirmation.

## 3. Third-party code and skills

- Security-review new skills before using them.
- Every third-party skill under `.agents/skills/` has an entry in
  [skills-review.md](skills-review.md). If a skill's hash changes, a new review
  is required; a skill without an entry is not used.
- `.agents/` is excluded from the project linters (vendored third-party skills
  are not checked with our configuration).

## 4. Local LLM configuration

- `.claude/` and `.opencode/` are machine-bound and listed in `.gitignore`.
  They are not versioned, so no LLM-specific paths enter the repository.
- **Exception:** `.opencode/plugins/` and `.opencode/commands/` are portable and
  are versioned. The `.gitignore` uses the content pattern `.opencode/*` with
  negations for this; an ignored directory itself would make the exceptions
  ineffective.
- **Third exception:** `.opencode/omoslim-free-model-config/` is versioned as
  well. The skill maintains the free preset of oh-my-opencode-slim and reads
  and writes the model configuration of the respective machine. It contains no
  credentials; a project without this setup removes it. The bundled copy lives
  at `.agents/skills/omoslim-free-model-config/`; the path under `.opencode/`
  is reserved for projects that install the skill there.
- Consequence: protective rules in the ignored configuration (e.g. deny rules
  for environment files or the `block-env` plugin) do not exist automatically
  after a fresh clone.
- Recreate them locally when setting up. The rules themselves belong in this
  file, not only in the local configuration.
- `.agents/` remains the place for portable agent knowledge;
  `.opencode/plugins/`, `.opencode/commands/` and
  `.opencode/omoslim-free-model-config/` are the versioned exceptions under
  `.opencode/`.

## 5. Reporting

How vulnerabilities are reported (privately, not publicly) and what a report
should contain is described in [SECURITY.md](../SECURITY.md).

## 6. Threat model

The threat model with a STRIDE view per component is in
[threat-model.md](threat-model.md).

## 7. Authentication (Rauthy OIDC, M11)

The decisions behind this section are in
[ADR-0002](adr/ADR-0002-auth-at-m11-rauthy.md),
[ADR-0010](adr/ADR-0010-rauthy-integration-for-m11.md) and
[PDR-0004](pdr/PDR-0004-m11-data-policy-and-test-user.md).

### 7.1 Identity provider

Rauthy (`ghcr.io/sebadob/rauthy:0.38.4`, pinned tag plus digest) is the
OpenID Connect identity provider. It is internal-only: it joins `core_net`
(for PostgreSQL) and `app_net` (for the frontend) and is never host-published.
It stores its data in the same PostgreSQL service as the application, with
`HIQLITE=false` set explicitly, so there is one data store and one backup path
(`podman-compose.yml`, `docs/architecture.md` §7).

### 7.2 OIDC flow

The browser uses the **authorization code flow with PKCE** (S256):

1. `GET /auth/login` creates a random `state` and PKCE `code_verifier`, stores
   both in the session and redirects to Rauthy's authorization endpoint with
   `state`, `code_challenge` and `code_challenge_method=S256`
   (`Frontend.AuthController.login/2`, `Frontend.Oidc.authorization_uri/2`).
2. Rauthy authenticates the user and redirects back to
   `GET /auth/callback` with `code` and `state`.
3. The callback compares the returned `state` with the session value in
   constant time (`Plug.Crypto.secure_compare`), exchanges the code together
   with the PKCE verifier, and verifies the ID token's signature, audience and
   expiry before trusting any claim (`Frontend.AuthController.callback/2`,
   `Frontend.Oidc.verify/1`).
4. On success the session is renewed, the temporary `oidc_state` and
   `oidc_code_verifier` are deleted and the verified values are stored
   (section 7.3).
5. `GET /auth/logout` drops the session and ends Rauthy's session through the
   end-session endpoint, using the stored ID token as `id_token_hint`
   (`Frontend.Oidc.end_session_uri/1`).

The Rauthy client enables `authorization_code` and `refresh_token`, signs
access and ID tokens with EdDSA, and uses a 60-second authorization-code
lifetime and a 1800-second access-token lifetime
(`scripts/rauthy-bootstrap.sh`, `clients.json`).

### 7.3 Where tokens and claims live

The signed session cookie (`_frontend_key`, `Plug.Session` cookie store) is the
single source of truth, read server-side on every request:

| Session key | Content | Lifetime |
| --- | --- | --- |
| `subject` | The verified `sub` claim of the ID token | Until logout |
| `roles` | String entries of the verified `roles` claim (filtered list) | Until logout |
| `id_token` | The ID token, used only as the logout hint | Until logout |
| `oidc_state`, `oidc_code_verifier` | CSRF state and PKCE verifier | Only between login and callback; deleted on success |

Access and refresh tokens are **not** stored in the session, and no token is
exposed to browser JavaScript. The browser never decides authorization; every
guard reads the session (`Frontend.AuthGuard`).

### 7.4 Roles model

- Authorization uses the `roles` claim with the roles `admin` and `user`
  (E5). Groups are not an authorization source.
- The roles are seeded by the Rauthy bootstrap (`roles.json`) and reconciled on
  every start (`BOOTSTRAP_RECONCILE=true`).
- Guards: `Frontend.AuthGuard.require_authenticated/2` returns 401,
  `require_role/2` returns 403, and `on_mount(:require_authenticated, ...)`
  redirects anonymous LiveView users to `/auth/login`.
- Route protection (`Frontend.Router`, route inventory in its moduledoc): `/`
  and `/api/calculate`, `/api/results/:id`, `/api/history` are protected;
  `/auth/login`, `/auth/callback`, `/auth/logout` and `/api/health` are public.
  No route currently requires a specific role.

### 7.5 CSRF, SameSite and HttpOnly

- The session cookie is `SameSite=Lax`, `HttpOnly` and `Secure` when the
  configured public URL uses HTTPS; plain-HTTP loopback development stays
  usable (`Frontend.Endpoint.session_options/0`).
- `protect_from_forgery` runs in the browser pipeline and in the
  authenticated API pipeline; state-changing requests carry the CSRF token,
  which the layout exposes as `<meta name="csrf-token">` (`Frontend.Layouts`).
- `/api/*` accepts the session cookie only (E6). Bearer tokens are added only
  when a non-browser client exists, and then with the same validation logic.
- In the API pipeline authentication runs before CSRF, so an anonymous request
  gets 401 instead of a CSRF error (`Frontend.Router`).

### 7.6 Secret handling

Every secret is read from the environment, with placeholders only in
`config/env-template`:

| Secret | Variable | Notes |
| --- | --- | --- |
| Bootstrap admin | `RAUTHY_ADMIN_EMAIL`, `RAUTHY_ADMIN_PASSWORD` | Applied on the first start of an empty database |
| Frontend client secret | `RAUTHY_CLIENT_SECRET` | Required; the callback refuses to exchange a code without it |
| Bootstrap API key | `RAUTHY_BOOTSTRAP_API_KEY_SECRET` (≥ 64 alphanumeric characters) | The matching access spec is non-secret base64 JSON and defaults in `podman-compose.yml` |
| Test user | `RAUTHY_TEST_USER_EMAIL`, `RAUTHY_TEST_USER_PASSWORD` | Provisioned through `users.json` |
| Encryption keys | `RAUTHY_ENC_KEYS`, `RAUTHY_ENC_KEY_ACTIVE` | Generate with `rauthy generate-enc-key` |
| Database and cluster | `RAUTHY_DATABASE_PASSWORD`, `RAUTHY_HQL_SECRET_RAFT`, `RAUTHY_HQL_SECRET_API` | Rauthy's PostgreSQL role and parser-required values |

All of them are rotatable in the environment. `scripts/rauthy-bootstrap.sh`
renders `roles.json`, `users.json` and `clients.json` from these values into a
volume; it commits nothing and rejects values that would need JSON escaping.
The bootstrap is idempotent: roles and clients are reconciled, users are only
created while the database is empty.

### 7.7 Redirect URI rule

The redirect URI is matched **exactly, including the port**, and is derived
from the configured port variable, never hardcoded:

- `Frontend.Oidc.redirect_uri/0` returns
  `<WEBUI_SCHEME>://<PHX_HOST>:<WEBUI_PORT>/auth/callback` (overridable with
  `RAUTHY_REDIRECT_URI`); the port comes from the endpoint URL, which follows
  `WEBUI_PORT`, and the scheme follows `WEBUI_SCHEME`.
- Rauthy's public origin (`PUB_URL`, `RP_ORIGIN`) and the issuer
  (`<WEBUI_SCHEME>://<PHX_HOST>:<WEBUI_PORT>/auth/v1`) follow the same
  variables.
- `scripts/rauthy-bootstrap.sh` refuses a redirect URI that does not start with
  `<WEBUI_SCHEME>://localhost:<WEBUI_PORT>`.
- Real deployments use HTTPS; behind the TLS sidecar (section 8) the matching
  setting is `WEBUI_SCHEME=https`, while the plain loopback stack uses `http`.

### 7.8 Accepted residual risks (M13 review)

The review and hardening report is
[nachweise/TASK-88.1.1.md](nachweise/TASK-88.1.1.md). The accepted residuals:

- **R1 – Internal gRPC and Redis are unauthenticated** on the internal
  networks, and an empty or `nil` owner skips the owner filter for
  admin/legacy reads (`Calculations.get/2`, admin role in the frontend API
  controller). Accepted because only the `webui` sidecar is host-published
  and the threat model scopes these networks as trusted.
- **R2 – Stateless signed session until logout:** the session values in
  section 7.3 are not re-validated against token expiry after login, and
  there is no revocation list. The signing keys (`SECRET_KEY_BASE`,
  `LIVE_VIEW_SIGNING_SALT`) fail closed at startup, so a placeholder cannot
  forge cookies.
- **R3 – Host filesystem secrets** rely on host permissions, reduced by the
  `step-ca` PKI permissions (`0700` directories, `0600` password and keys) and
  the narrow `webui` mounts (only root certificate and password file).
- **F8 (Info) – OIDC nonce/`azp`:** the code flow with PKCE S256, a
  constant-time `state` comparison, a 60-second single-use code and no token
  in the browser keep this defence-in-depth gap non-blocking (section 7.2).
- **F9 (Info) – LiveView error line:** a failed dispatch can show the service
  name `calc_add`; host, port, gRPC, exception and changeset details are not
  exposed.

## 8. Transport security (TLS sidecar, M12)

The web UI is only reachable through the nginx TLS sidecar `webui`
(`config/webui/nginx.conf`, `podman-compose.yml`):

- `webui` terminates TLS on 8443 and is the only host-published service:
  `127.0.0.1:${WEBUI_PORT:-8120}:8443`. Phoenix keeps plain HTTP on 4000 on
  `app_net`; the sidecar proxies to it.
- Certificates come from `step-ca`, which is internal only. The CA issues
  leaves from a 24 h profile (1 h minimum); the sidecar entrypoint requests a
  leaf on first start and renews it in the background, reloading nginx after
  each renewal.
- `certs/root_ca.crt` is the project's dev trust anchor, exported by
  `scripts/step-ca-init.sh`. It is a development CA and is never shipped to
  production. Clients (browser, `curl --cacert`, Playwright) trust it
  explicitly and never disable certificate verification.
- `WEBUI_SCHEME` (`http` or `https`) selects the public scheme used for the
  OIDC redirect URI, issuer and Rauthy origin. Behind the sidecar it is
  `https`; the plain-HTTP stack uses `http`.
- The Elixir project owns the port block 8120-8129 with the WebUI on 8120
  (directive 2026-12-21); 8090 is no longer used.

## 9. Proxy and client address

- The edge proxy is the nginx TLS sidecar (`config/webui/nginx.conf`,
  `podman-compose.yml`). It sets `X-Forwarded-For` itself and **overwrites**
  the header instead of passing it through:
  `proxy_set_header X-Forwarded-For $remote_addr;` in the shared server block
  and in both forwarding locations (the WebUI and the LiveView WebSocket),
  alongside `X-Real-IP $remote_addr`, `X-Forwarded-Proto https` and
  `X-Forwarded-Host $host`. A client-supplied header is never taken over.
- The frontend takes the client address only from this header and only when
  the request comes from the own proxy.
- As long as the proxy does not set the header, the client address is not
  trustworthy; the frontend evaluation is safe only after the proxy change.
- Spoofing tests are mandatory: a header set by the client is ignored.
- Implementation is test-driven (TDD) across the nginx configuration, the
  frontend and the tests.
- **Current state:** the nginx overwrite rule is implemented in
  `config/webui/nginx.conf` (verified against the rebuilt tree). The frontend
  has no client-address evaluation yet (no `X-Forwarded-For` reader in
  `apps/`), and no spoofing test exists in the current test suite.
