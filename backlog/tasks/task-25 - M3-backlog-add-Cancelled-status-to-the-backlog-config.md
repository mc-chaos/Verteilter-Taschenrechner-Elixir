---
id: TASK-25
title: 'M3 backlog: add Cancelled status to the backlog config'
status: Done
assignee: []
created_date: '2026-12-19 09:22'
updated_date: '2026-12-19 09:36'
labels: []
milestone: m-3
dependencies: []
type: chore
ordinal: 25000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 backlog/config.yml matches docs/task-management.md section 7
- [x] #2 the Cancelled status is usable in the CLI (backlog task edit --status Cancelled)
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 09:36
---
Gate (validator): runtime config verified. AC1: backlog/config.yml statuses [To Do, In Progress, Done, Cancelled] match docs/task-management.md sec. 7 (exact spelling). AC2: CLI probe on scratch task TASK-26 - Bogus rejected ('Invalid status'), --status Cancelled accepted and shown as Cancelled; probe completed afterwards. Note: config.yml edit is uncommitted runtime state by design.
---
<!-- COMMENTS:END -->
