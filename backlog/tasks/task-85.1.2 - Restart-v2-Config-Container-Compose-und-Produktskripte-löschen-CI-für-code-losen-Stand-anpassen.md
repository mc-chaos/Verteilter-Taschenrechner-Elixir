---
id: TASK-85.1.2
title: >-
  Restart v2: Config, Container, Compose und Produktskripte löschen, CI für
  code-losen Stand anpassen
status: Done
assignee:
  - warden
created_date: '2026-12-28T14:52:16Z'
updated_date: '2026-12-28T15:04:00Z'
field_updated_at:
  content: '2026-12-28T15:04:00.809Z'
  status: '2026-12-28T15:04:00.809Z'
labels: []
milestone: m-13
dependencies: []
references:
  - .github/workflows/ci.yml
parent_task_id: TASK-85.1
type: chore
ordinal: 123000
workflow_history:
  - at: '2026-12-28T14:52:16Z'
    status: To Do
  - at: '2026-12-28T15:04:00Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Auf dem Restart-Branch config/**, container/**, podman-compose.yml sowie die produktspezifischen Skripte scripts/acceptance.sh, scripts/db-backup.sh, scripts/db-restore.sh, scripts/rauthy-bootstrap.sh, scripts/step-ca-init.sh löschen. In .github/workflows/ci.yml die Mix-/ExUnit-Schritte nur ausführen, wenn mix.exs existiert (sonst überspringen mit Hinweis), damit der PR bei code-losem Stand grün bleibt; diese Bedingung wird beim Neuaufbau wieder entfernt. Generische Skripte (backlog.sh, check-docs.sh, doctor.sh, clean-tmp.sh, normalize-markdown.sh, check-action-pins.sh, skills-review-check.sh, backlog-hygiene.sh, lib/) bleiben.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 config/, container/, podman-compose.yml und die fünf Produktskripte sind im Commit gelöscht
- [x] #2 ci.yml überspringt Mix-Schritte sauber, wenn mix.exs fehlt; action-pins/shellcheck bleiben grün
- [x] #3 Commit trägt Role: warden und Task:-Trailer
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:04:00Z

---

Erledigt auf dem Restart-Branch M13/task-85.1-restart-v2-delete-software, Commit 0466618 (Role: warden, Task: TASK-85.1.2): 15 Dateien gelöscht (config/ 7, container/ 2, podman-compose.yml, 5 Produktskripte); .github/workflows/ci.yml: vier Mix-Schritte mit mix.exs-Guard (code-loser Zwischenstand), Pins unverändert. yamllint/PyYAML/check-action-pins grün. PR #141 gemergt als e9ad886; ExUnit-Job grün mit übersprungenen Mix-Schritten.

---
<!-- COMMENTS:END -->
