---
id: TASK-14
title: 'ADR-0005: OTel/OTLP export and rootless Podman compose topology'
status: Done
assignee: []
created_date: '2026-12-19 01:53'
updated_date: '2026-12-19 02:11'
labels: []
milestone: m-2
dependencies: []
type: docs
ordinal: 14000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 decision documented with the collector and compose topology
- [x] #2 matches podman-compose.yml
- [x] #3 docs/adr updated
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 02:11
---
Gate (validator): PASS. PR #23 merged ADR-0005. Decision documents the collector (contrib 0.114.0, OTLP 4317/4318) and the six-service compose topology with edge/core/app networks; matches podman-compose.yml; docs/adr/README.md index row present. All ACs checked.
---
<!-- COMMENTS:END -->
