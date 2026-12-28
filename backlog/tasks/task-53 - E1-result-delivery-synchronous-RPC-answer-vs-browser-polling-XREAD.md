---
id: TASK-53
title: 'E1: result delivery - synchronous RPC answer vs browser polling/XREAD'
status: Done
assignee:
  - Mensch
created_date: '2026-12-19 13:58'
updated_date: '2026-12-19 17:47'
labels: []
milestone: m-10
dependencies: []
type: task
ordinal: 57000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
docs/SPECS.md section 10 - the web UI currently shows the synchronous RPC answer; decide whether it switches to polling or a Redis XREAD consumer (see ADR-0007).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The decision is recorded as an ADR.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: Mensch
created: 2026-12-19 17:47
---
E1 decision: keep the synchronous RPC answer for result delivery (no polling/XREAD switch) - human decision 2026-12-19.
---
<!-- COMMENTS:END -->
