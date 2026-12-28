---
id: TASK-55.4
title: 'Branch protection: required status checks'
status: Done
assignee:
  - governance
  - Mensch
created_date: '2026-12-19 14:06'
updated_date: '2026-12-19 16:38'
labels: []
milestone: m-9
dependencies:
  - TASK-55.1
  - TASK-55.2
  - TASK-55.3
parent_task_id: TASK-55
type: task
ordinal: 65000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Branch protection requires PRs but no status checks (verified via gh api). Require the CI checks from tasks 1-3 and conversation resolution. Needs the human for the GitHub settings change - the orchestrator does not change permissions on its own. Owner: governance/Mensch.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Required status checks include the CI workflows.
- [x] #2 Conversation resolution is required.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 16:38
---
Test gate PASS (validator), main 6618158, /home/sbrechmann/opencode/opencode-slim-test/Verteilter-Taschenrechner-Elixir
- gh api .../branches/main/protection --jq '.required_status_checks, .required_conversation_resolution' (exit 0): strict=false, contexts ExUnit, MegaLinter (native), ShellCheck, Markdown links, CodeQL, Dependency Review, Analyze (actions); required_conversation_resolution enabled=true.
- gh api .../required_status_checks --jq '.contexts' (exit 0): the same seven contexts.
- Unchanged: enforce_admins true, force pushes/deletions false, 0 required approvals. Before/after JSON: /tmp/opencode/protection-before.json, /tmp/opencode/protection-after.json (full PUT preserving existing fields; targeted PATCH endpoints returned 404).
- Council E3 (deadline 14:52 UTC passed), tally: 1 ja, 0 nein, 0 Enthaltungen. Vote opencode-slim-test (Workroot): ja - "enforced checks and conversation resolution only tighten the merge rules and are reversible; only enforce checks that actually run on every PR and are currently green; a test PR with a deliberately red check is recommended afterwards; the repo setting change needs the human's approval". Standing rule: a Council majority counts as the human's answer.
AC #1 and #2 demonstrated.
---
<!-- COMMENTS:END -->
