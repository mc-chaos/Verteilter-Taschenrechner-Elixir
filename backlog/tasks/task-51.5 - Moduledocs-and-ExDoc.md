---
id: TASK-51.5
title: Moduledocs and ExDoc
status: Done
assignee: []
created_date: '2026-12-19 13:33'
updated_date: '2026-12-19 13:55'
labels: []
milestone: m-8
dependencies: []
parent_task_id: TASK-51
type: task
ordinal: 55000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
All 28 lib modules have @moduledoc but 11 lack @doc for public functions, and no ExDoc is configured. Add the missing @doc for public functions, set up ExDoc per umbrella app (ex_doc as a dev-only dependency in mix.exs with MIX_HOME=.tools/mix), and make the docs build clean.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 mix docs builds for the apps.
- [x] #2 The docs build has no warnings (treated as errors).
- [x] #3 Every public function has a @doc.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:55
---
Gate (validator, main 9b7f3da): mix docs --warnings-as-errors ran for all six apps, exit 0 each, zero warnings (logs docs-*.log under /tmp/opencode/m8-validator/). Public-def scan: 57 public defs across apps/*/lib, all documented (trace_id/1 second clause and handle_info/2 share the @doc of their first clause). mix compile --warnings-as-errors in dev: exit 0. AC1-AC3 checked.
---
<!-- COMMENTS:END -->
