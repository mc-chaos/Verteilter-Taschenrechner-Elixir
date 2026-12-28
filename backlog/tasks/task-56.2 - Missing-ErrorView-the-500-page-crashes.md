---
id: TASK-56.2
title: 'Missing ErrorView: the 500 page crashes'
status: Done
assignee:
  - '@smith'
created_date: '2026-12-19 17:24'
updated_date: '2026-12-19 18:15'
labels: []
milestone: m-10
dependencies: []
parent_task_id: TASK-56
ordinal: 72000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Opening the UI without a valid SECRET_KEY_BASE returns 500, but the 500 page itself crashes: `ArgumentError: no "500" html template defined for Frontend.ErrorView (the module does not exist)` via Phoenix.Endpoint.RenderErrors, masking the original error (cookie store expects conn.secret_key_base to be at least 64 bytes). Add the error module/templates (404, 400/422, 500) so errors render a real page, and keep the original error in the logs.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A request that raises renders a 500 page instead of crashing.
- [x] #2 The 404 page exists.
- [x] #3 The original error is logged.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 18:15
---
Validator gate on main 60befd9: error_view.ex with 400/404/422/500 templates; error_view_test.exs asserts a 500 page on a raising request, the 404 page, and the logged original error ("Converted error RuntimeError to 500 response"), red proof d9b635b; mix test exit 0 (frontend 37 passed); PR #84 merge 507a2c7. AC1-3 demonstrated.
---
<!-- COMMENTS:END -->
