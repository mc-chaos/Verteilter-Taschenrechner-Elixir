---
id: TASK-49
title: 'M7 tests: isolate the residual checkout flake and run E2E on the full stack'
status: Done
assignee: []
created_date: '2026-12-19 12:05'
updated_date: '2026-12-19 13:27'
labels: []
milestone: m-7
dependencies: []
type: task
ordinal: 48000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The residual DBConnection flake is isolated and fixed, not retried away.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The DBConnection checkout flake in the focused failure test is isolated and fixed.
- [x] #2 scripts/acceptance.sh trusts the migrate service.
- [x] #3 10 consecutive green runs are documented.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:08
---
M7 gate (validator) on main 9c257db; mix test EXIT=0 (failure test green). AC1: port wait replaced by service readiness (pg_isready/redis-cli ping), root cause documented in failure_test.exs. AC2: acceptance.sh no longer migrates the E2E stack itself; it checks the migrate service exit code. AC3 open: no 10 consecutive green runs are documented in the repository.
---

author: fast-generic
created: 2026-12-19 13:21
---
AC3 evidence: 10 consecutive green runs of `MIX_HOME=.tools/mix mix test` in the main checkout (main at 30bf0a2), PostgreSQL/Redis reused on localhost:5432/6379.

| Run | Exit | Result |
| --- | --- | --- |
| 1 | 0 | 33 passed (1 property, 32 tests) |
| 2 | 0 | 33 passed (1 property, 32 tests) |
| 3 | 0 | 33 passed (1 property, 32 tests) |
| 4 | 0 | 33 passed (1 property, 32 tests) |
| 5 | 0 | 33 passed (1 property, 32 tests) |
| 6 | 0 | 33 passed (1 property, 32 tests) |
| 7 | 0 | 33 passed (1 property, 32 tests) |
| 8 | 0 | 33 passed (1 property, 32 tests) |
| 9 | 0 | 33 passed (1 property, 32 tests) |
| 10 | 0 | 33 passed (1 property, 32 tests) |

All 10 runs green, no early stop. Per-run logs: /tmp/opencode/task49-run-1.log .. /tmp/opencode/task49-run-10.log
---

author: validator
created: 2026-12-19 13:27
---
M7 re-gate (validator) on main dbe6eff. AC3: the fast-generic comment above documents 10 consecutive green mix test runs (all exit 0, '33 passed (1 property, 32 tests)'); the per-run logs /tmp/opencode/task49-run-1..10.log exist and each contains the 33-passed summary. Runs were on 30bf0a2; later commits (e2e, docs) do not touch the ExUnit suite. All ACs checked.
---
<!-- COMMENTS:END -->
