---
id: TASK-58.1
title: Rauthy as a compose service
status: Done
assignee:
  - warden
created_date: '2026-12-19 18:18'
updated_date: '2026-12-20 01:02'
labels: []
milestone: m-11
dependencies: []
parent_task_id: TASK-58
type: task
ordinal: 78000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Add Rauthy as a service in podman-compose.yml (image, config, volume, internal network, no host-published port except what the frontend needs). Add the variables to config/env-template and config/runtime.exs.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Rauthy runs healthy in the stack.
- [x] #2 The frontend can reach it on the internal network.
- [x] #3 No secret value is committed.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-20 00:22
---
Gate Test: PARTIAL (validator). Main checkout at 91c5b18. Merged evidence: PR #91 e78e9e9, PR #96 118780d, PR #97 2ed1027.
- AC3: config/env-template and podman-compose.yml carry only placeholders (replace-me, empty RAUTHY_CLIENT_SECRET) - no secret value committed.
Open:
- AC1 (Rauthy runs healthy): the image is distroless with no healthcheck by design (podman-compose.yml:354) and no rauthy container is running in the current stack; no recorded liveness probe exists. Proof pending the E2E run (TASK-58.5).
- AC2 (frontend reaches Rauthy): static wiring is complete (rauthy and frontend on app_net, RAUTHY_INTERNAL_URL=http://rauthy:8080 in apps/frontend/lib/frontend/oidc.ex:189 and podman-compose.yml:385), but reachability was not executed here; pending the E2E run.
Spot checks: MIX_HOME=.tools/mix mix test exit 0 (127 passed); MIX_HOME=.tools/mix mix format --check-formatted exit 0.
Logs: /tmp/opencode/validator-m11/
---

author: validator
created: 2026-12-20 00:57
---
Gate Test: PARTIAL (validator). Main checkout 06b5852.
- AC3 already checked.
- AC1 (Rauthy runs healthy) and AC2 (frontend reaches Rauthy) stay open: runtime evidence exists (stack ran with rauthy/frontend/backend Up, rauthy-init exit 0, discovery HTTP 200, /auth/login 302 to Rauthy with S256), but the successful-login proof depends on 9ec7674 (Rauthy client "challenges": ["S256"]), which is NOT on main: grep -n "challenges\|S256" scripts/rauthy-bootstrap.sh -> exit 1. The change lives only on branch M11/task-58.1-pkce.
- Next: merge M11/task-58.1-pkce via PR, rerun the login E2E on main, then re-gate AC1/AC2.
Commands: MIX_HOME=.tools/mix mix test exit 0 (34 passed); MIX_HOME=.tools/mix mix format --check-formatted exit 0; grep exit 1 as above.
---

author: validator
created: 2026-12-20 01:02
---
Gate Test: PASS (validator). Main checkout 862808f (merge of PR #101, PKCE S256 on main).
- AC1 (Rauthy runs healthy in the stack): rauthy container Up; discovery HTTP 200 at http://localhost:8090/auth/v1/.well-known/openid-configuration; login E2E passed.
- AC2 (frontend can reach it on the internal network): Playwright acceptance on main exited 0, 7 passed (19.7s), incl. auth.spec.js:39 login/calculate/logout through the frontend. Authorize with code_challenge_method=S256 returns 200 (login page), with plain returns 400 - the live client enforces S256.
Commands: grep -n "challenges\|S256" scripts/rauthy-bootstrap.sh -> 117: "challenges": ["S256"], exit 0; set -a; . /tmp/opencode/rauthy-e2e-env.sh; set +a; cd test/e2e && npm ci && OTEL_SINK_DIR=<main>/.tmp/otel-sink npm run acceptance -> exit 0.
Log: /tmp/opencode/validator-m11-e2e-20261220-020113.log
---
<!-- COMMENTS:END -->
