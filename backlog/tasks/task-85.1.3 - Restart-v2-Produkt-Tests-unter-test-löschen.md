---
id: TASK-85.1.3
title: 'Restart v2: Produkt-Tests unter test/ löschen'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:52:21Z'
updated_date: '2026-12-28T15:04:04Z'
field_updated_at:
  status: '2026-12-28T15:04:04.114Z'
  content: '2026-12-28T15:04:04.114Z'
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
  - at: '2026-12-28T15:04:04Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Auf dem Restart-Branch test/** (Playwright-E2E, Robot, spki) löschen. tests/unit (Hook-Tests) und examples/ bleiben erhalten. Nachweis: git diff --stat.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 test/ ist im Commit vollständig gelöscht
- [x] #2 tests/unit und examples/ sind unverändert; Commit trägt Role: prover und Task:-Trailer
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:04:04Z

---

Erledigt auf dem Restart-Branch M13/task-85.1-restart-v2-delete-software, Commit df0240e (Role: prover, Task: TASK-85.1.3): 11 Dateien gelöscht (test/e2e 8, test/robot 2, test/spki_pins.py 1); tests/unit und examples/ unberührt. PR #141 gemergt als e9ad886.

---
<!-- COMMENTS:END -->
