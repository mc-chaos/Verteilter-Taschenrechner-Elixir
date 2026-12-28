---
id: TASK-66
title: Robot Framework auth tests (a-e)
status: Done
assignee: []
created_date: '2026-12-21 20:26'
updated_date: '2026-12-22 00:55'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 91000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Directive 2026-12-21 (item 2): auth must block anonymous access. Add a Robot Framework suite in addition to the existing Playwright suite covering: a) login, b) no access without login, c) logout, d) another user can log in after logout, e) per-user history.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Robot Framework suite exists alongside Playwright
- [x] #2 Case a) login passes
- [x] #3 Case b) no access without login passes
- [x] #4 Case c) logout passes
- [x] #5 Case d) another user can log in after logout passes
- [x] #6 Case e) per-user history passes
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-22 00:55
---
Gate test (validator), main 1662697: all ACs demonstrated by documented evidence (suite not re-run per delegation). #1 test/robot/auth_and_history.robot exists alongside Playwright (test/e2e/tests/auth.spec.js, calculator.spec.js); robotframework>=7.5.1, robotframework-browser>=21.1.0, robotframework-requests in pyproject.toml. #2-#6 the suite has exactly 5 test cases mapping to a) Login As The Test User Reaches The Calculator, b) Anonymous Access Is Denied, c) Logout Ends The Session, d) Another User Can Log In After Logout, e) History Is Separated Per User; documented runs: 5 tests, 5 passed against the TLS gRPC stack (main 697baa0, after uv run rfbrowser init chromium) and earlier against HTTP.
---
<!-- COMMENTS:END -->
