---
id: TASK-2
title: 'Bootstrap: write-scope hook, ElixirLS and project-local Hex/Rebar'
status: Done
assignee: []
created_date: '2026-12-18 22:13'
updated_date: '2026-12-18 22:38'
labels: []
milestone: m-0
dependencies: []
references:
  - .githooks/hooks/pre-commit/060-role-write-scope
  - opencode.jsonc
  - docs/lsp.md
  - docs/tools.md
documentation:
  - docs/lsp.md
  - docs/tools.md
type: task
ordinal: 2000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Extend .githooks/hooks/pre-commit/060-role-write-scope for the Elixir paths. Install ElixirLS project-local under .tools/ and add an lsp entry to opencode.jsonc. Add the context7 MCP server to opencode.jsonc. Make Hex and Rebar available project-local via MIX_HOME=.tools/mix. Document the exact commands in docs/lsp.md and docs/tools.md.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 060-role-write-scope accepts the Elixir paths for the owning roles
- [x] #2 ElixirLS is installed under .tools/ and opencode.jsonc has an lsp entry for it
- [x] #3 opencode.jsonc registers the context7 MCP server
- [x] #4 Hex and Rebar resolve with MIX_HOME=.tools/mix in a clean shell
- [ ] #5 docs/lsp.md and docs/tools.md contain the exact install and run commands
<!-- AC:END -->
