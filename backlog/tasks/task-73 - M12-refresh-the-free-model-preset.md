---
id: TASK-73
title: 'M12: refresh the free model preset'
status: Done
assignee: []
created_date: '2026-12-25 22:12'
updated_date: '2026-12-25 22:18'
labels: []
milestone: m-12
dependencies: []
type: chore
ordinal: 98000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The free preset referenced deprecated models; refreshed to the free models that actually start here.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 presets.free routes every agent to working, non-NVIDIA free models
- [x] #2 validate_config.py --preset free reports 0 errors
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-25 22:18
---
Merged as PR #126 (fc1dd1d): the free preset routes all 16 agents to the three free models that start here (deepseek-v4.1-flash-free, flint-v1.1-free, iceman-free); validate_config.py --preset free: 0 errors.
---
<!-- COMMENTS:END -->
