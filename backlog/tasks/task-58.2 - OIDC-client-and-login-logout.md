---
id: TASK-58.2
title: OIDC client and login/logout
status: Done
assignee:
  - smith
created_date: '2026-12-19 18:19'
updated_date: '2026-12-20 00:22'
labels: []
milestone: m-11
dependencies: []
parent_task_id: TASK-58
type: task
ordinal: 79000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Add the openid_connect dependency to apps/frontend, the Rauthy client config, /auth/login, /auth/callback and /auth/logout routes, and session handling (replace the hardcoded session salt in endpoint.ex:14).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Login redirects to Rauthy and returns with a valid session.
- [x] #2 Logout clears the session.
- [x] #3 The session salt is configurable.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-20 00:22
---
Gate Test: PASS (validator). Main checkout at 91c5b18. Merged evidence: PR #92 06c9ba8, PR #98 91c5b18.
- AC1: apps/frontend/test/frontend/oidc_auth_test.exs 'login redirect carries the session state and a PKCE S256 challenge' and 'callback stores subject, the roles claim and the ID token' (mock OIDC provider with a real code/verifier token exchange) pass.
- AC2: apps/frontend/lib/frontend/auth_controller.ex:54 logout/2 clears and drops the session (clear_session + configure_session(drop: true)); verified by code inspection - no dedicated logout test exists, a logout test is recommended.
- AC3: test 'session signing salt comes from the runtime configuration'; Frontend.Endpoint.session_options/0 resolves the salt per request (apps/frontend/lib/frontend/endpoint.ex:104).
Commands: MIX_HOME=.tools/mix mix test exit 0 (127 passed, frontend 56); MIX_HOME=.tools/mix mix format --check-formatted exit 0.
Logs: /tmp/opencode/validator-m11/
---
<!-- COMMENTS:END -->
