---
id: TASK-90
title: >-
  Skill project-manager-backlog auf Backlog-CLI 2.0.4 aktualisieren (Workroot
  TASK-5)
status: Done
assignee:
  - '@chronicler'
created_date: '2026-12-28T20:14:22Z'
updated_date: '2026-12-28T20:19:09Z'
field_updated_at:
  status: '2026-12-28T20:19:09.838Z'
  content: '2026-12-28T20:19:09.838Z'
labels: []
dependencies: []
references:
  - docs/skills-review.md
  - scripts/backlog.sh
type: chore
ordinal: 145000
workflow_history:
  - at: '2026-12-28T20:14:23Z'
    status: To Do
  - at: '2026-12-28T20:14:32Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T20:19:09Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-5: Der Skill .agents/skills/project-manager-backlog/SKILL.md wurde im Workroot und in _tpl_Project auf den Stand der Backlog-CLI 2.0.4 aktualisiert (_tpl_Project main ee06eb6, PR #44). Die Fassung enthaelt u. a. Ablage-Regeln (Task/Q&A/Doc/Decision/Draft), Suche/Filter/Paging/JSON/Flow/Statistics, Task-Erstellung/Ausfuehrung/Finalisierung, Records/Lifecycle (doc/decision/drafts/archive/restore/delete/workspace --project), korrigierte Befehle und den Wrapper-Abschnitt scripts/backlog.sh. Projekt uebernimmt die Fassung read-only aus _tpl_Project und behaelt projektspezifische Zusaetze sowie den Wrapper-Abschnitt; CHANGELOG und Skill-Review-Register werden nachgezogen.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 SKILL.md entspricht der Fassung aus _tpl_Project ee06eb6 (CLI 2.0.4); Wrapper-Abschnitt scripts/backlog.sh und projektspezifische Zusaetze sind erhalten
- [x] #2 CHANGELOG-Eintrag und docs/skills-review.md sind aktualisiert
- [x] #3 scripts/skills-review-check.sh --strict und scripts/check-docs.sh --strict sind gruen; Worktree/PR/Merge/Sync 0 0 sind erledigt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T20:14:32Z

---

Start: Workroot TASK-5; chronicler aktualisiert .agents/skills/project-manager-backlog/SKILL.md auf Backlog-CLI 2.0.4 (_tpl_Project ee06eb6), ergaenzt CHANGELOG und docs/skills-review.md in Worktree M13-task-90-backlog-skill.

---

author: orchestrator
created: 2026-12-28T20:19:09Z

---

Erledigt in Commit 07ed208 (Role: governance, Task: TASK-90): .agents/skills/project-manager-backlog/SKILL.md auf Template _tpl_Project ee06eb6 (Backlog-CLI 2.0.4, 578 Zeilen; Hash identisch) aktualisiert, Wrapper-Abschnitt scripts/backlog.sh und --ac-Kommaregel enthalten; docs/skills-review.md Zeile aktualisiert (2026-12-28, Backlog-CLI 2.0.4/ee06eb6); CHANGELOG-Eintrag ergaenzt. Checks: skills-review-check.sh --strict Exit 0 (74 Skills konsistent), check-docs.sh --strict Exit 0 (624 Links/Anker). PR #167 gemergt als 4bcb3f3; CI-Checks alle gruen.

---
<!-- COMMENTS:END -->
