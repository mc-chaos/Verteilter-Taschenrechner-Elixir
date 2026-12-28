---
id: TASK-58.6
title: Auth documentation
status: Done
assignee:
  - chronicler
created_date: '2026-12-19 18:19'
updated_date: '2026-12-20 00:21'
labels: []
milestone: m-11
dependencies: []
parent_task_id: TASK-58
type: docs
ordinal: 83000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Update docs/security.md, docs/architecture.md, the threat model, README and CHANGELOG for Rauthy/tokens/secrets. Also fix the stale line in docs/abnahme.md section 8.8: AB7.3 still says the AB6 vote is pending although it was voted ja.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The docs cover Rauthy, tokens and secrets.
- [x] #2 The stale AB6 line is corrected.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-20 00:21
---
Gate Test: PASS (validator). Main checkout at 91c5b18. Merged evidence: PR #95 eb1e38f.
- AC1: docs/security.md §7 covers Rauthy, the OIDC flow, tokens/claims and secrets; docs/architecture.md describes the auth services and flow; docs/threat-model.md lists T1-T7 with mitigations; README and CHANGELOG have the M11 sections.
- AC2: docs/abnahme.md:319 AB7.3 now states the AB6 vote was given as ja (see AB6), no longer pending.
Docs-only task; no new test required. Spot checks on the merged state: MIX_HOME=.tools/mix mix test exit 0 (127 passed); MIX_HOME=.tools/mix mix format --check-formatted exit 0.
Logs: /tmp/opencode/validator-m11/
---
<!-- COMMENTS:END -->
