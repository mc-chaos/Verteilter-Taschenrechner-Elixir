---
id: TASK-58.5
title: Auth tests
status: Done
assignee:
  - prover
created_date: '2026-12-19 18:19'
updated_date: '2026-12-20 00:57'
labels: []
milestone: m-11
dependencies: []
parent_task_id: TASK-58
type: task
ordinal: 82000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
ExUnit and Playwright tests with a test user: login flow, role matrix, history isolation.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The auth flow is covered end to end.
- [x] #2 The role matrix is tested.
- [x] #3 The history isolation is tested.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-20 00:57
---
Gate Test: PASS (validator). Main checkout 06b5852 (PR #100 merge, spec commit 1dd3b1b).
- AC1 (auth flow end to end): test/e2e/tests/auth.spec.js with support/auth.js logs in through Rauthy, calculates, logs out; after logout "/" leads back to the login form and /api/history returns 401. Playwright run on the real Rauthy stack: 7 passed, 0 failed, 18.9 s (reported by the M11 gate; not re-run here - stack down and RAUTHY_TEST_USER_PASSWORD is not available in this session).
- AC2 (role matrix): ExUnit, as documented in test/e2e/README.md - route_protection_test.exs:101 (user forbidden where admin is required), :111 (admin passes), api_controller_acceptance_test.exs:197 (admin sees every row, user does not see user_id). Covered by mix test exit 0.
- AC3 (history isolation): auth.spec.js inserts a row of user e2e-other-user and asserts /api/history contains the own row and not the foreign one; passed in the same Playwright run.
Commands: MIX_HOME=.tools/mix mix test exit 0 (34 passed); MIX_HOME=.tools/mix mix format --check-formatted exit 0.
Logs: /tmp/opencode/validator-logs/mix-test-06b5852-1797728079.log
---
<!-- COMMENTS:END -->
