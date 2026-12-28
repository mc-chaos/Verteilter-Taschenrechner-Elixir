---
id: TASK-47
title: 'M7 observability: collector test sink and E2E assertions'
status: Done
assignee: []
created_date: '2026-12-19 12:05'
updated_date: '2026-12-19 13:08'
labels: []
milestone: m-7
dependencies: []
type: task
ordinal: 46000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Assert traces and logs end to end through the collector.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The E2E run asserts one trace containing the correlation ID.
- [x] #2 Log lines are greppable by the UUID.
- [x] #3 The collector exposes a debug/OTLP sink usable from tests.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:08
---
M7 gate (validator) on main 9c257db; acceptance run EXIT=0 (ExUnit PASS, Playwright PASS, .tmp/acceptance-20261219-135729.log). AC1: calculator.spec.js asserts exactly one trace carrying the correlation ID. AC2: the same test polls the backend container log for the UUID. AC3: the collector debug + file sink (.tmp/otel-sink) is read by the E2E test.
---
<!-- COMMENTS:END -->
