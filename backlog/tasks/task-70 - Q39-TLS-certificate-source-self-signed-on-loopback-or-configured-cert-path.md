---
id: TASK-70
title: 'Q39: TLS certificate source - self-signed on loopback or configured cert path?'
status: Done
assignee:
  - Mensch
created_date: '2026-12-21 20:26'
updated_date: '2026-12-21 20:28'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 95000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Directive 2026-12-21 (item 5): WebUI TLS. Open question for the human: self-signed certificate generated for loopback, or a configured certificate path? Blocks the TLS task. Status open; answer in this task.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Human decides: self-signed on loopback or configured cert path
- [ ] #2 Decision recorded in this task and in the TLS documentation
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-21 20:28
---
Q39 answered by the human (2026-12-21): no ad-hoc self-signed certificate. Instead a small CA container (a compose service) issues the certificates; the pattern is taken from a sister project. The concrete CA pattern details are still being requested via the bus. The implementation of TLS lives in TASK-67.
---
<!-- COMMENTS:END -->
