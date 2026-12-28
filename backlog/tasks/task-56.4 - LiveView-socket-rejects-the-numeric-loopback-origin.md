---
id: TASK-56.4
title: LiveView socket rejects the numeric loopback origin
status: Done
assignee:
  - smith
created_date: '2026-12-19 17:37'
updated_date: '2026-12-19 18:16'
labels: []
milestone: m-10
dependencies: []
parent_task_id: TASK-56
ordinal: 74000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Opening the UI via the numeric loopback address (port 8090) shows the page but never connects the LiveView websocket: the frontend logs "Could not check origin for Phoenix.Socket transport" with that origin, because PHX_HOST defaults to localhost (config/runtime.exs:41) and the endpoint has no explicit check_origin. No calculation reaches the backend, so the user sees no result. The UI is loopback-only, so both loopback names should be accepted (plus the configured PHX_HOST).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The LiveView connects when the UI is opened via localhost and via the numeric loopback address.
- [x] #2 A test covers the accepted origin.
- [x] #3 The accepted origins are documented.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 18:16
---
Validator gate on main 60befd9: endpoint.ex check_origin MFA origin_allowed? accepts PHX_HOST plus localhost and 127.0.0.1 on the UI port; endpoint_origin_test.exs covers accept/reject (6 accept/reject cases) and the moduledoc documents the accepted origins; mix test exit 0 (frontend 37 passed); PR #86 merge 3889e92. AC1-3 demonstrated (origin acceptance unit-tested, no browser e2e in this gate).
---
<!-- COMMENTS:END -->
