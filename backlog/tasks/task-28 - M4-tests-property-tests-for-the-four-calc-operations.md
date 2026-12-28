---
id: TASK-28
title: 'M4 tests: property tests for the four calc operations'
status: Done
assignee: []
created_date: '2026-12-19 09:57'
updated_date: '2026-12-19 10:19'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 27000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Property tests for the four calc operations with StreamData.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 StreamData property tests for add/sub/mul/div
- [x] #2 for b != 0 the invariant div(a,b)*b + rem(a,b) == a holds
- [x] #3 truncating division toward zero (-7/2 == -3 and 7/-2 == -3)
- [x] #4 operands up to 100 digits
- [x] #5 doctests enabled
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 10:19
---
Gate 2026-12-19 (validator): AC1 StreamData property tests in all four calc apps. AC2 Euclidean invariant div(a,b)*b + rem(a,b) == a asserted for b != 0. AC3 -7/2 == -3 and 7/-2 == -3 asserted explicitly. AC4 100-digit operand generator (10^99..10^100-1) plus general integer properties in each app. AC5 doctest enabled. mix test exit 0 (add 9, sub 8, mul 9, div 11 passed).
---
<!-- COMMENTS:END -->
