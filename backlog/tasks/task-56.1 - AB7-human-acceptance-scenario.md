---
id: TASK-56.1
title: 'AB7: human acceptance scenario'
status: Done
assignee:
  - Mensch
created_date: '2026-12-19 16:39'
updated_date: '2026-12-19 18:15'
labels: []
milestone: m-10
dependencies: []
parent_task_id: TASK-56
ordinal: 69000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The human runs the acceptance checklist in docs/abnahme.md section 8 against the running stack (started via podman-compose), checks each FR, the EN/DE toggle, error cases and the history, records the result and the AB7.3 outcome in the document.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The checklist in docs/abnahme.md section 8 was executed by the human.
- [x] #2 The result per item is recorded in the document.
- [x] #3 The AB7 outcome is recorded.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 16:51
---
Validator run on main 5bec9d5 (compose stack reused, up 4 h). Acceptance: scripts/acceptance.sh -> exit 0; ExUnit integration PASS, Playwright e2e PASS, Overall PASS. ExUnit 95 passed across 6 apps (frontend 25, backend 33, calc_add 9, calc_sub 8, calc_mul 9, calc_div 11); Playwright 6/6. Log: /tmp/opencode/validator/acceptance-20261219-174842.log

C1-C10 from docs/abnahme.md section 8.2: C1 UI HTTP 200; C2 {"status":"ok"}; C3 state-changing, probed with invalid operator -> HTTP 400 with the documented message and row count unchanged (5 before/after); C4 HTTP 200 with all documented fields for a real id, 404 for unknown id; C5 5 entries newest-first, ?id= excludes the row; C6/C7/C8 psql and redis-cli work (count 5, XLEN 21); C9 runnable, but the raw grep returns 4 traceIds because one sink line is an export batch - filtering by correlation.id yields exactly 1 trace (backend.calculate, backend.redis.publish); C10 not executed (restart changes state), podman-compose restart --help is valid. Suggested C9 note: filter on correlation.id.

FR rows: FR-001..FR-018 each exactly once in section 8.3; section 8.4 error cases map to FR-006/FR-007/FR-009 (all exist). Human-only: AB6 vote (Q37/TASK-52), AB7 outcome, and section 8.5 (FR-014, FR-015, FR-016 order, AB2.4/AB2.5).
---

author: validator
created: 2026-12-19 18:15
---
Validator gate on main 60befd9: docs/abnahme.md has the per-item results (§8.3), no findings (§8.6), the AB6 vote ja/Mensch (§8.7) and the AB7 outcome (§8.8); PR #85 merge 1dec457. AC1-3 demonstrated. Non-blocking: the AB7.3 parenthetical in §8.8 still says the §8.7 vote is pending.
---
<!-- COMMENTS:END -->
