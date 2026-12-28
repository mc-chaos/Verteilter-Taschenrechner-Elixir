---
id: TASK-51.4
title: Acceptance reconciliation and ADR/PDR for open decisions
status: Done
assignee: []
created_date: '2026-12-19 13:32'
updated_date: '2026-12-19 13:55'
labels: []
milestone: m-8
dependencies: []
parent_task_id: TASK-51
type: task
ordinal: 54000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
docs/abnahme.md is stale after M7: the language toggle exists (apps/frontend/lib/frontend/layouts.ex:25-26) although :151 says otherwise, AB1.1/F2 is obsolete (test/e2e/tests/calculator.spec.js:237-245), and AB6 is still unvoted (:111-123). Refresh the document with current evidence and record the still-open architecture decisions as ADR/PDR: the FR-018 language toggle, the XREAD/polling choice (Redis last-read-id was deferred, M6), and the history UI. The AB6 vote itself is the human's; leave it pending and say so.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 docs/abnahme.md matches the current implementation, backed by fresh evidence.
- [x] #2 Each open decision has an ADR or PDR.
- [x] #3 AB6 is marked as pending the human vote.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:55
---
Gate (validator, main 9b7f3da): spot-checked abnahme.md against the code - language switch at layouts.ex:30-33 confirmed, localization_test.exs:19,30,41 confirmed, OPERATIONS loop at calculator.spec.js:237-269 confirmed, AB1.1 partial with F2 withdrawn, FR-018 listed as implemented. Open decisions recorded: ADR-0007 (XREAD consumer deferred), ADR-0008 (results and history via backend/PostgreSQL), PDR-0003 (bilingual UI); all indexed. AB6 wording judged: 'PENDING THE HUMAN VOTE' plus AB6.1 'pending the human vote' and 'stays open until the human votes' - no vote is claimed. AC1-AC3 checked (spot-check, not a full line-by-line audit).
---
<!-- COMMENTS:END -->
