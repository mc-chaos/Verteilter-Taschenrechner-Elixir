---
id: TASK-85.1.4
title: >-
  Restart v2: Doku-Links auf gelöschte Pfade bereinigen und docs/PROJECT.md auf
  M13 aktualisieren
status: Done
assignee:
  - chronicler
created_date: '2026-12-28T14:52:25Z'
updated_date: '2026-12-28T15:04:07Z'
field_updated_at:
  status: '2026-12-28T15:04:07.791Z'
  content: '2026-12-28T15:04:07.791Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/PROJECT.md
parent_task_id: TASK-85.1
type: docs
ordinal: 125000
workflow_history:
  - at: '2026-12-28T14:52:26Z'
    status: To Do
  - at: '2026-12-28T15:04:07Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Die Markdown-Links auf gelöschte Produktpfade entfernen bzw. in Inline-Code wandeln: docs/architecture.md (scripts/db-backup.sh, scripts/db-restore.sh), docs/SPECS.md (ebenso), docs/observability.md (ebenso), docs/adr/ADR-0005-otel-otlp-and-compose-topology.md (../../config/runtime.exs). Zudem docs/PROJECT.md Abschnitt 11: M13 Restart v2 als aktiv eintragen und M9/M10/M11/M12-Status korrigieren (M12 abgeschlossen/archiviert). check-docs.sh --strict und lychee-äquivalente Linkprüfung müssen grün sein.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Keine Markdown-Links auf gelöschte Pfade mehr; scripts/check-docs.sh --strict grün
- [x] #2 docs/PROJECT.md Meilenstein-Tabelle führt M13 als aktiv, M12 als abgeschlossen/archiviert
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:04:07Z

---

Erledigt auf dem Restart-Branch M13/task-85.1-restart-v2-delete-software, Commit d9d68d2 (Role: governance, Task: TASK-85.1.4): Doku-Links auf gelöschte Pfade in architecture.md, SPECS.md, observability.md, ADR-0005 in Inline-Code gewandelt; docs/PROJECT.md: M9-M11 abgeschlossen, M12 archiviert, M13 aktiv (TASK-85). Link-Check grün. PR #141 gemergt als e9ad886.

---
<!-- COMMENTS:END -->
