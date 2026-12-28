---
id: TASK-8
title: 'M1 path: LiveView form through backend and calc_add to the result'
status: Done
assignee: []
created_date: '2026-12-18 23:06'
updated_date: '2026-12-19 01:12'
labels: []
milestone: m-1
dependencies: []
references:
  - apps/frontend
  - apps/backend
  - apps/calc_add
type: feature
ordinal: 8000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Wire the first end-to-end calculation path: a LiveView form in the frontend, Erlang distribution to the backend, validation, the worker pool, the calc_add call and persistence before the Redis stream publish.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The LiveView form offers two operands and an operator (+ - * /)
- [x] #2 The frontend calls the backend over Erlang distribution
- [x] #3 The backend validates input (the 400 path is documented) and runs a worker (pool size 2 in M1) and calls calc_add and persists to Postgres before publishing to the Redis stream
- [x] #4 The result appears in the UI within the 5 s budget
- [x] #5 Invalid input shows a clear message and creates no DB row
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
created: 2026-12-19 01:12
---
Validation 2026-12-19 (validator): AC1 - live UI serves two operand inputs plus operator select with + - * / (curl http://localhost:8090/). AC2 - Frontend.BackendClient uses :rpc.call over Erlang distribution; live stack logged 'frontend: sending calculation to backend@backend'. AC3 - Backend.Server validates input (400 path documented in docs/architecture.md:72 and SPECS FR-009), @max_workers 2, dispatches to CalcAdd and persists via Backend.Calculations before Redis publish (server.ex:131-153); ExUnit integration test asserts the Redis stream entry with correlation_id after the insert. AC4 - ExUnit asserts 'Result: 5' in the LiveView (suite 0.3s), live event replied in 12ms, RPC timeout 4500ms < 5s budget. AC5 - probe: calculate("abc","3","+") -> {:error, "left operand must be an integer"}, calculate("2","0","/") -> {:error, "division by zero is not allowed"}, DB row count unchanged (1 before/after); LiveView renders 'Error: <message>'. Full suite green: 7 tests, 0 failures.
---
<!-- COMMENTS:END -->
