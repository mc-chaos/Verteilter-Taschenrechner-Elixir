---
id: TASK-85.3
title: '[story] Restart v2: Backend — Persistenz und Queue'
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:51:25Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Backend-Service (gRPC 50051: Calculate, Validate, GetResult, History) mit PostgreSQL-Tabelle calculations (inkl. user_id), Status pending/completed/failed, Redis-Streams-Publish und Integrationstests neu aufbauen gemäß docs/architecture.md Abschnitt 5/6 und docs/SPECS.md.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Backend erfüllt gRPC-Vertrag auf Port 50051 und schreibt/liest calculations in PostgreSQL
- [ ] #2 Redis-Stream-Publish und Fehlerpfade (pending/completed/failed) sind implementiert
- [ ] #3 Backend-Integrationstests gegen PostgreSQL/Redis sind grün
<!-- AC:END -->
