---
id: TASK-58.3
title: Protect LiveView and the API
status: Done
assignee:
  - smith
created_date: '2026-12-19 18:19'
updated_date: '2026-12-20 00:57'
labels: []
milestone: m-11
dependencies: []
parent_task_id: TASK-58
type: task
ordinal: 80000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Add an on_mount for the LiveView and plugs for /api/*. Produce a route inventory listing every route with its protection; unauthenticated requests get a redirect (UI) or 401 (API).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Every route is listed in the inventory with its protection.
- [x] #2 Unauthenticated API calls get 401.
- [x] #3 The LiveView redirects to login.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-20 00:22
---
Gate Test: PARTIAL (validator). Main checkout at 91c5b18. Merged evidence: PR #93 33ec23a.
- AC2: apps/frontend/test/frontend/route_protection_test.exs - GET /api/history, GET /api/results/:id and POST /api/calculate without a session get 401 (calculate before CSRF); GET /api/health stays public. Pass.
- AC3: same file - GET / without a session redirects to /auth/login. Pass.
Open:
- AC1: the route inventory in the apps/frontend/lib/frontend/router.ex moduledoc misses /auth/oidc-discovery (router.ex:76, added later in 08e1ddf), so not every route is listed with its protection. Add it as public.
Commands: MIX_HOME=.tools/mix mix test exit 0 (127 passed); MIX_HOME=.tools/mix mix format --check-formatted exit 0.
Logs: /tmp/opencode/validator-m11/
---

author: validator
created: 2026-12-20 00:57
---
Gate Test: PASS (validator). Main checkout 06b5852 (PR #99 a4128dc).
- AC1 (route inventory): apps/frontend/lib/frontend/router.ex moduledoc now lists all 9 router routes with method and protection, including /auth/oidc-discovery (inventory line 17, route line 77) - the earlier open point is resolved. Cross-checked against the routes defined in the file: complete.
- AC2/AC3 were already checked (route_protection_test.exs:30, :37, :44, :67).
Commands: MIX_HOME=.tools/mix mix test exit 0 (34 passed); MIX_HOME=.tools/mix mix format --check-formatted exit 0.
Logs: /tmp/opencode/validator-logs/mix-test-06b5852-1797728079.log
---
<!-- COMMENTS:END -->
