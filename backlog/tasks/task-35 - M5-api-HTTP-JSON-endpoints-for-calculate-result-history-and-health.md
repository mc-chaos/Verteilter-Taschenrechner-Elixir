---
id: TASK-35
title: 'M5 api: HTTP/JSON endpoints for calculate, result, history and health'
status: Done
assignee: []
created_date: '2026-12-19 10:23'
updated_date: '2026-12-19 11:03'
labels: []
milestone: m-5
dependencies: []
type: feature
ordinal: 34000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The frontend gets results through the backend; it never reads Redis directly. The result endpoint reads PostgreSQL.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 POST /api/calculate returns 202 with the UUID
- [x] #2 GET /api/results/:id reads the database (404 unknown)
- [x] #3 GET /api/history returns the last 10 newest-first without the current job; GET /api/health
- [x] #4 400/404/503 mapping; contract tests green
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:03
---
Gate (validator) on main 942615e: api_controller_acceptance_test covers 202+UUID, results 200/404 (unknown and malformed), history 10 newest-first with ?id= exclusion, 400, 503 and failed status/error; /api/health route implemented (router.ex:33). mix test: 71 passed, 0 failures against temporary Postgres/Redis containers.
---
<!-- COMMENTS:END -->
