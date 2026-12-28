---
id: TASK-55.3
title: 'PR CI: ExUnit suite with services'
status: Done
assignee:
  - warden
created_date: '2026-12-19 14:06'
updated_date: '2026-12-19 14:45'
labels: []
milestone: m-9
dependencies: []
parent_task_id: TASK-55
type: task
ordinal: 64000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
There is no CI running the test suite on pull requests. Add a GitHub Actions workflow: ubuntu-latest, OTP 27 / Elixir 1.20, `mix deps.get` with hex caching, `postgres:16` and `redis:7` service containers (see docs/testing.md:130-135 and the env needs in scripts/acceptance.sh:8-14), `mix format --check-formatted` and `mix test`. Keep it one workflow file. Owner: warden.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The workflow runs on pull requests and main.
- [x] #2 Formatting and the ExUnit suite are enforced.
- [x] #3 A run on a PR is green and a rerun shows a cache hit.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 14:45
---
Test gate PASS (validator), main 6618158, /home/sbrechmann/opencode/opencode-slim-test/Verteilter-Taschenrechner-Elixir
- ci.yml: on pull_request and push to main; postgres:16 and redis:7 services; steps mix format --check-formatted and mix test.
- PR #74 statusCheckRollup: ExUnit SUCCESS.
- Main run 50499857466 on 6618158: success; log "Cache hit for: Linux-mix-39734..." and "Cache restored successfully"; gh cache list shows the key (~23.5 MiB). ExUnit results: all passed.
AC #1, #2 and #3 demonstrated.
---
<!-- COMMENTS:END -->
