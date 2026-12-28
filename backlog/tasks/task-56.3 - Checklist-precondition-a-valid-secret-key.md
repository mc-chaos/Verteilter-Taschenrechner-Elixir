---
id: TASK-56.3
title: 'Checklist precondition: a valid secret key'
status: Done
assignee:
  - '@governance'
created_date: '2026-12-19 17:24'
updated_date: '2026-12-19 18:15'
labels: []
milestone: m-10
dependencies: []
parent_task_id: TASK-56
ordinal: 73000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
docs/abnahme.md section 8 preconditions do not mention that the stack needs a real SECRET_KEY_BASE (64+ bytes) instead of the compose placeholder `replace-me`; without it every UI request returns 500. Add it to the preconditions with a one-line example how to provide it (see config/env-template), without printing any secret value.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The preconditions name the secret key requirement.
- [x] #2 No secret value is written into the document.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 18:15
---
Validator gate on main 60befd9: docs/abnahme.md §8.1 item 1 names the 64+ byte SECRET_KEY_BASE requirement with a shell example that generates a random value (no secret value in the document); PR #83 merge a26ca33. AC1-2 demonstrated.
---
<!-- COMMENTS:END -->
