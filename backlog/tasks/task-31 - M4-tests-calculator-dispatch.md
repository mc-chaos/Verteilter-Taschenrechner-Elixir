---
id: TASK-31
title: 'M4 tests: calculator dispatch'
status: Done
assignee: []
created_date: '2026-12-19 09:57'
updated_date: '2026-12-19 10:19'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 30000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Tests for calculator operator dispatch.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 all four operators routed correctly
- [x] #2 an unknown operator returns an error tuple
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 10:19
---
Gate 2026-12-19 (validator): AC1 dispatch tests cover all four operators with distinguishable expected results (+ 5, - -1, * 6, / 3). AC2 unknown operator returns {:error, "unsupported operator: %"}. backend mix test exit 0 (23 passed).
---
<!-- COMMENTS:END -->
