---
id: TASK-85.3.1
title: >-
  Restart v2: Backend-Service (gRPC 50051, Ecto calculations, Redis Streams)
  implementieren
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:53:16Z'
updated_date: '2026-12-28T16:07:56Z'
field_updated_at:
  status: '2026-12-28T16:07:56.395Z'
  content: '2026-12-28T16:07:56.395Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.2.1
references:
  - docs/architecture.md
  - docs/SPECS.md
parent_task_id: TASK-85.3
type: feature
ordinal: 129000
workflow_history:
  - at: '2026-12-28T14:53:17Z'
    status: To Do
  - at: '2026-12-28T15:43:03Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
  - at: '2026-12-28T15:56:58Z'
    from: Done
    status: In Progress
  - at: '2026-12-28T16:07:56Z'
    from: In Progress
    status: Done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Backend-App gemäß docs/architecture.md Abschnitt 5/6 und docs/SPECS.md implementieren: gRPC-Server calculator.v1.Backend (Calculate, Validate, GetResult, History) auf Port 50051, Eingabevalidierung, Ecto-Repo Backend.Repo mit Tabelle calculations (id, user_id, status pending/completed/failed, Ergebnis, Fehler, Zeitstempel) samt Migration, Versand an den zuständigen calc_*-Service, Ergebnis-/Fehler-Persistenz, Publish des abgeschlossenen Ergebnisses auf einen Redis Stream, Grenzen aus SPECS (16 Worker, 128 pending, 503).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Backend beantwortet Calculate, Validate, GetResult und History auf Port 50051 und persistiert calculations in PostgreSQL
- [x] #2 Ergebnisse werden auf dem Redis Stream veröffentlicht; Fehlerpfade setzen failed mit Fehlertext
- [x] #3 mix ecto.create/migrate -r Backend.Repo und mix compile sind grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:43:03Z

---

Erledigt in Commit ee581a4 (Role: smith, Task: TASK-85.3.1): Backend.Repo, Backend.Calculation + drei Migrationen (user_id, Status-Constraint, Indizes), Backend.Validation, Backend.Calculations, Backend.Job, Backend.Calculator (gRPC-Dispatch CALC_*_HOST/PORT, lokaler Fallback, x-correlation-id), Backend.Server (Workerpool 16/128, 503), Backend.Grpc.BackendServer (50051), Backend.Redis/RedisConnection (XADD calculations:results MAXLEN ~10000), Backend.Telemetry. Lokal compile --warnings-as-errors, format check, 70 Calc-Tests und Smoke-Checks Exit 0. PR #149 gemergt als 13cb9a0; alle Checks gruen, CI-Schritt Prepare test database lief (mix ecto.create/migrate -r Backend.Repo, Migration 20261219020000). Integrationstests folgen in TASK-85.3.2.

---

author: orchestrator
created: 2026-12-28T15:56:58Z

---

Befund aus TASK-85.3.2 (prover, Commit 4ae67ed, 35/37 Backend-Tests gruen): (F1) Backend.Server.calculate/1 mit %Backend.Job{left: 6, right: 7} (Job-Typ integer) wird mit 'left must be an integer string' abgelehnt; (F2) Backend.Calculations.to_map/1 liefert user_id nicht, daher GetResult.user_id und History-Berechnungen user_id leer. Task wieder auf In Progress; smith behebt beides in eigenem Fix-Branch.

---

author: orchestrator
created: 2026-12-28T16:07:56Z

---

F1/F2-Fix in Commit 9a32ed5 (Role: smith, Task: TASK-85.3.1): Integer-Operanden in Backend.Server vor Validierung normalisiert, user_id in Backend.Calculations.to_map/1; PR #152 gemergt als ce38de2; alle Checks gruen. Task wieder Done.

---
<!-- COMMENTS:END -->
