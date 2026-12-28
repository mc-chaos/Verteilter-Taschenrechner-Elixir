---
id: TASK-27
title: 'M4 deps: add stream_data as a test dependency'
status: Done
assignee: []
created_date: '2026-12-19 09:57'
updated_date: '2026-12-19 10:19'
labels: []
milestone: m-4
dependencies: []
type: chore
ordinal: 26000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Add stream_data as a test dependency of the umbrella.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 stream_data is listed in the umbrella test deps
- [x] #2 mix deps.get succeeds
- [x] #3 mix test still green
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 10:19
---
Gate 2026-12-19 (validator): AC1 stream_data listed in umbrella test deps (mix.exs, only: :test). AC2 mix deps.get exit 0, mix.lock unchanged. AC3 umbrella mix test exit 0 (calc_add 9, calc_sub 8, calc_mul 9, calc_div 11, frontend 2, backend 23 passed) with temporary db/mq; calc apps and backend also green without services. Logs: /tmp/opencode/m4-gate-logs.
---
<!-- COMMENTS:END -->
