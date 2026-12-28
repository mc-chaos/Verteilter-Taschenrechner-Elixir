---
id: TASK-55.1
title: Static and lint CI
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
ordinal: 62000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
shellcheck for the scripts and hooks, a markdown link check and MegaLinter run only locally today (docs/quality.md:38-49). Add a CI workflow for them, one file, with findings failing the job. Owner: warden.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 shellcheck, the markdown link check and MegaLinter run in CI.
- [x] #2 A finding fails the job.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 14:45
---
Test gate PASS (validator), main 6618158, /home/sbrechmann/opencode/opencode-slim-test/Verteilter-Taschenrechner-Elixir
- .github/workflows/lint.yml has the jobs ShellCheck (scripts/ and .githooks/ by shebang), Markdown links (lychee, fail: true) and MegaLinter (native); no step uses continue-on-error, so a finding fails the job.
- Main Lint run 50499857490 on 6618158: success.
- Spot checks exit 0: ls .github/workflows/; grep VALIDATE_ALL_CODEBASE .github/workflows/lint.yml .megalinter.yaml.
AC #1 and #2 demonstrated.
---
<!-- COMMENTS:END -->
