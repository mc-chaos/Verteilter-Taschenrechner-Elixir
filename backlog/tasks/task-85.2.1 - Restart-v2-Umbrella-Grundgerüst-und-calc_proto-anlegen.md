---
id: TASK-85.2.1
title: 'Restart v2: Umbrella-Grundgerüst und calc_proto anlegen'
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:52:31Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Elixir-Umbrella (Elixir ~> 1.20, OTP 27) mit mix.exs, mix.lock, .formatter.exs und den Apps frontend, backend, calc_add, calc_sub, calc_mul, calc_div sowie calc_proto anlegen. calc_proto enthält apps/calc_proto/priv/proto/calculator/v1/calculator.proto mit calculator.v1.Backend (Calculate, Validate, GetResult, History) und calculator.v1.Calculator gemäß docs/architecture.md Abschnitt 4-6. Kompiliert mit mix compile, mix format --check-formatted grün.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 mix.exs, mix.lock, .formatter.exs und sieben App-Verzeichnisse mit mix.exs existieren
- [ ] #2 calculator.proto definiert calculator.v1.Backend und Calculator; mix compile und mix format --check-formatted sind grün
<!-- AC:END -->
