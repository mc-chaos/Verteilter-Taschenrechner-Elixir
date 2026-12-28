---
id: TASK-74
title: 'M12: orchestrator may use the backlog CLI'
status: Done
assignee: []
created_date: '2026-12-26 02:30'
updated_date: '2026-12-26 02:44'
labels: []
milestone: m-12
dependencies: []
type: chore
ordinal: 99000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Human order of 2026-12-26 (relayed via the workroot session): the orchestrator may use the backlog CLI, the wrapper scripts/backlog.sh and git log. opencode.jsonc gets the allow patterns 'backlog *', '*backlog.sh*' and 'git log*' for the orchestrator bash and shell blocks ('*' stays deny); AGENTS.md, docs/agents.md, docs/task-management.md and the role hook 060-role-write-scope are updated so rule and permission match.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 opencode.jsonc allows 'backlog *', '*backlog.sh*' and 'git log*' for orchestrator bash and shell; '*' stays deny
- [x] #2 AGENTS.md, docs/agents.md, docs/task-management.md and .githooks/hooks/pre-commit/060-role-write-scope match the new permission (orchestrator reads and maintains the backlog via scripts/backlog.sh)
- [x] #3 all checks green and the PR is merged
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-26 02:44
---
Merged as PR #127 (0c1ce5e). opencode.jsonc: orchestrator bash and shell allow 'backlog *', '*backlog.sh*' and 'git log*' ('*' stays deny). AGENTS.md, docs/agents.md, docs/task-management.md and hook 060-role-write-scope allow Role: orchestrator to maintain backlog/ through scripts/backlog.sh; backlog/ stays CLI-only, no direct edit/write. Checks green: CodeQL, Dependency Review, Markdown links, MegaLinter, ShellCheck, ExUnit, Analyze.
---
<!-- COMMENTS:END -->
