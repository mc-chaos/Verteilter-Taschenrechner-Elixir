---
id: TASK-85.1
title: '[story] Restart v2: Software-Artefakte löschen'
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:51:05Z'
updated_date: '2026-12-28T15:04:12Z'
field_updated_at:
  status: '2026-12-28T15:04:12.877Z'
  content: '2026-12-28T15:04:12.877Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/architecture.md
parent_task_id: TASK-85
type: task
ordinal: 114000
workflow_history:
  - at: '2026-12-28T14:51:06Z'
    status: To Do
  - at: '2026-12-28T15:04:12Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2 Schritt 2: Auf einem Restart-Branch alle Software-Artefakte des Taschenrechners löschen (apps, config, container, test, mix.exs, mix.lock, .formatter.exs, podman-compose.yml, produktspezifische Skripte). Erhalten bleiben Doku, ADRs/PDRs, README, AGENTS.md, Workflow-/Pipeline-Vorgaben, Backlog-Basis, generische Werkzeuge, examples/ und tests/unit. Rollengetrennte Commits (smith, warden, prover), Doku-Linkbereinigung (chronicler) und CI-Anpassung für den code-losen Zwischenstand.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Alle Produktartefakte sind auf dem Restart-Branch gelöscht und rollengetrennt committet
- [x] #2 Doku-Links auf gelöschte Pfade sind bereinigt, docs/PROJECT.md führt M13 als aktiven Meilenstein
- [x] #3 Restart-Branch ist per PR mit grünen Checks und --no-ff gemergt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:04:12Z

---

Story abgeschlossen: alle vier Teil-Tasks (85.1.1 smith, 85.1.2 warden, 85.1.3 prover, 85.1.4 governance) erledigt auf M13/task-85.1-restart-v2-delete-software; PR #141 gemergt als e9ad886, alle Checks grün, main/origin/main synchron (0 0).

---
<!-- COMMENTS:END -->
