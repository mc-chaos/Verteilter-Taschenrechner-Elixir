---
id: TASK-22
title: 'M3 repo: worktree helper, doctor coverage, README prerequisites'
status: Done
assignee: []
created_date: '2026-12-19 09:22'
updated_date: '2026-12-19 09:36'
labels: []
milestone: m-3
dependencies: []
type: feature
ordinal: 22000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 scripts/worktree.sh supports create/list/remove and is idempotent
- [x] #2 scripts/doctor.sh checks gh, the backlog wrapper, podman and mix
- [x] #3 README lists gh as a prerequisite
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 09:36
---
Gate (validator): PR #30 (d9db30d) + README PR #33 (9c91e6b) verified. AC1: worktree.sh create/list/remove, create and remove are no-ops when already/absent, list exit 0. AC2: doctor.sh checks gh (:176), scripts/backlog.sh (:188), podman (:195), mix (:208). AC3: README.md:20 lists gh as prerequisite.
---
<!-- COMMENTS:END -->
