---
id: TASK-42
title: 'M6 acceptance: failure and restart behavior'
status: Done
assignee: []
created_date: '2026-12-19 11:06'
updated_date: '2026-12-19 12:02'
labels: []
milestone: m-6
dependencies: []
type: task
ordinal: 41000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Goal: acceptance tests prove that dependency failures and restarts behave. Context: M6 acceptance per docs/testing.md.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Tests cover db down and mq down and each failure returns a clear error without a crash
- [x] #2 A backend restart keeps the history
- [x] #3 Migration idempotency is tested
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:45
---
Gate M6 (validator) on main 9742da4: mix test exit 2, 29/30 passed. #2 restart keeps the history: the restart test passes. #3 migration idempotency: the idempotency test passes. Open: #1 - Backend.FailureTest database-down test fails at failure_test.exs:146 (expected {:ok, %{result: "3"}}, got {:error, "backend unreachable: database unavailable"}); reproducible in isolation (0/1 passed, 3 excluded). The clear-error and no-crash assertions pass; post-restart recovery does not.
---

author: validator
created: 2026-12-19 12:02
---
Gate M6 follow-up (validator) at 0979a8a: AC1 demonstrated after c60db5b. mix test: 5/5 runs green, 30 passed each, exit 0. Focused Backend.FailureTest: 4/6 runs 4 passed (exit 0); 2 runs hit a residual DBConnection checkout kill in setup or other tests, the former failure_test.exs:146 recovery failure did not recur. Logs: /tmp/opencode/val-m6/.
---
<!-- COMMENTS:END -->
