---
id: TASK-85.2.3
title: 'Restart v2: Calc-Core- und Service-Tests (ExUnit, Property) schreiben'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:52:50Z'
updated_date: '2026-12-28T15:40:13Z'
field_updated_at:
  status: '2026-12-28T15:40:13.220Z'
  content: '2026-12-28T15:40:13.220Z'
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
  - at: '2026-12-28T15:26:02Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
  - at: '2026-12-28T15:33:59Z'
    from: Done
    status: In Progress
  - at: '2026-12-28T15:40:13Z'
    from: In Progress
    status: Done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Tests für Rechenregeln und die vier gRPC-Services unter apps/calc_*/test und apps/calc_proto/test schreiben: ExUnit-Fälle für alle Operatoren, truncating Division, Division durch Null, Grenzwert 100 Ziffern, ungültige Eingaben; Property-Tests mit StreamData (nur Test-Dependency).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 ExUnit- und Property-Tests decken die Rechenregeln und Fehlerfälle aus docs/SPECS.md ab
- [x] #2 mix test im Umbrella ist grün (Exit 0)
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:26:02Z

---

Erledigt in Commit 9a08a26 (Role: prover, Task: TASK-85.2.3): 19 Testdateien unter apps/calc_{proto,add,sub,mul,div}/test; 70 Tests, 11 Properties (StreamData), 8 Doctests; mix format --check-formatted Exit 0, CALC_*_GRPC_PORT=52052-52055 mix test Exit 0. PR #146 gemergt als 02fae6c; alle Checks grün.

---

author: orchestrator
created: 2026-12-28T15:33:59Z

---

CI-Befund aus PR 147 (Ops-Artefakte): ExUnit-Job rot, calc_mul gRPC-Integrationstest (calculator_server_test.exs:106) mit MatchError auf {:error, %Mint.TransportError{reason: :econnrefused}} gegen localhost:50054; 11/12 calc_mul-Tests gruen. Vermutlich Start-Race zwischen App-Start und Connect. Task wieder auf In Progress; prover stabilisiert die vier Calc-Integrationstests (Retry/Warten auf Listener), dann eigener PR und Merge, danach PR 147 neu pruefen.

---

author: orchestrator
created: 2026-12-28T15:40:13Z

---

Stabilisierung in Commit 6cc0963 (Role: prover, Task: TASK-85.2.3): Connect-Retry (5 s, 50 ms) in den vier Calc-gRPC-Integrationstests gegen Listener-Start-Race. Lokal 3x mit Ports 52052-52055 und 1x Default-Ports je 70 Tests gruen, Format-Check Exit 0. PR #148 gemergt als 0262e0d; ExUnit in PR #147 danach gruen, PR #147 als c51aa82 gemergt.

---
<!-- COMMENTS:END -->
