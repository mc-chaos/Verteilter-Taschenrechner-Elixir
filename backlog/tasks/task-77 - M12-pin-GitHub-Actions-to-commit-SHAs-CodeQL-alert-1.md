---
id: TASK-77
title: 'M12: pin GitHub Actions to commit SHAs (CodeQL alert #1)'
status: Done
assignee: []
created_date: '2026-12-28 11:40'
updated_date: '2026-12-28 11:48'
labels: []
milestone: m-12
dependencies: []
priority: high
type: chore
ordinal: 102000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
RUND-2026-12-28-GH-CHECK: CodeQL code scanning alert #1 (actions/unpinned-tag, warning) flags erlef/setup-beam@v1 in .github/workflows/ci.yml:66; actions/cache@v6 at line 72 is unpinned as well. Root cause: workflow actions reference mutable tags instead of full commit SHAs. Fix: pin both to the resolved commit SHAs with version comment, and add a regression guard that fails CI and the local lint when any workflow uses a non-SHA action reference.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 All uses: entries in .github/workflows/*.yml are pinned to a 40-hex commit SHA (with version comment); erlef/setup-beam and actions/cache pinned
- [x] #2 Regression guard (script and lint workflow job) fails on unpinned uses: and passes on the pinned workflows
- [x] #3 Workflow YAML valid; shellcheck green; CI checks green; CodeQL alert resolved after merge
- [x] #4 PR merged; worktree and branch removed
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28 11:48
---
RUND-2026-12-28-GH-CHECK: Merged as PR #130 (d1ea024). Pinned erlef/setup-beam@v1 -> 54075bcc5e249e4758d363f27d099f55d843f124 (v1.24.1) and actions/cache@v6 -> 55cc8345863c7cc4c66a329aec7e433d2d1c52a9 (v6.1.0) in .github/workflows/ci.yml. Added scripts/check-action-pins.sh (executable, fails on any uses: not pinned to a 40-hex SHA; optional workflow-dir arg) and lint.yml job action-pins (Action pins) running it; CHANGELOG.md and docs/quality.md updated. Validation: bash -n/shellcheck exit 0, guard passes (15 refs pinned), simulated @v1 tag fails with exit 1 and reports ci.yml:66, YAML parses. PR checks all green (8, incl. Action pins 4s); post-merge CodeQL run on main success, code scanning alert #1 state fixed; CI/Lint runs on main success. Worktree/branch removed, main clean (d1ea024). No Secrets. docs/quality.md ExUnit bullet notes the guard is CI-only, no local hook yet.
---
<!-- COMMENTS:END -->
