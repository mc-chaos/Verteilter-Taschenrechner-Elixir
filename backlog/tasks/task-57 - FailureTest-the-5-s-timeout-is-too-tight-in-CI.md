---
id: TASK-57
title: 'FailureTest: the 5 s timeout is too tight in CI'
status: Done
assignee:
  - prover
created_date: '2026-12-19 17:00'
updated_date: '2026-12-19 17:10'
labels: []
milestone: m-10
dependencies: []
ordinal: 71000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
In apps/backend/test/backend/failure_test.exs:131 the test "database down: a request is answered with an error instead of crashing the server" uses Task.yield(task, 5_000). In CI the Repo INSERT queued 5003.7 ms in the pool after the DB container was stopped, so the yield expired just before the error returned (left {:ok, {:error, message}}, right nil). The rerun was green - a timing race, not a product bug. Make the wait deterministic or raise the budget with a documented reason; do not weaken the assertion.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The test no longer fails on a slow CI runner because of the wait budget.
- [x] #2 The assertion still proves that the server answers with an error instead of crashing.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 17:10
---
Gate Test: PASS. Validated in the main checkout at a6a5690 (PR #82, commit 2aa7aa7).
Commands (all in /home/sbrechmann/opencode/opencode-slim-test/Verteilter-Taschenrechner-Elixir):
- git show --stat 2aa7aa7: exit 0; apps/backend/test/backend/failure_test.exs +34/-3 (the 2 s pool checkout and the poll loop live in this one file).
- grep -n "timeout\|deadline\|poll" apps/backend/test/backend/failure_test.exs: exit 0; @answer_deadline_ms 15_000, timeout: 2_000, await_answer/2 poll loop (100 ms slices).
- MIX_HOME=.tools/mix mix test apps/backend/test/backend/failure_test.exs: exit 0, 4 passed. Repeated with --trace: exit 0, 4 passed (database-down test 910.7 ms).
Assertions unchanged vs the parent commit ({:ok, {:error, message}}, server and supervisor still alive). AC1 and AC2 demonstrated.
Note: the compile warning "db_port is unused" in setup is pre-existing (present in the parent commit), not introduced here.
Logs: /tmp/opencode/validator-logs/task57-mix-test.log, task57-mix-test-trace.log
---
<!-- COMMENTS:END -->
