---
id: TASK-58.4
title: user_id and per-user history
status: Done
assignee:
  - smith
created_date: '2026-12-19 18:19'
updated_date: '2026-12-20 00:21'
labels: []
milestone: m-11
dependencies: []
parent_task_id: TASK-58
type: task
ordinal: 81000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Migration adding user_id to calculations, history scoped per user, an admin sees all. The rule for pre-M11 anonymous rows follows the human decision (decision task E7).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A user sees only their own rows.
- [x] #2 An admin sees all rows.
- [x] #3 The anonymous-row rule is applied and documented.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-20 00:21
---
Gate Test: PASS (validator). Main checkout at 91c5b18. Merged evidence: PR #94 4af8dc7.
- AC1: apps/frontend/test/frontend/api_controller_acceptance_test.exs 'a user sees only their own rows' (and 'a client-supplied user_id cannot override the session subject') pass.
- AC2: 'an admin sees every row and the owner in the JSON' passes.
- AC3: apps/backend/priv/repo/migrations/20261219030000_add_user_id_to_calculations.exs deletes anonymous rows and sets user_id NOT NULL (line 46, indexed); failure_test.exs 'migration deletes the anonymous pre-M11 rows and makes user_id required' passes; rule documented in docs/pdr/PDR-0004 (E7).
Commands (all from the main checkout): MIX_HOME=.tools/mix mix test exit 0 (127 passed: backend 34, frontend 56, calc_add 8, calc_sub 11, calc_mul 9, calc_div 9); MIX_HOME=.tools/mix mix format --check-formatted exit 0.
Logs: /tmp/opencode/validator-m11/mix-test-1797725858.log, /tmp/opencode/validator-m11/mix-format-1797725880.log
---
<!-- COMMENTS:END -->
