---
id: TASK-88.1.1.2
title: Review-Befunde F2/F3/F4 in Betrieb/Config/Container beheben
status: Done
assignee:
  - '@warden'
created_date: '2026-12-28T18:00:02Z'
updated_date: '2026-12-28T18:22:24Z'
field_updated_at:
  status: '2026-12-28T18:22:24.314Z'
  content: '2026-12-28T18:22:24.314Z'
labels: []
milestone: m-13
dependencies: []
references:
  - podman-compose.yml
  - config/runtime.exs
  - scripts/step-ca-init.sh
  - container/Containerfile
parent_task_id: TASK-88.1.1
type: chore
ordinal: 142000
workflow_history:
  - at: '2026-12-28T18:00:03Z'
    status: To Do
  - at: '2026-12-28T18:00:40Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T18:22:24Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Befunde aus paladin-Review TASK-88.1.1: F2 Medium SECRET_KEY_BASE/LIVE_VIEW_SIGNING_SALT Platzhalter in runtime.exs/compose entfernen/erzwingen; F3 Medium PKI-Passwortrechte und zu breiter secrets/step-ca-Mount in step-ca-init.sh/podman-compose.yml; F4 Low Digest-Pinning wo machbar, .containerignore fuer Secrets/Artefakte, Doku-Abgleich.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 F2 runtime.exs/Compose verlangen echte Secrets (kein replace-me-Fallback) und Stack startet mit gueltigen Secrets
- [x] #2 F3 PKI-Verzeichnis/Passwort restriktiv berechtigt und nur benoetigte Dateien in webui gemountet
- [x] #3 F4 .containerignore schliesst Secrets/Certs/Worktrees/Backlog aus; Images/Actions moeglichst digest-gepinnt oder Abweichung dokumentiert
- [x] #4 Lints (yamllint, action-pins, bash -n, shellcheck -x, hadolint) und podman-compose config/build/up mit Health gruen
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T18:00:40Z

---

Start: warden behebt F2/F3/F4 (Ops/Config/Container) in Worktree M13-task-88.1.1-warden.

---

author: orchestrator
created: 2026-12-28T18:22:24Z

---

Erledigt in Commit 93d811b (Role: warden, Task: TASK-88.1.1.2): F2 runtime.exs/compose verlangen echte Secrets (>=64/>=8, Test-Fixtures) ohne replace-me; F3 step-ca-init 0700/0600 + webui mountet nur root_ca.crt und secrets/password (keep-id); F4 Images tag@digest gepinnt (postgres, redis, rauthy, step-ca, step-cli, otel-collector, nginx-unprivileged, elixir, debian, CI), .containerignore fuer Secrets/Certs/Worktrees/Backlog. Validiert: yamllint, action-pins, bash -n, shellcheck -x, hadolint, podman-compose config/build/up, TLS-Health 200, Platzhalter-Start Exit 1, step-ca-init frisch/rerun, down -v. PR #162 gemergt als 0a65b78; Checks gruen.

---
<!-- COMMENTS:END -->
