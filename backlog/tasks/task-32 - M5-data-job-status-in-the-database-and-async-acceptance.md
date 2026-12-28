---
id: TASK-32
title: 'M5 data: job status in the database and async acceptance'
status: Done
assignee: []
created_date: '2026-12-19 10:23'
updated_date: '2026-12-19 11:02'
labels: []
milestone: m-5
dependencies: []
type: feature
ordinal: 31000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Persist the asynchronous job lifecycle in PostgreSQL: the calculation row is the job record, inserted when the request is accepted.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Migration adds status (pending/completed/failed) and error columns to calculations
- [x] #2 A row is inserted at acceptance with the correlation ID
- [x] #3 Status transitions are set on success and on publish failure
- [x] #4 .formatter.exs covers the apps (root formatter no longer skips them)
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:02
---
Gate (validator) on main 942615e: migration 20261219010000 adds status (default pending) and error; Calculations.accept/1 inserts the pending row keyed by the correlation ID; complete/fail run on success and publish failure (server.ex); .formatter.exs inputs cover apps/*. mix compile --force: 0 warnings; mix format --check-formatted: exit 0; mix test: 71 passed, 0 failures.
---
<!-- COMMENTS:END -->
