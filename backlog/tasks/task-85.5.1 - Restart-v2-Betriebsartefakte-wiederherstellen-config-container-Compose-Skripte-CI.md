---
id: TASK-85.5.1
title: >-
  Restart v2: Betriebsartefakte wiederherstellen (config, container, Compose,
  Skripte, CI)
status: Done
assignee:
  - warden
created_date: '2026-12-28T14:53:35Z'
updated_date: '2026-12-28T15:40:13Z'
field_updated_at:
  status: '2026-12-28T15:40:13.267Z'
  content: '2026-12-28T15:40:13.267Z'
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
  - at: '2026-12-28T15:40:13Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Betriebsartefakte des neu aufgebauten Taschenrechners anlegen: config/ (config.exs, runtime.exs, test.exs), container/, podman-compose.yml mit Postgres 16, Redis 7, Rauthy, step-ca, nginx TLS auf 8120 und OTel Collector gemäß docs/architecture.md Abschnitt 7; produktspezifische Skripte scripts/acceptance.sh, db-backup.sh, db-restore.sh, rauthy-bootstrap.sh, step-ca-init.sh neu anlegen; die in TASK-85.1.2 eingeführte CI-Bedingung (Mix-Schritte nur wenn mix.exs existiert) wieder entfernen, damit CI Mix/ExUnit wieder ausführt.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 config/, container/, podman-compose.yml und die fünf Produktskripte entsprechen docs/architecture.md und docs/observability.md und sind shellcheck-konform
- [x] #2 ci.yml führt Mix-Schritte wieder bedingungslos aus; CI ist grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:40:13Z

---

Erledigt in Commit 667ec02 + 443ae4c (Role: warden, Task: TASK-85.5.1; Branch nach Rebase auf df4838a/f61cb02): config/{config.exs,runtime.exs,test.exs,env-template,otel-collector.yaml,webui/nginx.conf,webui/entrypoint.sh}, container/Containerfile(.webui), podman-compose.yml (15 Services, edge_net/core_net/app_net, nur webui auf 127.0.0.1:8120:8443), Skripte acceptance/db-backup/db-restore/rauthy-bootstrap/step-ca-init; ci.yml ohne mix.exs-Guards (DB-Guard bleibt bis TASK-85.3.1). Lokal yamllint, check-action-pins, bash -n/shellcheck -x, mix compile/test/format, podman-compose config, hadolint, Image-Builds, step-ca, backup/restore, rauthy bootstrap Exit 0. PR #147 gemergt als c51aa82; alle Checks gruen.

---
<!-- COMMENTS:END -->
