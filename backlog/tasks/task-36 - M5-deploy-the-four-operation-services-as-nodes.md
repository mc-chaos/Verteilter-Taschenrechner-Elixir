---
id: TASK-36
title: 'M5 deploy: the four operation services as nodes'
status: Done
assignee: []
created_date: '2026-12-19 10:23'
updated_date: '2026-12-19 11:04'
labels: []
milestone: m-5
dependencies: []
type: feature
ordinal: 35000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Run the four operator services as named Erlang nodes in the compose stack.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 compose and Containerfile run calc_add/sub/mul/div
- [x] #2 Node names and env are wired in config/runtime.exs and config/env-template
- [x] #3 The stack starts and each node answers an rpc
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 11:04
---
Gate (validator) on main 942615e: podman-compose up -d --build exit 0; all four calc_add/sub/mul/div containers run as named nodes and answer rpc (calc_add@calc-add, calc_sub@calc-sub, calc_mul@calc-mul, calc_div@calc-div; backend rpc 6+3=9, 6-3=3, 6*3=18, 7/2=3); Containerfile has one release target per app; node env is in config/env-template and mirrored in config/runtime.exs (RELEASE_NODE, RELEASE_COOKIE); podman-compose config -q exit 0.
---
<!-- COMMENTS:END -->
