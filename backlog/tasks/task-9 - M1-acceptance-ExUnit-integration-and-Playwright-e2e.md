---
id: TASK-9
title: 'M1 acceptance: ExUnit integration and Playwright e2e'
status: Done
assignee: []
created_date: '2026-12-18 23:06'
updated_date: '2026-12-19 01:49'
labels: []
milestone: m-1
dependencies: []
references:
  - tests/
  - apps/*/test
type: task
ordinal: 9000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Prove the M1 path with automated acceptance tests: an ExUnit integration test for the full backend path and a Playwright e2e test that drives the compose stack from the UI.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 An ExUnit integration test covers the full path against a test database
- [x] #2 A Playwright test starts from the compose stack and enters 2 + 3 and waits for 5 and checks one row in the history
- [x] #3 Both suites run green with one documented command
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
created: 2026-12-19 01:12
---
Validation 2026-12-19 (validator): AC1 checked - apps/frontend/test/frontend/calculator_live_test.exs drives the real LiveView -> Backend.Server -> CalcAdd -> Repo -> Redis path against the test database and passes (mix test: frontend 2 passed, exit 0). AC2 open - the Playwright test exists (test/e2e/tests) but test/e2e/node_modules and browsers are not installed, so it was not executed in this gate (dependency install out of scope). The running stack does show a browser-driven 2+3 calculation from 01:03 (one row 2|+|3|5), without a test artifact. AC3 open - mix test and npm test are two separate commands; no single documented command runs both suites.
---

author: validator
created: 2026-12-19 01:37
---
Validation 2026-12-19 (validator): AC2 checked - ran 'cd test/e2e && npm ci && npm run acceptance' against the running compose stack (main checkout, main a894973, UI on localhost:8090): npm ci exit 0; acceptance exit 0 with '1 passed (1.3s)'. The spec enters 2 + 3, waits for 'Result: 5' and asserts exactly one calculations row '2|+|3|5' in PostgreSQL. AC3 stays open - test/e2e/README.md documents the acceptance command for the Playwright suite only; there is still no single documented command that runs both the ExUnit integration suite and the Playwright suite ('mix test' and 'npm run acceptance' are separate commands).
---

author: validator
created: 2026-12-19 01:49
---
Validation 2026-12-19 (validator): AC3 checked - ran `scripts/acceptance.sh` once in the main checkout (main c6b735d, clean source tree): exit code 0. Summary: ExUnit integration PASS (7 tests passed across 6 apps), Playwright e2e PASS (1 passed). One documented command runs both acceptance levels. Log: /tmp/opencode/validator-logs/acceptance-c6b735d-20261219-024842.log
---
<!-- COMMENTS:END -->
