---
id: TASK-43
title: 'M6 docs: database, queue and collector in architecture, SPECS and ADRs'
status: Done
assignee: []
created_date: '2026-12-19 11:06'
updated_date: '2026-12-19 12:02'
labels: []
milestone: m-6
dependencies: []
type: docs
ordinal: 42000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Goal: the documentation reflects the implemented database, queue and collector behavior, including the decisions from the architecture review (migration service, stream retention, Redis persistence off and no auth, PostgreSQL backup/restore).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 architecture.md and SPECS.md reflect the implemented lifecycle and retention and durability and backup
- [x] #2 ADR-0003 and ADR-0004 reflect the implemented decisions
- [x] #3 docs/PROJECT.md milestone table shows M5 completed and M6 active
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:45
---
Gate M6 (validator) on main 9742da4: #2 ADR-0003 and ADR-0004 reflect the implemented decisions. #3 docs/PROJECT.md milestone table shows M5 abgeschlossen and M6 aktiv. Open: #1 - SPECS.md does not mention the migrate lifecycle, stream retention or backup; architecture.md documents migrate, persistence and backup but not the MAXLEN retention (only ADR-0004 does).
---

author: validator
created: 2026-12-19 12:02
---
Gate M6 follow-up (validator) at 0979a8a: AC1 now demonstrated by PR #53 (089ffee). SPECS.md documents the migration lifecycle, the result stream retention (MAXLEN ~ 10000, no consumer yet) and the database backup/restore procedure; architecture.md names the MAXLEN retention. ACs #2 and #3 were already verified.
---
<!-- COMMENTS:END -->
