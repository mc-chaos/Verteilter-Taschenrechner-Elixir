# Review and hardening evidence — TASK-88.1.1 (M13 Restart v2)

[README](../../README.md) → [docs/index.md](../index.md) →
[abnahme.md](../abnahme.md) → **TASK-88.1.1.md**

Durable record of the paladin review, its fixes and the final acceptance run
on the hardened M13 tree. The numbers below are the verified results of the
validator and prover reports; transient run logs live under
`/tmp/opencode/m13-task-88-1-1-*.log` and are not versioned. This file
supersedes the test counts in
[TASK-86.1.2.md](TASK-86.1.2.md): the post-review fixes changed checked files
(ExUnit is now 189, not 182).

## 1. State and invariant

```text
State: main d462dc7; final review verdict pass; git status empty after cleanup
Last change of the checked files: d462dc7
Command: git diff --name-only d462dc7 -- test apps config container podman-compose.yml scripts mix.exs mix.lock pyproject.toml uv.lock .containerignore .github
Output: (empty), exit 0
Rule: If a commit changes one of the checked files, this evidence must be regenerated.
```

The checked paths are the test suites, applications, configuration,
container build files, compose file, scripts, dependency manifests,
`.containerignore` and the GitHub workflows. Any commit touching one of them
invalidates the run evidence below.

## 2. Review verdict history

| Stage | Revision | Verdict | Notes |
| --- | --- | --- | --- |
| Initial paladin review (TASK-88.1.1) | `5941cc4` | **fail** | Findings F1 (High) to F7 (Low), F8 (Info) |
| Fix PR #162 (warden `93d811b`) | merge `0a65b78` | — | F2 runtime/compose secrets fail closed, F3 PKI permissions and minimal `webui` mounts, F4 digest pinning and `.containerignore` |
| Fix PR #163 (smith `6685e66`, original `87d4c5d`) | merge `25f2cd6` | — | F1 owner-filtered `Calculations.get/2` and `GetResult`, F2 frontend fail-closed secrets/salt, F5 positional guessing removed, F6 generic client errors with detailed logging and correlation ID, F7 safe scalar handling |
| Fix PR #164 (prover `10a04a4`, `62b9a33`) | merge `d462dc7` | — | Regression tests for F1/F5/F6/F7; the F6 test uses a closed ephemeral port instead of 50052 |
| Final paladin re-review | `d462dc7` | **pass** | F1–F7 fixed, F8 documented as accepted residual, F9 (Info) documented |

## 3. Findings F1–F9

| ID | Severity | Status | Finding | Evidence in the tree | Fix |
| --- | --- | --- | --- | --- | --- |
| F1 | High | fixed | `GetResult` ignored `user_id`: any authenticated user could read another user's row (IDOR) | `apps/backend/lib/backend/calculations.ex:98` (`get/2` owner filter); `apps/backend/lib/backend/grpc/backend_server.ex:104`; `apps/frontend/lib/frontend/api_controller.ex:49-51`; tests `apps/backend/test/integration/grpc_backend_server_test.exs:297`, `apps/frontend/test/frontend/api_controller_test.exs:210` | `87d4c5d`/`6685e66` (merge `25f2cd6`), regression test `10a04a4`/`62b9a33` (merge `d462dc7`) |
| F2 | Medium | fixed | Placeholder secrets (`replace-me`) allowed derived signing keys | `config/runtime.exs:19-25` (rejects placeholder and short values); `config/runtime.exs:115-125`; `podman-compose.yml:54-55` (`:?required`); `config/env-template:31-37` | `93d811b` (merge `0a65b78`), frontend part `87d4c5d`/`6685e66` (merge `25f2cd6`) |
| F3 | Medium | fixed | World-readable PKI password and over-broad `secrets/step-ca` mount into `webui` | `scripts/step-ca-init.sh:70-95` (dirs `0700`, files `0600`, root cert `0644`); `scripts/step-ca-init.sh:109-118`; `podman-compose.yml:469-470` (only cert and password mounted) | `93d811b` (merge `0a65b78`) |
| F4 | Low | fixed | Mutable image tags and missing `.containerignore` | `.containerignore:1-43`; digest-pinned images in `podman-compose.yml:253,291,325,369,499,536`; CI and Containerfiles pins verified by `scripts/check-action-pins.sh` | `93d811b` (merge `0a65b78`) |
| F5 | Low | fixed | `Backend.Server` reordered positional arguments by guessing operator positions | `apps/backend/lib/backend/server.ex:30-37` (contract: never reordered); `apps/backend/lib/backend/server.ex:90-100`; tests `apps/backend/test/integration/grpc_backend_server_test.exs:213`, `apps/frontend/test/frontend/api_controller_test.exs:124` | `87d4c5d`/`6685e66` (merge `25f2cd6`), regression test `10a04a4`/`62b9a33` |
| F6 | Low | fixed | Internal error details leaked to API clients | `apps/frontend/lib/frontend/api_controller.ex:118-137` and `:158-171` (generic client errors); `:173-178` (detailed warning log with trace ID); test `apps/frontend/test/frontend/api_controller_test.exs:358-398` | `87d4c5d`/`6685e66` (merge `25f2cd6`), regression test `10a04a4`/`62b9a33` (closed ephemeral port) |
| F7 | Low | fixed | Non-string JSON/query values caused HTTP 500 | `apps/frontend/lib/frontend/api_controller.ex:207-209` (`operand/1`), `:219-222` (`text/1`); test `apps/frontend/test/frontend/api_controller_test.exs:134-149` | `87d4c5d`/`6685e66` (merge `25f2cd6`), regression test `10a04a4`/`62b9a33` |
| F8 | Info | documented (accepted residual) | OIDC nonce/`azp` hardening not implemented | `docs/security.md:81-104` (code flow, PKCE S256, constant-time state check, 60 s single-use code, no token in the browser) | Accepted; optional hardening, no blocking finding |
| F9 | Info | documented | LiveView error line can show the service name `calc_add` | `apps/frontend/lib/frontend/live/calculator_live.html.heex:24`; `apps/frontend/lib/frontend/live/calculator_live.ex:59-60`; no host, port, gRPC, exception or changeset leak (`apps/frontend/test/frontend/api_controller_test.exs:358-398`) | Documented; optional follow-up |

