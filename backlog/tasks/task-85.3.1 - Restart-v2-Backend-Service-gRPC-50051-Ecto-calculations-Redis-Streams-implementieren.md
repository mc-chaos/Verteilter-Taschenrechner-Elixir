---
id: TASK-85.3.1
title: >-
  Restart v2: Backend-Service (gRPC 50051, Ecto calculations, Redis Streams)
  implementieren
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:53:16Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Backend-App gemäß docs/architecture.md Abschnitt 5/6 und docs/SPECS.md implementieren: gRPC-Server calculator.v1.Backend (Calculate, Validate, GetResult, History) auf Port 50051, Eingabevalidierung, Ecto-Repo Backend.Repo mit Tabelle calculations (id, user_id, status pending/completed/failed, Ergebnis, Fehler, Zeitstempel) samt Migration, Versand an den zuständigen calc_*-Service, Ergebnis-/Fehler-Persistenz, Publish des abgeschlossenen Ergebnisses auf einen Redis Stream, Grenzen aus SPECS (16 Worker, 128 pending, 503).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Backend beantwortet Calculate, Validate, GetResult und History auf Port 50051 und persistiert calculations in PostgreSQL
- [ ] #2 Ergebnisse werden auf dem Redis Stream veröffentlicht; Fehlerpfade setzen failed mit Fehlertext
- [ ] #3 mix ecto.create/migrate -r Backend.Repo und mix compile sind grün
<!-- AC:END -->
