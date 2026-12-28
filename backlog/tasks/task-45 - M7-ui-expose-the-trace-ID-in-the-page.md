---
id: TASK-45
title: 'M7 ui: expose the trace ID in the page'
status: Done
assignee: []
created_date: '2026-12-19 12:05'
updated_date: '2026-12-19 13:27'
labels: []
milestone: m-7
dependencies: []
type: feature
ordinal: 44000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Make the trace ID visible to the client and to E2E tests.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The current trace ID is rendered into the HTML (meta tag).
- [x] #2 The client JS forwards it to the following requests.
- [x] #3 An E2E run can read it.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:08
---
M7 gate (validator) on main 9c257db. AC1: meta[name=trace-id] rendered in layouts.ex root. AC2: layout JS sets x-trace-id on fetch and passes trace_id to LiveView. AC3 open: no E2E reads the meta trace-id; calculator.spec.js asserts the trace only via the DB correlation ID.
---

author: validator
created: 2026-12-19 13:27
---
M7 re-gate (validator) on main dbe6eff. AC3: calculator.spec.js (2 + 3 test) reads meta[name=trace-id], asserts 32-char lowercase hex and finds the frontend.request span of exactly that trace in the collector sink; OTEL_SINK_DIR is configurable (calculator.spec.js:21-25); PR #64 (dbeadbd), 2 passed. All ACs checked.
---
<!-- COMMENTS:END -->
