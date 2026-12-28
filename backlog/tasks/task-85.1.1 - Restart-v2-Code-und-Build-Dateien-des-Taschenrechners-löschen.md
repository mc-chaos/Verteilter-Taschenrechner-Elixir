---
id: TASK-85.1.1
title: 'Restart v2: Code und Build-Dateien des Taschenrechners löschen'
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:52:11Z'
updated_date: '2026-12-28T15:03:57Z'
field_updated_at:
  status: '2026-12-28T15:03:57.029Z'
  content: '2026-12-28T15:03:57.029Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/architecture.md
parent_task_id: TASK-85.1
type: chore
ordinal: 122000
workflow_history:
  - at: '2026-12-28T14:52:12Z'
    status: To Do
  - at: '2026-12-28T14:54:44Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T15:03:57Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Auf dem Restart-Branch apps/** (7 Apps inkl. Tests, priv, proto), mix.exs, mix.lock, .formatter.exs und src/ löschen. Generische Dateien (examples/, tests/unit, VERSION, docs, backlog) bleiben. Nachweis: git diff --stat, leere Pfade, Baum enthält nur Doku/Werkzeuge.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 apps/, mix.exs, mix.lock, .formatter.exs und src/ sind im Commit gelöscht
- [x] #2 Commit trägt Role: smith und Task:-Trailer; git diff --stat belegt nur Löschungen dieser Pfade
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Restart-Branch M13/task-85.1-restart-v2-delete-software (Worktree worktrees/M13-task-85.1-restart-v2-delete-software). Schritt 1 von 4 der Lösch-Story: smith löscht apps/, mix.exs, mix.lock, .formatter.exs, src/ per git rm und committet mit Role: smith, Task: TASK-85.1.1. Danach warden (85.1.2), prover (85.1.3), chronicler (85.1.4) sequenziell im selben Worktree.
<!-- SECTION:PLAN:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:03:57Z

---

Erledigt auf dem Restart-Branch M13/task-85.1-restart-v2-delete-software, Commit f782bcd (Role: smith, Task: TASK-85.1.1): 114 Dateien gelöscht (apps/ mit 7 Apps = 105 Dateien, mix.exs, mix.lock, .formatter.exs, src/.gitkeep). PR #141 gemergt als e9ad886; alle Checks grün (ExUnit-Schritte durch ci.yml-Guard übersprungen).

---
<!-- COMMENTS:END -->
