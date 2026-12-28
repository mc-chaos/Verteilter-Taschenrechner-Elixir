---
id: TASK-85.2.2
title: >-
  Restart v2: Vier Rechenservices (calc_add, calc_sub, calc_mul, calc_div)
  implementieren
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:52:38Z'
updated_date: '2026-12-28T15:18:36Z'
field_updated_at:
  status: '2026-12-28T15:18:36.641Z'
  content: '2026-12-28T15:18:36.641Z'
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
  - at: '2026-12-28T15:18:36Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Die vier gRPC-Rechenservices gemäß docs/SPECS.md FR-001 bis FR-0xx und docs/architecture.md implementieren: Add/Sub/Mul/Div über calculator.v1.Calculator auf Ports 50052-50055, ganzzahlige truncating Division, Division durch Null als Fehler, Operanden-Grenzen (|operand| größer 0, max. 100 Ziffern), strukturierte Fehlercodes. Startbar über Mix und in Tests nutzbar.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Alle vier Services beantworten gRPC-Aufrufe auf ihren Ports 50052-50055 gemäß Vertrag
- [x] #2 Validierung und truncating Division entsprechen docs/SPECS.md; mix test und mix format --check-formatted grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:18:36Z

---

Erledigt in Commit 6c9201c (Role: smith, Task: TASK-85.2.2): calc_add/sub/mul/div mit CalcProto.Validation, gRPC CalculatorServer auf CALC_*_GRPC_PORT (Defaults 50052-50055), generierte Calculator.V1.*-Module (protobuf 0.17.1, grpc 1.2.1). Lokal deps.get/compile/format check/test und gRPC-Roundtrip Exit 0. PR #145 gemergt als 7d85835; alle Checks grün.

---
<!-- COMMENTS:END -->
