---
id: TASK-88.1.1.3
title: Review-Befunde F1/F2/F5/F6/F7 in Backend/Frontend beheben
status: Done
assignee:
  - '@smith'
created_date: '2026-12-28T18:00:02Z'
updated_date: '2026-12-28T18:24:14Z'
field_updated_at:
  status: '2026-12-28T18:24:14.385Z'
  content: '2026-12-28T18:24:14.385Z'
labels: []
milestone: m-13
dependencies: []
references:
  - apps/backend/lib/backend/grpc/backend_server.ex
  - apps/backend/lib/backend/server.ex
  - apps/frontend/lib/frontend/api_controller.ex
  - apps/frontend/lib/frontend/application.ex
parent_task_id: TASK-88.1.1
type: bug
ordinal: 143000
workflow_history:
  - at: '2026-12-28T18:00:03Z'
    status: To Do
  - at: '2026-12-28T18:00:40Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T18:24:14Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3, 4, 5]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Befunde aus paladin-Review TASK-88.1.1: F1 High Ownership-Check GetResult (IDOR); F5 Low Operator-Whitelist/Positionsraten in Backend.Server; F6 Low interne Fehlerdetails an API-Clients; F7 Low Nicht-String-JSON/Query-Werte 500; F2 Medium Fail-closed bei Platzhalter-Secrets in Frontend-Application/Endpoint.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 F1 Ownership-Check in GetResult filtert nach user_id (PDR-0005) und liefert fremde Eintraege als nicht gefunden
- [x] #2 F5 Positionsraten im gRPC-Pfad entfernt; ungueltige Eingaben werden abgelehnt
- [x] #3 F6 Interne Fehlerdetails werden geloggt, Clients erhalten generische Fehlermeldungen; Validierungsmeldungen bleiben erhalten
- [x] #4 F7 Nicht-String-Werte in JSON/Query liefern 400 statt 500
- [x] #5 F2 Frontend verweigert Start bei Platzhalter/zu kurzem Secret; mix test bleibt gruen
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T18:00:40Z

---

Start: smith behebt F1/F2/F5/F6/F7 in Worktree M13-task-88.1.1-smith.

---

author: orchestrator
created: 2026-12-28T18:24:14Z

---

Erledigt in Commit 87d4c5d (rebase 6685e66, Role: smith, Task: TASK-88.1.1.3): F1 Calculations.get/2 mit Owner-Filter + BackendServer.get_result + Admin-konsistenter API-Owner; F5 Positionsraten in Backend.Server entfernt; F6 generische Client-Fehler + Details-Logging mit Korrelations-ID, Validierungsmeldungen erhalten; F7 sichere Skalarbehandlung in API/LiveView/BackendClient, Query-Map -> 400; F2 Frontend fail-closed bei Platzhalter/zu kurzem Secret/Salt. Validiert: format, compile --warnings-as-errors, mix test 182 passed. PR #163 gemergt als 25f2cd6; CI gruen (ExUnit 46s).

---
<!-- COMMENTS:END -->
