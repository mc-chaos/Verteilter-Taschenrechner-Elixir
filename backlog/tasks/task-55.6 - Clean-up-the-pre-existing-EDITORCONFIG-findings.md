---
id: TASK-55.6
title: Clean up the pre-existing EDITORCONFIG findings
status: Done
assignee: []
created_date: '2026-12-19 14:24'
updated_date: '2026-12-19 14:46'
labels: []
milestone: m-9
dependencies: []
parent_task_id: TASK-55
ordinal: 67000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
MegaLinter now lints changed files only (VALIDATE_ALL_CODEBASE=false, documented in .megalinter.yaml and .github/workflows/lint.yml) because 68 EDITORCONFIG errors pre-exist in files owned by several roles (README, apps/, docs/abnahme.md, container/Containerfile, ...). Fix them so the full tree passes again; because role-write-scope applies per commit, split the work into one commit per owning role (see docs/agents.md) if needed. Then decide whether VALIDATE_ALL_CODEBASE can go back to true.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 MegaLinter reports no EDITORCONFIG error on the full tree.
- [x] #2 The commits respect the role write scopes.
- [x] #3 The VALIDATE_ALL_CODEBASE setting is reconsidered and documented.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 14:46
---
Test gate PASS (validator), main 6618158, /home/sbrechmann/opencode/opencode-slim-test/Verteilter-Taschenrechner-Elixir
- Main Lint run 50499857490 (full tree, VALIDATE_ALL_CODEBASE true): MegaLinter EDITORCONFIG on 236 files, 0 errors, "Successfully linted all files without errors".
- PR #77 commits 6b05704, e1a8234, 0a4741f all carry Role: warden; paths container/Containerfile, .editorconfig, .github/workflows/lint.yml, .megalinter.yaml lie within warden's scope (docs/agents.md).
- .megalinter.yaml:10-14 documents VALIDATE_ALL_CODEBASE: true; .github/workflows/lint.yml:79-80 refers to it.
AC #1, #2 and #3 demonstrated.
---
<!-- COMMENTS:END -->
