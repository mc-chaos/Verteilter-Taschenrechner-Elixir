---
id: TASK-85.3.2
title: 'Restart v2: Backend-Integrationstests gegen PostgreSQL und Redis schreiben'
status: To Do
assignee:
  - prover
created_date: '2026-12-28T14:53:20Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.3.1
references:
  - docs/testing.md
  - docs/SPECS.md
parent_task_id: TASK-85.3
type: task
ordinal: 130000
workflow_history:
  - at: '2026-12-28T14:53:21Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Integrationstests unter apps/backend/test: gRPC-Endpunkte (Calculate/Validate/GetResult/History), Statusübergänge pending/completed/failed, Persistenz in calculations, Redis-Stream-Publish, Validierungs- und Grenzfälle (ungültige Operanden, Division durch Null, pending-Limit 503).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Integrationstests decken gRPC-Endpunkte, Statusübergänge und Fehlerfälle ab
- [ ] #2 mix test ist grün gegen PostgreSQL 16 und Redis 7 (Exit 0)
<!-- AC:END -->
