---
id: TASK-39
title: 'M6 db: indexes and constraints for history'
status: Done
assignee: []
created_date: '2026-12-19 11:06'
updated_date: '2026-12-19 11:45'
labels: []
milestone: m-6
dependencies: []
type: enhancement
ordinal: 38000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Goal: the PostgreSQL history table is fast for the history query and guards its status column. Context: M6 database work per docs/SPECS.md and ADR-0004.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 An index on (inserted_at DESC, id) exists
- [x] #2 A CHECK constraint on status rejects an invalid status value
- [x] #3 EXPLAIN shows the index scan for the history query
- [x] #4 The migration is reversible
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:45
---
Gate M6 (validator) on main 9742da4: all ACs verified on a throwaway postgres. #1 calculations_inserted_at_id_index on (inserted_at DESC, id) in pg_indexes. #2 an invalid status is rejected by calculations_status_check. #3 EXPLAIN ANALYZE of the ordered query uses Index Scan on that index. #4 mix ecto.rollback removes index and constraint, re-migrate restores both; exit 0.
---
<!-- COMMENTS:END -->
