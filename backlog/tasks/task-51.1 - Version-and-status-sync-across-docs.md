---
id: TASK-51.1
title: Version and status sync across docs
status: Done
assignee: []
created_date: '2026-12-19 13:32'
updated_date: '2026-12-19 13:55'
labels: []
milestone: m-8
dependencies: []
parent_task_id: TASK-51
type: task
ordinal: 51000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
VERSION (0.2.0) is the single version source. Align every version mention: SECURITY.md:11 (0.0.0), README.md:201 (v0.0.0), docs/SPECS.md:14, docs/architecture.md:9,205-211 (0.1.0), and docs/PROJECT.md:151-153 (M6 still "aktiv", M7 "geplant" - M7 is complete, M8 is now active). A future release (tag) is a separate decision; this task only makes the docs match VERSION.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Every version mention in the docs matches VERSION.
- [x] #2 docs/PROJECT.md shows M7 complete and M8 active.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:55
---
Gate (validator, main 9b7f3da): VERSION=0.2.0. SECURITY.md:11, README.md:199-201 (v0.2.0), docs/SPECS.md:14, docs/architecture.md:9,204-213 and docs/PROJECT.md (M7 abgeschlossen, M8 aktiv) match. grep v0.0.0|0.1.0 over README/SECURITY/docs: only the M1 reconciliation narrative in docs/release-notes.md, which deliberately describes the past state, not a current version claim. All 7 mix.exs at 0.2.0. Caveat outside this task: podman-compose.yml image tags still 0.1.0 while architecture.md lists 0.2.0. AC1, AC2 checked.
---
<!-- COMMENTS:END -->
