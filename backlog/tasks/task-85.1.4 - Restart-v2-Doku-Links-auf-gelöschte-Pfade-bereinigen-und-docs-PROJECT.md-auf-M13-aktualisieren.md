---
id: TASK-85.1.4
title: >-
  Restart v2: Doku-Links auf gelöschte Pfade bereinigen und docs/PROJECT.md auf
  M13 aktualisieren
status: To Do
assignee:
  - chronicler
created_date: '2026-12-28T14:52:25Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Die Markdown-Links auf gelöschte Produktpfade entfernen bzw. in Inline-Code wandeln: docs/architecture.md (scripts/db-backup.sh, scripts/db-restore.sh), docs/SPECS.md (ebenso), docs/observability.md (ebenso), docs/adr/ADR-0005-otel-otlp-and-compose-topology.md (../../config/runtime.exs). Zudem docs/PROJECT.md Abschnitt 11: M13 Restart v2 als aktiv eintragen und M9/M10/M11/M12-Status korrigieren (M12 abgeschlossen/archiviert). check-docs.sh --strict und lychee-äquivalente Linkprüfung müssen grün sein.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Keine Markdown-Links auf gelöschte Pfade mehr; scripts/check-docs.sh --strict grün
- [ ] #2 docs/PROJECT.md Meilenstein-Tabelle führt M13 als aktiv, M12 als abgeschlossen/archiviert
<!-- AC:END -->
