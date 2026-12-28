---
id: TASK-85.5
title: '[story] Restart v2: Betrieb — Config, Compose, Container und Observability'
status: Done
assignee:
  - warden
created_date: '2026-12-28T14:51:48Z'
updated_date: '2026-12-28T16:07:56Z'
field_updated_at:
  status: '2026-12-28T16:07:56.320Z'
  content: '2026-12-28T16:07:56.320Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/architecture.md
  - docs/observability.md
parent_task_id: TASK-85
type: task
ordinal: 118000
workflow_history:
  - at: '2026-12-28T14:51:48Z'
    status: To Do
  - at: '2026-12-28T16:07:56Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Betriebsartefakte neu aufbauen: config/ (runtime/config/test), container/, podman-compose.yml (Postgres 16, Redis 7, Rauthy, step-ca, nginx TLS 8120, OTel Collector), produktspezifische Skripte (db-backup/restore, acceptance, rauthy-bootstrap, step-ca-init) und CI-Schritte für Elixir reaktivieren.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Config, Container und Compose entsprechen docs/architecture.md Abschnitt 7 und docs/observability.md
- [x] #2 Produktskripte sind wiederhergestellt und shellcheck-konform
- [x] #3 CI führt Mix-/ExUnit-Schritte wieder aus und ist grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T16:07:56Z

---

Story abgeschlossen: 85.5.1 (Betriebsartefakte, PR #147, Follow-up PR #151) und 85.5.2 (CI-DB-Guard, spaeter durch PR #151 entfernt) Done; Merge-Commits c51aa82, e1438c9; CI Mix-/ExUnit-Schritte laufen gruen.

---
<!-- COMMENTS:END -->
