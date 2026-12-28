---
id: TASK-88.1.1.1
title: Regressionstests zu Review-Befunden F1/F2/F5/F6/F7 schreiben
status: Done
assignee:
  - '@prover'
created_date: '2026-12-28T18:00:02Z'
updated_date: '2026-12-28T18:30:39Z'
field_updated_at:
  status: '2026-12-28T18:30:39.178Z'
  content: '2026-12-28T18:30:39.178Z'
labels: []
milestone: m-13
dependencies: []
references:
  - apps/backend/test
  - apps/frontend/test
parent_task_id: TASK-88.1.1
type: task
ordinal: 141000
workflow_history:
  - at: '2026-12-28T18:00:02Z'
    status: To Do
  - at: '2026-12-28T18:00:41Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T18:30:39Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Prover schreibt Regressionstests fuer paladin-Befunde: F1 GetResult-Fremdzugriff (404), F5 Positions-/Operator-Umgehung abgelehnt, F6 keine internen Fehlerdetails an API-Clients (Validierungsmeldungen erhalten), F7 Nicht-String-JSON/Query 400 statt 500, F2 falls testbar Fail-closed bei Platzhalter-Secret. Rot-Nachweis vor Fix, gruen nach Merge der Fixes.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Regressionstests liegen unter apps/backend/test bzw. apps/frontend/test und sind nach den Fixes gruen
- [x] #2 Rot-Nachweis auf Stand vor den Fixes und Gruen-Nachweis auf Fix-Stand belegt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T18:00:41Z

---

Start: prover schreibt Regressionstests F1/F5/F6/F7 (F2 falls testbar) in Worktree M13-task-88.1.1-prover und belegt Rot-Stand auf ace5656.

---

author: orchestrator
created: 2026-12-28T18:25:02Z

---

Regressionstests fertig: Commit 10a04a4 (rebase auf 25f2cd6, Role: prover, Task: TASK-88.1.1.1), 7 neue Faelle in apps/backend/test/integration/grpc_backend_server_test.exs und apps/frontend/test/frontend/api_controller_test.exs. Rot auf ace5656 belegt (Backend 2 Fehler, Frontend 5 Fehler); gruen auf 25f2cd6: mix format Exit 0, mix compile --warnings-as-errors Exit 0, mix test 189 passed (backend 39, frontend 80, calc 70).

---

author: orchestrator
created: 2026-12-28T18:30:39Z

---

Erledigt: Regressionstests Commit 10a04a4 + Fix 62b9a33 (Role: prover, Task: TASK-88.1.1.1), 7 neue Faelle in apps/backend/test/integration/grpc_backend_server_test.exs und apps/frontend/test/frontend/api_controller_test.exs (F6-Test nutzt geschlossenen ephemeren Port statt 50052). Rot auf ace5656 belegt; gruen auf 25f2cd6 inkl. CI-aequivalentem Lauf ohne CALC_*-Env: mix format Exit 0, mix compile --warnings-as-errors Exit 0, mix test 189 passed (backend 39, frontend 80, calc 70). PR #164 gemergt als d462dc7; CI alle Checks gruen (ExUnit 49s).

---
<!-- COMMENTS:END -->
