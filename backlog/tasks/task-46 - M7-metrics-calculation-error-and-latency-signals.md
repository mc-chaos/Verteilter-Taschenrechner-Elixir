---
id: TASK-46
title: 'M7 metrics: calculation, error and latency signals'
status: Done
assignee: []
created_date: '2026-12-19 12:05'
updated_date: '2026-12-19 13:27'
labels: []
milestone: m-7
dependencies: []
type: feature
ordinal: 45000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Metrics are required where availability/capacity matter (docs/observability.md).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 OTel metrics (calculation counter, error counter, duration histogram) exist in the backend and are exported over OTLP.
- [x] #2 The collector pipeline exports metrics.
- [x] #3 A test shows the counters increasing for one valid and one invalid request.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:08
---
M7 gate (validator) on main 9c257db. AC1: accepted counter, error counter and duration histogram in metrics.ex with an OTLP metric reader; metric data points exported in .tmp/otel-sink/metrics.jsonl. AC2: collector metrics pipeline exports to file/metrics. AC3 open: no test shows the counters increasing for a valid and an invalid request (the TASK-46 lane numbers in abnahme-bericht.md are not a test).
---

author: validator
created: 2026-12-19 13:27
---
M7 re-gate (validator) on main dbe6eff. AC3: apps/backend/test/backend/metrics_test.exs uses an in-memory metric exporter and asserts backend.calculation.accepted{operator=+,status=completed}=1 for a valid and backend.calculation.errors{reason=invalid_input}=1 for an invalid request. Re-run by the validator: EXIT=0, 1 passed (log /tmp/opencode/validator-m7/metrics_test.log); PR #63 (c39239a). All ACs checked.
---
<!-- COMMENTS:END -->
