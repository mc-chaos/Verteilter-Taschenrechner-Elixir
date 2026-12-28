---
id: TASK-85.3.2
title: 'Restart v2: Backend-Integrationstests gegen PostgreSQL und Redis schreiben'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:53:20Z'
updated_date: '2026-12-28T16:07:56Z'
field_updated_at:
  status: '2026-12-28T16:07:56.359Z'
  content: '2026-12-28T16:07:56.359Z'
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
  - at: '2026-12-28T15:46:44Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T16:07:56Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Integrationstests unter apps/backend/test: gRPC-Endpunkte (Calculate/Validate/GetResult/History), Statusübergänge pending/completed/failed, Persistenz in calculations, Redis-Stream-Publish, Validierungs- und Grenzfälle (ungültige Operanden, Division durch Null, pending-Limit 503).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Integrationstests decken gRPC-Endpunkte, Statusübergänge und Fehlerfälle ab
- [x] #2 mix test ist grün gegen PostgreSQL 16 und Redis 7 (Exit 0)
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:46:44Z

---

Start: Backend (Merge 13cb9a0), config inkl. test.exs-Import und CI-DB-Guard-Entfernung (Merge e1438c9) sind auf main. prover schreibt Integrationstests in Worktree M13-task-85.3.2-backend-tests gegen PostgreSQL 16 und Redis 7.

---

author: orchestrator
created: 2026-12-28T16:07:56Z

---

Erledigt in Commit cbafc6f (Role: prover, Task: TASK-85.3.2; rebased auf ce38de2): apps/backend/test/test_helper.exs + vier Integrationstestdateien (grpc_backend_server, backend_persistence, backend_redis, backend_server). Lokal gegen temporaere PostgreSQL-16-/Redis-7-Container: ecto.create/migrate Exit 0, mix test Exit 0 mit 107 Tests (Backend 37/37, Calc 70), format check Exit 0. PR #153 gemergt als d479601; alle Checks gruen, CI Prepare test database lief (Migration 20261219020000, Backend 37 passed, gesamt 107).

---
<!-- COMMENTS:END -->
