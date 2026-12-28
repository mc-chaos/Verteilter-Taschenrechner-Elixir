---
id: TASK-85.2.1
title: 'Restart v2: Umbrella-Grundgerüst und calc_proto anlegen'
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:52:31Z'
updated_date: '2026-12-28T17:37:40Z'
field_updated_at:
  status: '2026-12-28T17:37:40.203Z'
  content: '2026-12-28T17:37:40.203Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/architecture.md
parent_task_id: TASK-85.2
type: feature
ordinal: 126000
workflow_history:
  - at: '2026-12-28T14:52:32Z'
    status: To Do
  - at: '2026-12-28T15:09:53Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
  - at: '2026-12-28T17:23:13Z'
    from: Done
    status: In Progress
  - at: '2026-12-28T17:37:40Z'
    from: In Progress
    status: Done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Elixir-Umbrella (Elixir ~> 1.20, OTP 27) mit mix.exs, mix.lock, .formatter.exs und den Apps frontend, backend, calc_add, calc_sub, calc_mul, calc_div sowie calc_proto anlegen. calc_proto enthält apps/calc_proto/priv/proto/calculator/v1/calculator.proto mit calculator.v1.Backend (Calculate, Validate, GetResult, History) und calculator.v1.Calculator gemäß docs/architecture.md Abschnitt 4-6. Kompiliert mit mix compile, mix format --check-formatted grün.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 mix.exs, mix.lock, .formatter.exs und sieben App-Verzeichnisse mit mix.exs existieren
- [x] #2 calculator.proto definiert calculator.v1.Backend und Calculator; mix compile und mix format --check-formatted sind grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:09:53Z

---

Erledigt in Commit 461d3c8 (Role: smith, Task: TASK-85.2.1): root mix.exs, mix.lock, .formatter.exs, sieben Apps (calc_proto, calc_add/sub/mul/div, backend, frontend) mit minimalen Modulen/Applications; calculator.proto mit calculator.v1.Calculator und calculator.v1.Backend (Calculate, Validate, GetResult, History). Lokal: mix deps.get, mix compile, mix format --check-formatted Exit 0. PR #144 gemergt als 00b89d1; ExUnit-Job grün (DB-Schritt uebersprungen via Guard aus TASK-85.5.2).

---

author: orchestrator
created: 2026-12-28T17:23:13Z

---

Befund aus TASK-86.1.1: Umbrella-Kind-mix.exs (apps/calc_proto, calc_add/sub/mul/div, backend, frontend) haben keine build_path/config_path/deps_path/lockfile-Pfade; Release-Build aus apps/APP schlaegt fehl (prod-Deps/Release-Pfad). Task wieder auf In Progress; smith ergaenzt die Pfade in allen sieben Kind-mix.exs.

---

author: orchestrator
created: 2026-12-28T17:37:40Z

---

Umbrella-Pfade in allen sieben Kind-mix.exs ergaenzt: PR #158 gemergt als 1f0f0c5 (932c69c). Validiert: mix compile --warnings-as-errors, format, mix test 182, MIX_ENV=prod mix release in apps/frontend und apps/backend (Release unter _build/prod/rel/<app>).

---
<!-- COMMENTS:END -->
