---
id: TASK-51.6
title: Fix anchor links to the translated docs
status: Done
assignee:
  - fast-generic
created_date: '2026-12-19 13:59'
updated_date: '2026-12-19 14:03'
labels: []
milestone: m-8
dependencies: []
parent_task_id: TASK-51
type: task
ordinal: 59000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
After docs/testing.md and docs/index.md were translated to English, cross-file anchors pointing at the old German headings are broken - e.g. docs/task-management.md:296 links testing.md#nachweise-müssen-versioniert-sein. The M8 validator found this with an offline check over 440 links (lychee unavailable).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Every anchor into docs/testing.md and docs/index.md resolves to an existing heading.
- [x] #2 An offline link check over the whole docs tree passes.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 14:03
---
Gate (validator, main aa345c3): offline check over 56 files and 440 links reports 0 problems, so every anchor into testing.md and index.md resolves (task-management.md:296 now uses #evidence-must-be-under-version-control). AC1, AC2 checked. Log: /tmp/opencode/m8-validator/linkcheck-aa345c3.log.
---
<!-- COMMENTS:END -->
