---
id: TASK-85.1
title: '[story] Restart v2: Software-Artefakte löschen'
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:51:05Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2 Schritt 2: Auf einem Restart-Branch alle Software-Artefakte des Taschenrechners löschen (apps, config, container, test, mix.exs, mix.lock, .formatter.exs, podman-compose.yml, produktspezifische Skripte). Erhalten bleiben Doku, ADRs/PDRs, README, AGENTS.md, Workflow-/Pipeline-Vorgaben, Backlog-Basis, generische Werkzeuge, examples/ und tests/unit. Rollengetrennte Commits (smith, warden, prover), Doku-Linkbereinigung (chronicler) und CI-Anpassung für den code-losen Zwischenstand.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Alle Produktartefakte sind auf dem Restart-Branch gelöscht und rollengetrennt committet
- [ ] #2 Doku-Links auf gelöschte Pfade sind bereinigt, docs/PROJECT.md führt M13 als aktiven Meilenstein
- [ ] #3 Restart-Branch ist per PR mit grünen Checks und --no-ff gemergt
<!-- AC:END -->
