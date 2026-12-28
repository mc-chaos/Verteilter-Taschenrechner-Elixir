---
id: TASK-30
title: 'M4 code: harmonize the four calc apps'
status: Done
assignee: []
created_date: '2026-12-19 09:57'
updated_date: '2026-12-19 10:19'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 29000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Harmonize span and log structure across add/sub/mul/div.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 identical span and log structure in add/sub/mul/div (NFR-005)
- [x] #2 no behavior change
- [x] #3 mix test green
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 10:19
---
Gate 2026-12-19 (validator): AC1 identical structure in add/sub/mul/div (attributes calc.operator/left/right, with_span, Logger.info with result). AC2 diff adds spans/logs only; arithmetic expression unchanged; property tests green. AC3 umbrella mix test exit 0 (calc apps 8-11, frontend 2, backend 23 passed).
---
<!-- COMMENTS:END -->
