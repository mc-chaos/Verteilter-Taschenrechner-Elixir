---
id: TASK-21
title: 'M3 repo: decide .github ownership and extend the role table'
status: Done
assignee: []
created_date: '2026-12-19 09:22'
updated_date: '2026-12-19 09:36'
labels: []
milestone: m-3
dependencies: []
type: chore
ordinal: 21000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 docs/agents.md names the owning role for PR/issue templates and CODEOWNERS
- [x] #2 the decision is recorded (ADR/PDR or docs) and .githooks role write scope matches the table
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 09:36
---
Gate (validator): PR #29 (436c00d) verified. AC1: docs/agents.md:33 assigns .github/ to warden. AC2: decision recorded in docs/agents.md; hook 060-role-write-scope changed .github/workflows/ -> .github/ in the same PR, matching the table. No ADR/PDR, docs record used.
---
<!-- COMMENTS:END -->
