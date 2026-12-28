---
id: TASK-1
title: 'Bootstrap: project-start markers and Elixir role paths'
status: Done
assignee: []
created_date: '2026-12-18 22:13'
updated_date: '2026-12-18 22:38'
labels: []
milestone: m-0
dependencies: []
references:
  - docs/projekt-start/
  - docs/agents.md
  - scripts/lib/project-start-checks.sh
documentation:
  - docs/agents.md
type: task
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Write the 13 evidence markers under docs/projekt-start/<key>.ok (keys per scripts/lib/project-start-checks.sh: fragen, runtime, versionsmanager, paketmanager, testframework, webui, datenbank, schnittstellen, deployment, namenskonventionen, abnahmekriterien, lsp-runtime, mcp-runtime), each with date, checker and evidence. Extend the role table in docs/agents.md for Elixir paths (lib/, test/, apps/*/lib, apps/*/test, mix.exs, mix.lock, .formatter.exs, apps/*/mix.exs) and keep config/ with warden.
Facts for evidence: Elixir 1.20.5 / OTP 27 from system packages; mise installed but manages nothing; mix + Hex project-local via MIX_HOME=.tools/mix; tests ExUnit + StreamData + Playwright; web UI Phoenix LiveView; DB PostgreSQL 16 + Redis Streams; interfaces REST/JSON external and Erlang distribution internal; deployment rootless Podman + podman-compose; naming Elixir conventions with English docs; acceptance Playwright per FR; LSP ElixirLS; MCP bus + context7. All interview questions answered (decision record in the bus depot: decision-record-project-start.md).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 All 13 marker files exist under docs/projekt-start/ with the keys from scripts/lib/project-start-checks.sh
- [x] #2 Each marker names its date and its checker and its evidence
- [x] #3 The runtime marker records Elixir 1.20.5 on OTP 27 from system packages
- [x] #4 docs/agents.md lists lib/ and test/ plus apps/*/lib and apps/*/test for the Elixir roles
- [x] #5 docs/agents.md lists mix.exs and mix.lock and .formatter.exs and apps/*/mix.exs and keeps config/ with warden
- [x] #6 scripts/lib/project-start-checks.sh passes for all markers
<!-- AC:END -->
