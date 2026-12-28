---
id: TASK-86.1.1
title: 'Restart v2: Playwright-E2E- und Robot-Auth-Tests unter test/ anlegen'
status: To Do
assignee:
  - prover
created_date: '2026-12-28T14:53:40Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.4.1
  - TASK-85.5.1
references:
  - docs/testing.md
parent_task_id: TASK-86.1
type: task
ordinal: 134000
workflow_history:
  - at: '2026-12-28T14:53:40Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
E2E-Suite unter test/ gemäß docs/testing.md neu anlegen: Playwright-Tests für Rechnung, Ergebnis, History und Health; Robot-Framework-Tests für OIDC-Login (positiv/negativ); Observability-Nachweis (OTLP). Ausführung über scripts/acceptance.sh.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Playwright- und Robot-Tests liegen unter test/ und laufen grün
- [ ] #2 Observability-Nachweis (Traces/Metriken) ist erbracht
<!-- AC:END -->
