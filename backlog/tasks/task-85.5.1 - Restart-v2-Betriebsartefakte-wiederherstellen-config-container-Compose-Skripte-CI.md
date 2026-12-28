---
id: TASK-85.5.1
title: >-
  Restart v2: Betriebsartefakte wiederherstellen (config, container, Compose,
  Skripte, CI)
status: Done
assignee:
  - warden
created_date: '2026-12-28T14:53:35Z'
updated_date: '2026-12-28T17:37:40Z'
field_updated_at:
  status: '2026-12-28T17:37:40.582Z'
  content: '2026-12-28T17:37:40.582Z'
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
  - at: '2026-12-28T15:42:40Z'
    from: Done
    status: In Progress
  - at: '2026-12-28T15:46:35Z'
    from: In Progress
    status: Done
  - at: '2026-12-28T17:23:13Z'
    from: Done
    status: In Progress
  - at: '2026-12-28T17:37:40Z'
    from: In Progress
    status: Done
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

author: orchestrator
created: 2026-12-28T15:42:40Z

---

Nachtrag/Befund: config/config.exs importiert config/test.exs nicht; test.exs (Logger-level, Backend.Repo Sandbox-Pool, Frontend.Endpoint server:false) bleibt wirkungslos. Vor Backend-Integrationstests (TASK-85.3.2) korrigieren: in config/config.exs bei config_env() == :test import_config test.exs. Task wieder auf In Progress.

---

author: orchestrator
created: 2026-12-28T15:46:35Z

---

Follow-up erledigt in Commits 80d763f + bf16eac (Role: warden, Task: TASK-85.5.1): config/config.exs importiert config/test.exs bei config_env() == :test (MIX_ENV=test verifiziert: Sandbox-Pool, Endpoint server:false, Logger :warning; 70 Tests + Format-Check Exit 0); temporaerer CI-DB-Guard aus ci.yml entfernt (yamllint, check-action-pins Exit 0). PR #151 gemergt als e1438c9; CI Prepare test database lief bedingungslos und grün inkl. Migration 20261219020000.

---

author: orchestrator
created: 2026-12-28T17:23:13Z

---

Befunde aus TASK-86.1.1 (E2E-Stack): (F1) podman-compose build/Images: Containerfile Release-Copy-Pfad nach Umbrella-Pfad-Fix; (F2) Rauthy in podman-compose.yml/scripts/rauthy-bootstrap.sh (Image-Name, PG-Env, writable data, PUB_URL/LISTEN_SCHEME/PROXY_MODE/TRUSTED_PROXIES, Bootstrap-Schema) und nginx-Proxy /auth/v1 zu rauthy:8080 + interne OIDC-Endpunkte in config/runtime.exs; (F3) config/otel-collector.yaml debug verbosity basic -> detailed und OTLP-Protokoll gRPC fuer Frontend (runtime.exs/compose). Task wieder auf In Progress; warden behebt Infrastruktur.

---

author: orchestrator
created: 2026-12-28T17:37:40Z

---

E2E-Infrastruktur-Fixes fertig: PR #159 gemergt als 510c800 (0abd96a). Containerfile Release-Pfad /build/_build/prod/rel/APP; Rauthy 0.38.4 (ghcr.io/sebadob/rauthy, PG_*, writable data, PUB_URL/Proxy-Modus, BOOTSTRAP_*); rauthy-bootstrap.sh Schema; nginx /auth/v1 Proxy; runtime.exs interne OIDC-Endpunkte + OTLP gRPC; Collector debug detailed. Validiert: podman-compose config/build/up, TLS-Health 200, ExUnit 182, Playwright 16, Collector-Logs mit Trace-IDs; Robot nur wegen fehlendem Chromium in prover-Venv rot.

---
<!-- COMMENTS:END -->
