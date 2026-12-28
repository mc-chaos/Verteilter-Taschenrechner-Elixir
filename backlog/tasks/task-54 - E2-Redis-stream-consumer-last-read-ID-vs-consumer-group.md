---
id: TASK-54
title: 'E2: Redis stream consumer - last-read-ID vs consumer group'
status: Done
assignee:
  - Mensch
created_date: '2026-12-19 13:58'
updated_date: '2026-12-19 17:47'
labels: []
milestone: m-10
dependencies: []
type: task
ordinal: 58000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
ADR-0007 defers the stream consumer; decide between a single last-read-ID (M6 default) and a consumer group when it is built.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The decision is recorded in ADR-0007 or a new ADR.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: Mensch
created: 2026-12-19 17:47
---
E2 decision: last-read-ID for a future Redis stream consumer (no consumer group) - human decision 2026-12-19.
---
<!-- COMMENTS:END -->
