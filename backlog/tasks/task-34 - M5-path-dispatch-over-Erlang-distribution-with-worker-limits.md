---
id: TASK-34
title: 'M5 path: dispatch over Erlang distribution with worker limits'
status: Done
assignee: []
created_date: '2026-12-19 10:23'
updated_date: '2026-12-19 11:03'
labels: []
milestone: m-5
dependencies: []
type: feature
ordinal: 33000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Dispatch calculations to the operator nodes over Erlang distribution and bound the load.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Each operator is served by its own node
- [x] #2 The worker pool size is configurable (default 16)
- [x] #3 A request is rejected with 503 at 128 pending jobs
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:03
---
Gate (validator) on main 942615e: compose defines one node per operator (calc_add/sub/mul/div, each with its own RELEASE_NODE) and Backend.Calculator routes each operator to its node via :rpc; worker pool defaults 16/max_pending 128 are configurable (BACKEND_MAX_WORKERS/BACKEND_MAX_PENDING); the 503 path is tested ([202,202,503]). mix test: 71 passed, 0 failures.
---
<!-- COMMENTS:END -->
