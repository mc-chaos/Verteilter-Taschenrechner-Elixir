---
id: TASK-85.5
title: '[story] Restart v2: Betrieb — Config, Compose, Container und Observability'
status: To Do
assignee:
  - warden
created_date: '2026-12-28T14:51:48Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Betriebsartefakte neu aufbauen: config/ (runtime/config/test), container/, podman-compose.yml (Postgres 16, Redis 7, Rauthy, step-ca, nginx TLS 8120, OTel Collector), produktspezifische Skripte (db-backup/restore, acceptance, rauthy-bootstrap, step-ca-init) und CI-Schritte für Elixir reaktivieren.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Config, Container und Compose entsprechen docs/architecture.md Abschnitt 7 und docs/observability.md
- [ ] #2 Produktskripte sind wiederhergestellt und shellcheck-konform
- [ ] #3 CI führt Mix-/ExUnit-Schritte wieder aus und ist grün
<!-- AC:END -->
