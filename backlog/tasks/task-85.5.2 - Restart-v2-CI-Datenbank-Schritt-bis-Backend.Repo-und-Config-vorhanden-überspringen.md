---
id: TASK-85.5.2
title: >-
  Restart v2: CI-Datenbank-Schritt bis Backend.Repo und Config vorhanden
  überspringen
status: Done
assignee:
  - warden
created_date: '2026-12-28T15:04:57Z'
updated_date: '2026-12-28T15:08:02Z'
field_updated_at:
  status: '2026-12-28T15:08:02.876Z'
  content: '2026-12-28T15:08:02.876Z'
labels: []
milestone: m-13
dependencies: []
references:
  - .github/workflows/ci.yml
parent_task_id: TASK-85.5
type: chore
ordinal: 139000
workflow_history:
  - at: '2026-12-28T15:04:58Z'
    status: To Do
  - at: '2026-12-28T15:08:02Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
In .github/workflows/ci.yml den Schritt 'Prepare test database' (mix ecto.create/migrate -r Backend.Repo) nur ausführen, wenn zusätzlich zu mix.exs auch apps/backend/lib/backend/repo.ex und config/config.exs existieren; sonst mit klarem Hinweis überspringen. Grund: In den frühen Aufbauphasen (Umbrella-Skelett, calc_proto, calc_*-Services) existiert mix.exs, aber noch kein Backend.Repo/Config, sodass der CI-Job sonst rot würde. Die vorhandene mix.exs-Bedingung bleibt erhalten; Pins und übrige Schritte unverändert. Wird in TASK-85.5.1 zurückgebaut.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 ci.yml überspringt 'Prepare test database' mit Hinweis, wenn apps/backend/lib/backend/repo.ex oder config/config.exs fehlt; mix.exs-Bedingung bleibt
- [x] #2 Check-action-pins und yamllint sind grün; Commit trägt Role: warden, Task: TASK-90 und PR ist gemergt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:08:02Z

---

Erledigt in Commit 5be26e8 (Role: warden, Task: TASK-85.5.2): ci.yml Schritt 'Prepare test database' überspringt zusätzlich, wenn apps/backend/lib/backend/repo.ex oder config/config.exs fehlt. PR #143 gemergt als 40355bf; alle Checks grün.

---
<!-- COMMENTS:END -->
