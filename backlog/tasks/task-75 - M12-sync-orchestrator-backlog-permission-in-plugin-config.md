---
id: TASK-75
title: 'M12: sync orchestrator backlog permission in plugin config'
status: Done
assignee: []
created_date: '2026-12-26 02:45'
updated_date: '2026-12-26 02:49'
labels: []
milestone: m-12
dependencies: []
type: chore
ordinal: 100000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Follow-up to TASK-74, confirmed by the workroot (human order of 2026-12-26 covers it): .opencode/oh-my-opencode-slim.json gets the same orchestrator bash/shell allow patterns as opencode.jsonc ('backlog *', '*backlog.sh*', '*git log*' already present); '*' stays deny, edit/write for backlog/ stay blocked.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 .opencode/oh-my-opencode-slim.json allows 'backlog *' and '*backlog.sh*' for orchestrator bash and shell; '*' stays deny; edit/write for backlog/ stay denied
- [x] #2 JSON valid and validator reports 0 errors
- [x] #3 all checks green and the PR is merged
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-26 02:49
---
Merged as PR #128 (5364cc5). .opencode/oh-my-opencode-slim.json: orchestrator agent bash and shell allow 'backlog *' and '*backlog.sh*' ('*' stays deny; '*git log*' already allowed; edit/write stay denied); description mentions backlog maintenance via scripts/backlog.sh. JSON_OK, validate_config.py 0 errors; checks green (Analyze, CodeQL, Dependency Review, ExUnit, Markdown links, MegaLinter, ShellCheck). Note: the warden commit initially landed on local main; fixer moved it to the branch, reset local main to 0c1ce5e before pushing, then merged PR #128.
---
<!-- COMMENTS:END -->
