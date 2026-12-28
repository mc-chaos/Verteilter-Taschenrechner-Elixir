---
id: TASK-69
title: 'Q38: gRPC architecture - replace Erlang distribution or add it?'
status: Done
assignee:
  - Mensch
created_date: '2026-12-21 20:26'
updated_date: '2026-12-21 20:28'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 94000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Directive 2026-12-21 (item 1): gRPC instead of SOAP is not applicable (no SOAP service). Open architecture question for the human: should gRPC replace the internal Erlang distribution or be added alongside it? Status open; answer in this task.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Human decides: replace Erlang distribution or add gRPC
- [ ] #2 Decision recorded in this task and as ADR/PDR
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-21 20:28
---
Q38 answered by the human (2026-12-21): gRPC REPLACES the internal Erlang distribution; it is not added alongside it. The SOAP replacement part of the directive is irrelevant for this project (no SOAP service). Reasoning: one transport for the internal service communication instead of two parallel stacks; the gRPC migration is tracked in its own M12 task, including an ADR that supersedes the Erlang-distribution part of ADR-0001.
---
<!-- COMMENTS:END -->
