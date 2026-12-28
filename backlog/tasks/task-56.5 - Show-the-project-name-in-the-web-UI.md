---
id: TASK-56.5
title: Show the project name in the web UI
status: Done
assignee:
  - smith
created_date: '2026-12-19 17:38'
updated_date: '2026-12-19 18:16'
labels: []
milestone: m-10
dependencies: []
parent_task_id: TASK-56
type: feature
ordinal: 75000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The human cannot tell the sister projects apart when several calculator UIs look identical. Show the project name "Verteilter Taschenrechner" (with the stack, e.g. "Elixir") visibly in the UI header/title so it is clear which project is open. Check apps/frontend/lib/frontend/layouts.ex, the root template, the LiveView and the EN/DE gettext strings (the name itself is a proper noun, but any surrounding label must exist in both languages).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The project name is visible in the UI header/title.
- [x] #2 The page title contains the project name.
- [x] #3 A test asserts the rendered name.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 18:16
---
Validator gate on main 60befd9: layouts.ex renders the name in the header and in the <title>; project_header_test.exs asserts the rendered name (EN/DE gettext strings included); mix test exit 0 (frontend 37 passed); PR #87 merge b2046e5. AC1-3 demonstrated.
---
<!-- COMMENTS:END -->
