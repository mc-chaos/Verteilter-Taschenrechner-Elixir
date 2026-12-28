---
id: TASK-85.3
title: '[story] Restart v2: Backend — Persistenz und Queue'
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:51:25Z'
updated_date: '2026-12-28T16:07:56Z'
field_updated_at:
  status: '2026-12-28T16:07:56.272Z'
  content: '2026-12-28T16:07:56.272Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/architecture.md
  - docs/SPECS.md
parent_task_id: TASK-85
type: task
ordinal: 116000
workflow_history:
  - at: '2026-12-28T14:51:26Z'
    status: To Do
  - at: '2026-12-28T16:07:56Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Backend-Service (gRPC 50051: Calculate, Validate, GetResult, History) mit PostgreSQL-Tabelle calculations (inkl. user_id), Status pending/completed/failed, Redis-Streams-Publish und Integrationstests neu aufbauen gemäß docs/architecture.md Abschnitt 5/6 und docs/SPECS.md.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Backend erfüllt gRPC-Vertrag auf Port 50051 und schreibt/liest calculations in PostgreSQL
- [x] #2 Redis-Stream-Publish und Fehlerpfade (pending/completed/failed) sind implementiert
- [x] #3 Backend-Integrationstests gegen PostgreSQL/Redis sind grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T16:07:56Z

---

Story abgeschlossen: 85.3.1 (Backend-Service, PR #149 + Fix-PR #152) und 85.3.2 (Backend-Integrationstests, PR #153) Done; Merge-Commits 13cb9a0, ce38de2, d479601; CI mit Prepare test database und 107 Tests gruen.

---
<!-- COMMENTS:END -->