F8 rationale: the browser uses the authorization code flow with PKCE (S256),
the callback compares `state` in constant time, the authorization code is
single-use with a 60 s lifetime, and no token is exposed to browser
JavaScript. A missing `nonce`/`azp` check is a defence-in-depth gap, not an
exploitable path in this flow.

F9 rationale: the LiveView error line renders the backend message returned to
the frontend; a failed `calc_add` dispatch can surface the service name
`calc_add`. The sanitized API responses and tests exclude host, port, gRPC,
exception, Ecto and changeset details.

## 4. Accepted residual risks R1–R3

| ID | Risk | Acceptance rationale |
| --- | --- | --- |
| R1 | Internal gRPC and Redis are unauthenticated on the internal networks; the wildcard/admin `user_id=""` read path remains | By contract: an empty or `nil` owner skips the owner filter for admin/legacy reads (`apps/backend/lib/backend/calculations.ex:89-91`, applied as admin bypass in `apps/frontend/lib/frontend/api_controller.ex:108-110`). Mitigated by network isolation: only the `webui` sidecar is host-published, internal services are not reachable from outside the compose networks, and the threat-model scope covers this boundary. |
| R2 | Stateless signed session until logout; token expiry is not re-evaluated and there is no revocation | Session values are the single source of truth (`docs/security.md:108-120`); token `exp` is verified at login but not on every request, and logout drops the session. The signing keys now fail closed (`config/runtime.exs:19-25`), so a placeholder cannot be used to forge cookies. Accepted for the learning project scope. |
| R3 | Host filesystem secrets rely on host permissions | Reduced by the PKI hardening: directories `0700`, password and keys `0600`, root certificate `0644` (`scripts/step-ca-init.sh:70-95`), and only the certificate and password file are mounted into the unprivileged `webui` sidecar (`podman-compose.yml:469-470`). The remaining reliance on host permissions is accepted. |

## 5. Final checks (validator)

Repo root `d462dc7`. All commands exited 0.

| Check | Command | Result |
| --- | --- | --- |
| Formatting | `mix format --check-formatted` | 0 |
| Compile | `MIX_ENV=test mix compile --warnings-as-errors` | 0 |
| Database | `mix ecto.create`; `mix ecto.migrate -r Backend.Repo` | 0 |
| ExUnit (no `CALC_*`/`BACKEND_*` env) | `mix test` | **189 passed**: calc_proto 15, calc_add 13, calc_mul 12, calc_sub 14, calc_div 16 = 70 incl. 8 doctests; frontend 80; backend 39 |
| Hook tests | `bats tests/unit` | **8/8** |
| Docs check | `bash scripts/check-docs.sh --strict` | 0, 611 links/anchors |
| YAML | `yamllint .` | 0 |
| Action/image pins | `bash scripts/check-action-pins.sh` | 0, 15 actions pinned; all external compose/CI/Containerfile images carry `@sha256:` |
| Shell | `shellcheck -x scripts/*.sh`; `bash -n` | 0 |
| Containerfile lint | `hadolint .` | not installed locally; CI does not run it |
| Secret pattern scan | staged/tree scan | no values found |
| Cleanup | temporary PostgreSQL/Redis removed | clean |

Logs: `/tmp/opencode/m13-task-88-1-1-validator-*.log`.

## 6. Final stack acceptance (prover)

Separate worktree at `d462dc7` with a synthetic throwaway environment that was
never committed. All commands exited 0.

| Step | Result |
| --- | --- |
| `bash scripts/step-ca-init.sh` | PKI dirs `0700`, password/keys `0600`, root CA `0644` |
| `podman-compose -p m13task8811 build`; `up -d` | 14 containers: 12 Up, `migrate` and `rauthy-init` Exited(0), `db`/`mq`/`step-ca`/`webui` healthy |
| TLS health | `https://localhost:8133/api/health` HTTP 200, `{"status":"ok"}` |
| `webui` mounts | only certificate, password file and certs volume |
| Playwright | `npm ci` 0; `npm run acceptance` 0 → **16 passed** |
| Robot OIDC | `uv run rfbrowser init chromium` 0; `uv run robot --variable CERT:... --variable BASE_URL:https://localhost:8133 test/robot` 0 → **4 passed** |
| Collector proof | `frontend.request` 95, `frontend.backend_call` 27, `correlation_id` 27, `Trace ID` 214 |
| Data | DB rows 8, Redis `XLEN` 8 |
| Cleanup | `podman-compose -p m13task8811 down -v` 0; `git status` empty |

Logs: `/tmp/opencode/m13-task-88-1-1-final-*.log`.

## 7. Relation to other evidence

- The test counts here (189 ExUnit: calc 70 incl. 8 doctests, backend 39,
  frontend 80; Bats 8; Playwright 16; Robot 4) supersede the 182 ExUnit counts
  in [TASK-86.1.2.md](TASK-86.1.2.md), which stays historical for `5941cc4`.
- The review/hardening fixes also changed the compose secret contract and PKI
  permissions; see [abnahme.md](../abnahme.md) §8.1 and §12.
- Security-relevant accepted residuals are summarized in
  [security.md](../security.md) §7.8.
