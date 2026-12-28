---
id: TASK-18
title: 'Q1: VERSION write scope'
status: Done
assignee:
  - Mensch
created_date: '2026-12-19 02:01'
updated_date: '2026-12-19 09:17'
labels: []
milestone: m-2
dependencies: []
type: task
ordinal: 18000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
VERSION is outside every role's write scope, so the release task TASK-16 is blocked; recommendation is to add VERSION to warden's write scope, alternative is to drop VERSION and use only mix.exs.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Human answers whether VERSION may be added to warden's write scope
- [x] #2 If yes: hook, docs/agents.md and host permissions are updated by a warden/governance lane
- [x] #3 If no: the version source stays mix.exs only and docs/workflow.md section 5 is updated
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 09:17
---
Gate (validator): Q1 answered YES by the human: Bestätigt: VERSION gehört in die Schreibhoheit von warden. Council vote from opencode-slim-test: Re: Council Q1: ja. Verified on main @ ce41f48 (PR #25, 3283145): .githooks/hooks/pre-commit/060-role-write-scope:94 lists VERSION for warden, docs/agents.md:33 lists VERSION in warden's write scope, and .opencode/oh-my-opencode-slim.json allows VERSION (lines 976, 999, 1043, 1066). AC#1 and AC#2 met; AC#3 N/A because the answer was yes.
---
<!-- COMMENTS:END -->
