---
id: TASK-29
title: 'M4 tests: validation of operands, limits and operators'
status: Done
assignee: []
created_date: '2026-12-19 09:57'
updated_date: '2026-12-19 10:19'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 28000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Tests for operand validation limits and operator handling.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 100-digit operands accepted and 101 rejected
- [x] #2 operand 0 rejected per operator
- [x] #3 division by 0 yields the documented error
- [x] #4 non-numeric and signed strings handled per spec
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 10:19
---
Gate 2026-12-19 (validator): AC1 100-digit operand accepted (also signed), 101 rejected for left and right. AC2 zero operand rejected per operator (left all four; right for + - *; / gets the division-by-zero error). AC3 division by zero returns the documented error 'division by zero is not allowed'. AC4 signed and trimmed strings accepted, non-numeric rejected per SPECS operand rule. backend mix test exit 0 (23 passed).
---
<!-- COMMENTS:END -->
