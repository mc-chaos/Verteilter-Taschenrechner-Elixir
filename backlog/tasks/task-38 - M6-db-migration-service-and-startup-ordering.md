---
id: TASK-38
title: 'M6 db: migration service and startup ordering'
status: Done
assignee: []
created_date: '2026-12-19 11:06'
updated_date: '2026-12-19 11:44'
labels: []
milestone: m-6
dependencies: []
type: feature
ordinal: 37000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Goal: the database migration runs as a one-shot compose service before the app services. Decision from the architecture review: ADR-0003 is corrected accordingly because it claimed a migration container that did not exist. Context: M6 database work per docs/SPECS.md and ADR-0003/0004.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A one-shot migrate service runs before backend and frontend and both wait for its successful exit
- [x] #2 An empty database volume gets the full schema
- [x] #3 A rerun of the migration is a no-op
- [x] #4 ADR-0003 no longer claims a migration container that did not exist
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:44
---
Gate M6 (validator) on main 9742da4: all ACs verified. #1 podman-compose.yml has the one-shot migrate service; backend and frontend depend on service_completed_successfully. #2/#3 throwaway empty DB: all 3 migrations applied; rerun reported "Migrations already up" with exit 0. #4 ADR-0003 describes the migrate service accurately. podman-compose config -q: exit 0.
---
<!-- COMMENTS:END -->
