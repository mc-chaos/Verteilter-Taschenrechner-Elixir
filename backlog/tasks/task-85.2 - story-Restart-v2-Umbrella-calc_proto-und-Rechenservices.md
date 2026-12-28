---
id: TASK-85.2
title: '[story] Restart v2: Umbrella, calc_proto und Rechenservices'
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:51:11Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2 Schritt 3: Elixir-Umbrella mit calc_proto (gRPC-Vertrag calculator/v1/calculator.proto) und den vier Rechenservices calc_add, calc_sub, calc_mul, calc_div (gRPC 50052-50055) auf Basis von docs/architecture.md und docs/SPECS.md neu aufbauen; Calc-Core-Regeln (truncating division, Validierung, max. 100 Ziffern) und Tests.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Umbrella-Grundgerüst und calc_proto sind angelegt und kompilieren
- [ ] #2 Vier Rechenservices erfüllen den gRPC-Vertrag auf Ports 50052-50055
- [ ] #3 Calc-Core- und Service-Tests (ExUnit, Property) sind grün
<!-- AC:END -->
