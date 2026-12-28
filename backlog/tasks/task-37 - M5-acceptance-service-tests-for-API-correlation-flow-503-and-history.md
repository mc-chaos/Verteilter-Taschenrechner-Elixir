---
id: TASK-37
title: 'M5 acceptance: service tests for API, correlation flow, 503 and history'
status: Done
assignee: []
created_date: '2026-12-19 10:23'
updated_date: '2026-12-19 11:03'
labels: []
milestone: m-5
dependencies: []
type: task
ordinal: 36000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
ExUnit service tests for the API behaviour and the failure paths.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 ExUnit covers the 202+UUID flow end-to-end with one DB row per job
- [x] #2 The 503 limit
- [x] #3 The history endpoint
- [x] #4 Tests run against the compose stack or temporary containers
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:03
---
Gate (validator) on main 942615e: api_controller_acceptance_test covers the 202+UUID flow with exactly one DB row per job (count 1 before/after the read), the 503 limit ([202,202,503] with 1 worker/1 pending), and history (10 newest-first, ?id= excluded); the suite ran against temporary Postgres/Redis containers: mix test 71 passed, 0 failures.
---
<!-- COMMENTS:END -->
