---
id: TASK-55.7
title: Document the required status checks
status: Done
assignee: []
created_date: '2026-12-19 16:40'
updated_date: '2026-12-19 16:48'
labels: []
milestone: m-9
dependencies: []
parent_task_id: TASK-55
type: docs
ordinal: 70000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The Council E3 vote (and the branch protection change, TASK-55.4) requires the list of required checks to be documented together with the protection rule: ExUnit, MegaLinter (native), ShellCheck, Markdown links, CodeQL, Dependency Review, Analyze (actions), strict=false, plus conversation resolution required. docs/quality.md and docs/PROJECT.md still say branch protection is pending (TASK-55.5 was written before the change).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 docs/quality.md lists the required checks and the conversation-resolution rule.
- [x] #2 docs/PROJECT.md no longer says the branch protection is pending.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 16:48
---
Gate PASS (validator). Spot-check on main 5bec9d5: docs/quality.md 'Branch protection on main' lists the seven required checks (ExUnit, MegaLinter (native), ShellCheck, Markdown links, CodeQL, Dependency Review, Analyze (actions)), strict=false, required conversation resolution and the E3 test-PR recommendation (quality.md:198-221). docs/PROJECT.md has no 'branch protection pending' statement (grep: no match). Both ACs met.
---
<!-- COMMENTS:END -->
