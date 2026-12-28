---
id: TASK-44
title: 'M7 acceptance: FR matrix for the untested requirements'
status: Done
assignee: []
created_date: '2026-12-19 12:05'
updated_date: '2026-12-19 13:27'
labels: []
milestone: m-7
dependencies: []
type: task
ordinal: 43000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Cover the untested functional requirements with automated tests and link them from the acceptance table.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 ExUnit and StreamData tests exist for FR-002 to FR-008, FR-013, FR-014 and FR-017, with the StreamData seed logged.
- [x] #2 A Playwright run exists per operation.
- [x] #3 Each FR row in the acceptance table points to its test.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:08
---
M7 gate (validator) on main 9c257db: mix test EXIT=0 (94 passed), mix format --check-formatted EXIT=0. AC1: FR-002..008/013/014/017 tests exist (fr_matrix_acceptance_test.exs; FR-007 property in backend fr_matrix_test.exs, seed documented as --seed 0). AC3: every FR row in abnahme-bericht.md section 9 names its test. AC2 open: the only Playwright run is calculator.spec.js:129 (addition); no Playwright run for -, *, /.
---

author: validator
created: 2026-12-19 13:27
---
M7 re-gate (validator) on main dbe6eff. AC2: test/e2e/tests/calculator.spec.js:237-278 runs one Playwright test per operation (+,-,*,/ via the OPERATIONS loop) and asserts each run's own newest history row; PR #66 (498e979) merged, 6 e2e tests passed. AC1/AC3 unchanged. All ACs checked.
---
<!-- COMMENTS:END -->
