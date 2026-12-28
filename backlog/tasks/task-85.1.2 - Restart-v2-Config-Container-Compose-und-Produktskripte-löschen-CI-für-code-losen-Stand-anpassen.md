---
id: TASK-85.1.2
title: >-
  Restart v2: Config, Container, Compose und Produktskripte löschen, CI für
  code-losen Stand anpassen
status: To Do
assignee:
  - warden
created_date: '2026-12-28T14:52:16Z'
updated_date: '2026-12-28T14:54:19Z'
field_updated_at:
  content: '2026-12-28T14:54:19.254Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Auf dem Restart-Branch config/**, container/**, podman-compose.yml sowie die produktspezifischen Skripte scripts/acceptance.sh, scripts/db-backup.sh, scripts/db-restore.sh, scripts/rauthy-bootstrap.sh, scripts/step-ca-init.sh löschen. In .github/workflows/ci.yml die Mix-/ExUnit-Schritte nur ausführen, wenn mix.exs existiert (sonst überspringen mit Hinweis), damit der PR bei code-losem Stand grün bleibt; diese Bedingung wird beim Neuaufbau wieder entfernt. Generische Skripte (backlog.sh, check-docs.sh, doctor.sh, clean-tmp.sh, normalize-markdown.sh, check-action-pins.sh, skills-review-check.sh, backlog-hygiene.sh, lib/) bleiben.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 config/, container/, podman-compose.yml und die fünf Produktskripte sind im Commit gelöscht
- [ ] #2 ci.yml überspringt Mix-Schritte sauber, wenn mix.exs fehlt; action-pins/shellcheck bleiben grün
- [ ] #3 Commit trägt Role: warden und Task:-Trailer
<!-- AC:END -->
