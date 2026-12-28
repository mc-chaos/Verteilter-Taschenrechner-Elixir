---
id: TASK-55.5
title: CI documentation
status: Done
assignee:
  - governance
created_date: '2026-12-19 14:06'
updated_date: '2026-12-19 14:45'
labels: []
milestone: m-9
dependencies:
  - TASK-55.1
  - TASK-55.2
  - TASK-55.3
  - TASK-55.4
parent_task_id: TASK-55
type: task
ordinal: 66000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Document the CI in docs/quality.md and a README badge; update docs/PROJECT.md for M9. Owner: governance.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 docs/quality.md describes the CI workflows.
- [x] #2 README shows the CI badge.
- [x] #3 docs/PROJECT.md reflects M9.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 14:45
---
Test gate PASS (validator), main 6618158, /home/sbrechmann/opencode/opencode-slim-test/Verteilter-Taschenrechner-Elixir
- docs/quality.md (from line 164) describes ci.yml, lint.yml and release.yml with triggers and checks; grep "ci.yml" exit 0.
- README.md:3 carries the CI badge for ci.yml; grep "badge" exit 0.
- docs/PROJECT.md: M9 "aktiv", "The active milestone is M9 (GitHub CI)", branch protection noted as pending; grep "M9" exit 0.
AC #1, #2 and #3 demonstrated.
---
<!-- COMMENTS:END -->
