---
id: TASK-85.2.3
title: 'Restart v2: Calc-Core- und Service-Tests (ExUnit, Property) schreiben'
status: To Do
assignee:
  - prover
created_date: '2026-12-28T14:52:50Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.2.1
references:
  - docs/SPECS.md
  - docs/testing.md
parent_task_id: TASK-85.2
type: task
ordinal: 128000
workflow_history:
  - at: '2026-12-28T14:52:51Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Tests für Rechenregeln und die vier gRPC-Services unter apps/calc_*/test und apps/calc_proto/test schreiben: ExUnit-Fälle für alle Operatoren, truncating Division, Division durch Null, Grenzwert 100 Ziffern, ungültige Eingaben; Property-Tests mit StreamData (nur Test-Dependency).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 ExUnit- und Property-Tests decken die Rechenregeln und Fehlerfälle aus docs/SPECS.md ab
- [ ] #2 mix test im Umbrella ist grün (Exit 0)
<!-- AC:END -->
