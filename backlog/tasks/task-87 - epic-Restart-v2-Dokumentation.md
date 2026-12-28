---
id: TASK-87
title: '[epic] Restart v2: Dokumentation'
status: Done
assignee:
  - chronicler
created_date: '2026-12-28T14:50:53Z'
updated_date: '2026-12-28T17:59:01Z'
field_updated_at:
  status: '2026-12-28T17:59:01.059Z'
  content: '2026-12-28T17:59:01.059Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/PROJECT.md
  - README.md
priority: high
type: task
ordinal: 112000
workflow_history:
  - at: '2026-12-28T14:50:54Z'
    status: To Do
  - at: '2026-12-28T17:59:01Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Dokumentations-Epic des Restarts. Hält docs/PROJECT.md (Meilenstein-Tabelle), README.md, CHANGELOG.md und betroffene docs/*.md mit dem neu aufgebauten Stand aktuell.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Doku-Links auf gelöschte Pfade sind bereinigt und docs/PROJECT.md führt M13 als aktiven Meilenstein
- [x] #2 README.md, CHANGELOG.md und betroffene docs/*.md sind nach dem Neuaufbau aktualisiert
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T17:59:01Z

---

Erledigt: Doku-PRs #155 (d71870a) und #161 (ace5656/794e027): README, CHANGELOG, PROJECT (M13 aktiv), testing.md/abnahme.md/nachweise/TASK-86.1.2.md und betroffene docs/*.md aktualisiert; check-docs --strict Exit 0 (611 Links/Anker).

---
<!-- COMMENTS:END -->
