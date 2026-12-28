---
id: TASK-41
title: 'M6 ops: collector and database hardening'
status: Done
assignee: []
created_date: '2026-12-19 11:06'
updated_date: '2026-12-19 11:45'
labels: []
milestone: m-6
dependencies: []
type: chore
ordinal: 40000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Goal: operational hardening for collector and database. Decisions from the architecture review: Redis keeps persistence off (PostgreSQL is the durable store per ADR-0004) and stays without auth on the internal-only network, with that rationale documented. A PostgreSQL backup/restore procedure is written down as a script plus a doc.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The OTel collector has a memory_limiter and a health probe
- [x] #2 The Redis persistence-off and no-auth rationale is documented
- [x] #3 A PostgreSQL backup/restore script exists
- [x] #4 A documented restore procedure exists
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:45
---
Gate M6 (validator) on main 9742da4: all ACs verified. #1 memory_limiter processor and health_check extension in config/otel-collector.yaml. #2 ADR-0004 documents persistence off and no auth with the internal-network rationale. #3 scripts/db-backup.sh and db-restore.sh exist; bash -n and shellcheck exit 0. #4 docs/observability.md section 11 documents the restore procedure.
---
<!-- COMMENTS:END -->
