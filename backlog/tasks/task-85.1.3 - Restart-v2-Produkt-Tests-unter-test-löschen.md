---
id: TASK-85.1.3
title: 'Restart v2: Produkt-Tests unter test/ löschen'
status: To Do
assignee:
  - prover
created_date: '2026-12-28T14:52:21Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/testing.md
parent_task_id: TASK-85.1
type: chore
ordinal: 124000
workflow_history:
  - at: '2026-12-28T14:52:22Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Auf dem Restart-Branch test/** (Playwright-E2E, Robot, spki) löschen. tests/unit (Hook-Tests) und examples/ bleiben erhalten. Nachweis: git diff --stat.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 test/ ist im Commit vollständig gelöscht
- [ ] #2 tests/unit und examples/ sind unverändert; Commit trägt Role: prover und Task:-Trailer
<!-- AC:END -->
