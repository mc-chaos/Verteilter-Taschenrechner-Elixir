---
id: TASK-85.4.2
title: 'Restart v2: Frontend-Tests (API, Auth, i18n) schreiben'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:53:30Z'
updated_date: '2026-12-28T16:45:53Z'
field_updated_at:
  status: '2026-12-28T16:45:53.711Z'
  content: '2026-12-28T16:45:53.711Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.4.1
references:
  - docs/testing.md
  - docs/SPECS.md
parent_task_id: TASK-85.4
type: task
ordinal: 132000
workflow_history:
  - at: '2026-12-28T14:53:30Z'
    status: To Do
  - at: '2026-12-28T16:16:45Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T16:45:53Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Tests unter apps/frontend/test: HTTP/JSON-API (202 + Korrelations-ID, Ergebnis, History, Health), Validierungsfehler, OIDC-Login-Pfad (angemeldet/abgelehnt), i18n EN/DE, LiveView-Interaktion.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Frontend-Tests decken API, Auth und i18n ab
- [x] #2 mix test ist grün (Exit 0)
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T16:16:45Z

---

Start: Frontend (Merge d09b4e0) ist auf main; prover schreibt Frontend-Tests in Worktree M13-task-85.4.2-frontend-tests.

---

author: orchestrator
created: 2026-12-28T16:45:53Z

---

Erledigt in Commit b48d295 (Role: prover, Task: TASK-85.4.2; rebased auf e73f3ee): 13 Testdateien unter apps/frontend/test (test_helper, 5 Support-Module, 7 Testdateien: API, OIDC/Auth, i18n, LiveView). Lokal gegen temporaere PostgreSQL-16-/Redis-7-Container: compile --warnings-as-errors, format check, mix test Exit 0 mit 182 Tests (Calc 70, Backend 37, Frontend 75), ecto.create/migrate Exit 0. PR #157 gemergt als a11b87a; alle Checks gruen, CI ExUnit 182 Tests (Frontend 75, Backend 37, Calc 70).

---
<!-- COMMENTS:END -->
