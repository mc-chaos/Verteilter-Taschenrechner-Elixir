---
id: TASK-85.4
title: '[story] Restart v2: Frontend — LiveView, API, Auth und i18n'
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:51:39Z'
updated_date: '2026-12-28T16:45:53Z'
field_updated_at:
  status: '2026-12-28T16:45:53.383Z'
  content: '2026-12-28T16:45:53.383Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/architecture.md
  - docs/SPECS.md
parent_task_id: TASK-85
type: task
ordinal: 117000
workflow_history:
  - at: '2026-12-28T14:51:39Z'
    status: To Do
  - at: '2026-12-28T16:45:53Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Frontend-App mit Phoenix LiveView und HTTP/JSON-API neu aufbauen: Eingabe zweier Integer-Operanden und Operator, 202/UUID-Antwort, Ergebnis/History/Health, gRPC-Client zum Backend, OIDC-Anmeldung über Rauthy, EN/DE-Umschalter (Default EN), OTel/OTLP-Export.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Frontend bietet LiveView und HTTP/JSON-API gemäß docs/SPECS.md und docs/architecture.md
- [x] #2 OIDC-Login über Rauthy, EN/DE-Umschalter und OTel-Export sind implementiert
- [x] #3 Frontend-Tests (Controller/API, Auth, i18n) sind grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T16:45:53Z

---

Story abgeschlossen: TASK-85.4.1 (Frontend, PR #154 + Fix-PR #156) und TASK-85.4.2 (Frontend-Tests, PR #157) Done; Merge-Commits d09b4e0, e73f3ee, a11b87a; 182 Tests gruen.

---
<!-- COMMENTS:END -->
