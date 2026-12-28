---
id: TASK-87.1.1
title: 'Restart v2: README, CHANGELOG und docs/*.md an den Neuaufbau anpassen'
status: Done
assignee:
  - chronicler
created_date: '2026-12-28T14:53:49Z'
updated_date: '2026-12-28T16:33:43Z'
field_updated_at:
  status: '2026-12-28T16:33:43.137Z'
  content: '2026-12-28T16:33:43.137Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.5.1
references:
  - README.md
  - CHANGELOG.md
  - docs/PROJECT.md
parent_task_id: TASK-87.1
type: docs
ordinal: 136000
workflow_history:
  - at: '2026-12-28T14:53:49Z'
    status: To Do
  - at: '2026-12-28T16:16:45Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T16:33:43Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Nach dem Neuaufbau README.md (Voraussetzungen, Start, Befehle), CHANGELOG.md (Keep a Changelog, Eintrag für Restart v2), docs/PROJECT.md (Meilenstein-Tabelle, Technikstand) und betroffene docs/*.md an den tatsächlichen Stand anpassen. Nur belegte Angaben; keine erfundenen Pfade oder Versionen.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 README.md und CHANGELOG.md beschreiben den neu aufgebauten Stand
- [x] #2 docs/PROJECT.md und betroffene docs/*.md sind aktualisiert; scripts/check-docs.sh --strict ist grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T16:16:45Z

---

Start: Frontend (Merge d09b4e0) und Betriebsartefakte sind auf main; chronicler aktualisiert Doku in Worktree M13-task-87.1.1-docs.

---

author: orchestrator
created: 2026-12-28T16:33:43Z

---

Erledigt in Commit 75e201a (Role: governance/chronicler, Task: TASK-87.1.1): README.md, CHANGELOG.md, docs/PROJECT.md, docs/{SPECS,abnahme,architecture,index,lsp,observability,quality,security,task-management,testing}.md an M13-Stand angepasst (Apps, Ports 8120/8443/50051-50055, Images, 107 Tests, Skripte, OTel-Umfang; Frontend-/E2E-Tests als ausstehend markiert). scripts/check-docs.sh --strict Exit 0 (600 Links/Anker), lychee 237 OK. PR #155 gemergt als d71870a; alle Checks gruen.

---
<!-- COMMENTS:END -->
