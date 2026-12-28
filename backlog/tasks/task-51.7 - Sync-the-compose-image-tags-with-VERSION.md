---
id: TASK-51.7
title: Sync the compose image tags with VERSION
status: Done
assignee:
  - warden
created_date: '2026-12-19 13:59'
updated_date: '2026-12-19 14:03'
labels: []
milestone: m-8
dependencies: []
parent_task_id: TASK-51
type: task
ordinal: 60000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
podman-compose.yml image tags say 0.1.0 while VERSION is 0.2.0 and docs/architecture.md now says 0.2.0 (M8 validator finding). Decide in the task whether the tags should reference the version variable or be updated; the deployed stack must keep working.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The image tags match VERSION.
- [x] #2 podman-compose config is valid.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 14:03
---
Gate (validator, main aa345c3): seven image tags use ${APP_VERSION:-0.2.0}, matching VERSION 0.2.0; grep 0.1.0 in podman-compose.yml and docs/architecture.md finds nothing (exit 1). podman-compose config: exit 0, all vt-elixir images resolve to 0.2.0. AC1, AC2 checked. Log: /tmp/opencode/m8-validator/compose-config.log.
---
<!-- COMMENTS:END -->
