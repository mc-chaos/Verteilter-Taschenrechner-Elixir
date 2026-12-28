---
id: TASK-85.5.1
title: >-
  Restart v2: Betriebsartefakte wiederherstellen (config, container, Compose,
  Skripte, CI)
status: To Do
assignee:
  - warden
created_date: '2026-12-28T14:53:35Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.2.1
references:
  - docs/architecture.md
  - docs/observability.md
parent_task_id: TASK-85.5
type: chore
ordinal: 133000
workflow_history:
  - at: '2026-12-28T14:53:36Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Betriebsartefakte des neu aufgebauten Taschenrechners anlegen: config/ (config.exs, runtime.exs, test.exs), container/, podman-compose.yml mit Postgres 16, Redis 7, Rauthy, step-ca, nginx TLS auf 8120 und OTel Collector gemäß docs/architecture.md Abschnitt 7; produktspezifische Skripte scripts/acceptance.sh, db-backup.sh, db-restore.sh, rauthy-bootstrap.sh, step-ca-init.sh neu anlegen; die in TASK-85.1.2 eingeführte CI-Bedingung (Mix-Schritte nur wenn mix.exs existiert) wieder entfernen, damit CI Mix/ExUnit wieder ausführt.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 config/, container/, podman-compose.yml und die fünf Produktskripte entsprechen docs/architecture.md und docs/observability.md und sind shellcheck-konform
- [ ] #2 ci.yml führt Mix-Schritte wieder bedingungslos aus; CI ist grün
<!-- AC:END -->
