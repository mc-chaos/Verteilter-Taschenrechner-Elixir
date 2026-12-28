---
id: TASK-85.2.2
title: >-
  Restart v2: Vier Rechenservices (calc_add, calc_sub, calc_mul, calc_div)
  implementieren
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:52:38Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.2.1
references:
  - docs/SPECS.md
  - docs/architecture.md
parent_task_id: TASK-85.2
type: feature
ordinal: 127000
workflow_history:
  - at: '2026-12-28T14:52:38Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Die vier gRPC-Rechenservices gemäß docs/SPECS.md FR-001 bis FR-0xx und docs/architecture.md implementieren: Add/Sub/Mul/Div über calculator.v1.Calculator auf Ports 50052-50055, ganzzahlige truncating Division, Division durch Null als Fehler, Operanden-Grenzen (|operand| größer 0, max. 100 Ziffern), strukturierte Fehlercodes. Startbar über Mix und in Tests nutzbar.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Alle vier Services beantworten gRPC-Aufrufe auf ihren Ports 50052-50055 gemäß Vertrag
- [ ] #2 Validierung und truncating Division entsprechen docs/SPECS.md; mix test und mix format --check-formatted grün
<!-- AC:END -->
