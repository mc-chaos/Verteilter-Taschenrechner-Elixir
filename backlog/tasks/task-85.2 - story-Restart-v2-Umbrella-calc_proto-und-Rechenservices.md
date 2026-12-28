---
id: TASK-85.2
title: '[story] Restart v2: Umbrella, calc_proto und Rechenservices'
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:51:11Z'
updated_date: '2026-12-28T15:26:01Z'
field_updated_at:
  status: '2026-12-28T15:26:01.786Z'
  content: '2026-12-28T15:26:01.786Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/architecture.md
  - docs/SPECS.md
parent_task_id: TASK-85
type: task
ordinal: 115000
workflow_history:
  - at: '2026-12-28T14:51:12Z'
    status: To Do
  - at: '2026-12-28T15:26:01Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2 Schritt 3: Elixir-Umbrella mit calc_proto (gRPC-Vertrag calculator/v1/calculator.proto) und den vier Rechenservices calc_add, calc_sub, calc_mul, calc_div (gRPC 50052-50055) auf Basis von docs/architecture.md und docs/SPECS.md neu aufbauen; Calc-Core-Regeln (truncating division, Validierung, max. 100 Ziffern) und Tests.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Umbrella-Grundgerüst und calc_proto sind angelegt und kompilieren
- [x] #2 Vier Rechenservices erfüllen den gRPC-Vertrag auf Ports 50052-50055
- [x] #3 Calc-Core- und Service-Tests (ExUnit, Property) sind grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:26:01Z

---

Story abgeschlossen: 85.2.1 (Skelett + calc_proto, PR #144), 85.2.2 (vier Rechenservices, PR #145), 85.2.3 (Calc-Core-/Service-Tests, PR #146) Done; merge_commits 00b89d1, 7d85835, 02fae6c.

---
<!-- COMMENTS:END -->
