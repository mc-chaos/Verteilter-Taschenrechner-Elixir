---
id: TASK-86
title: '[epic] Restart v2: Tests und Abnahme'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:50:49Z'
updated_date: '2026-12-28T17:58:51Z'
field_updated_at:
  status: '2026-12-28T17:58:51.760Z'
  content: '2026-12-28T17:58:51.761Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/testing.md
  - docs/SPECS.md
priority: high
type: task
ordinal: 111000
workflow_history:
  - at: '2026-12-28T14:50:49Z'
    status: To Do
  - at: '2026-12-28T17:58:51Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Test-Epic des Restarts. Deckt die übergreifenden Testarten aus docs/testing.md ab: ExUnit-Integration, Property-Tests, Playwright-E2E und Robot-Framework-Auth-Tests sowie die Abnahme-Matrix. Die Komponenten-Tests entstehen jeweils mit den Umsetzungs-Stories.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 E2E-, Auth- und Observability-Tests unter test/ laufen grün
- [x] #2 Abnahme-Matrix mit Nachweis ist erstellt und ausgeführt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T17:58:51Z

---

Erledigt: E2E-/Auth-/Observability-Tests unter test/ gruen und Abnahme-Matrix mit Nachweis erstellt (TASK-86.1, PR #160/#161).

---
<!-- COMMENTS:END -->
