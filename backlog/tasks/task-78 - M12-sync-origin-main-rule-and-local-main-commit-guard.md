---
id: TASK-78
title: 'M12: sync origin/main rule and local main commit guard'
status: Done
assignee: []
created_date: '2026-12-28 12:03'
updated_date: '2026-12-28 12:13'
labels: []
milestone: m-12
dependencies: []
priority: high
type: chore
ordinal: 103000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
E2-2026-12-28-SYNC-REGEL (human decision 2026-12-28): local main must be synchronized with origin/main regularly and at the latest before starting a new milestone (git fetch origin; git rev-list --left-right --count origin/main...main must be 0\t0). Push is part of the normal workflow; direct pushes to main and changes without PR stay forbidden. Add a pre-commit hook that rejects direct commits on main while allowing merge commits from git merge, with a bats test. Document in AGENTS.md and docs/workflow.md, update docs/quality.md and CHANGELOG.md.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 AGENTS.md (section 1) and docs/workflow.md contain the sync checkpoint rule and state push is normal workflow without an extra human approval
- [x] #2 pre-commit hook rejects direct commits on main but allows merge commits (MERGE_HEAD); shellcheck green
- [x] #3 bats regression test for the hook covers direct commit on main (rejected), commit on task branch (allowed), merge commit on main (allowed), passing
- [x] #4 docs/quality.md hook table and CHANGELOG.md updated; PR green and merged; worktree/branch removed
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28 12:13
---
E2-2026-12-28-SYNC-REGEL: Merged as PR #131 (267de25). Sync rule and mandatory pre-milestone checkpoint documented in AGENTS.md (section 1: push is normal workflow, sync with origin/main before a new milestone via git fetch origin + git rev-list --left-right --count origin/main...main = 0/0) and docs/workflow.md (new subsection + workflow commands); docs/quality.md hook table row and README hook list updated; CHANGELOG.md M12 Added/Changed updated. New pre-commit hook .githooks/hooks/pre-commit/090-prevent-main-commit (mode 100755, shellcheck + bash -n green) rejects direct commits on main and allows merge commits via MERGE_HEAD; pre-push unchanged. Bats regression test tests/unit/prevent-main-commit.bats (3/3 green: direct commit rejected, feature branch allowed, merge on main allowed); autohook.bats 2/2 green. PR checks 8/8 green; post-merge sync count 0 0; bats green on main; worktree/branch removed; main clean (backlog config.yml drift pre-existing, not committed). No Secrets.
---
<!-- COMMENTS:END -->
