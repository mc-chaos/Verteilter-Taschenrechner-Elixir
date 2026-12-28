---
id: TASK-56.6
title: FailureTest still races the Backend.Server call timeout
status: Done
assignee:
  - prover
created_date: '2026-12-19 18:01'
updated_date: '2026-12-19 18:17'
labels: []
milestone: m-10
dependencies: []
parent_task_id: TASK-56
ordinal: 76000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Despite TASK-57 the test "database down..." failed again in CI (run 50520141641): Backend.Server's GenServer.call has a fixed 5 s timeout, while the queued Repo INSERT waited 5004.3 ms in the pool after the DB was stopped - the call times out before the pool returns, and the 15 s poll loop cannot help because the task itself dies at 5 s. The test Repo override timeout: 2_000 does not bound the queue, and checkout_timeout in pool_options is not a DBConnection option (no-op). Fix as proposed by the diagnosis: for this test set queue_target 500 / queue_interval 1_000, call the server with :infinity inside the 15 s poll deadline, and drop the ineffective checkout_timeout from repo.ex. Keep the assertion that the server answers with an error instead of crashing.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The test passes repeatedly in CI-style runs without relying on the 5 s call timeout.
- [x] #2 The ineffective pool option is removed.
- [x] #3 The assertion is unchanged in meaning.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 18:17
---
Validator gate on main 60befd9: failure_test.exs runs 3x exit 0 (4 passed each) with GenServer.call :infinity under the 15 s poll deadline; checkout_timeout removed from repo.ex and config now wins the pool merge; the {:ok, {:error, message}} assertion is unchanged in meaning; mix test exit 0; PR #89 merge e2a45fd. AC1-3 demonstrated.
---
<!-- COMMENTS:END -->
