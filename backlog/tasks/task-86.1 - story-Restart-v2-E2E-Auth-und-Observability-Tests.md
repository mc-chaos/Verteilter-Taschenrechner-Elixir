---
id: TASK-86.1
title: '[story] Restart v2: E2E-, Auth- und Observability-Tests'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:51:54Z'
updated_date: '2026-12-28T17:58:51Z'
field_updated_at:
  status: '2026-12-28T17:58:51.842Z'
  content: '2026-12-28T17:58:51.842Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/testing.md
parent_task_id: TASK-86
type: task
ordinal: 119000
workflow_history:
  - at: '2026-12-28T14:51:54Z'
    status: To Do
  - at: '2026-12-28T17:47:13Z'
    from: To Do
    status: In Progress
    checked: {ac: [1]}
  - at: '2026-12-28T17:58:51Z'
    from: In Progress
    status: Done
    checked: {ac: [2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2: Übergreifende Testsuite unter test/ (Playwright-E2E, Robot-Framework-Auth-Tests, Observability-Nachweise) und Abnahme-Matrix gemäß docs/testing.md neu aufbauen und ausführen.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Playwright-E2E- und Robot-Auth-Tests liegen unter test/ und sind grün
- [x] #2 Abnahme-Matrix mit Testlauf-Nachweis ist erstellt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T17:47:13Z

---

AC#1 erfuellt mit TASK-86.1.1 (PR #160, 5941cc4): Playwright 16 und Robot 4 gruen auf main. AC#2 (Abnahme-Matrix + Gesamttestlauf, TASK-86.1.2) laeuft.

---

author: orchestrator
created: 2026-12-28T17:58:51Z

---

Erledigt: Playwright 16 + Robot 4 gruen (TASK-86.1.1, PR #160/5941cc4); Abnahme-Matrix und Gesamttestlauf dokumentiert (TASK-86.1.2/86.1.2.1, PR #161/ace5656).

---
<!-- COMMENTS:END -->
