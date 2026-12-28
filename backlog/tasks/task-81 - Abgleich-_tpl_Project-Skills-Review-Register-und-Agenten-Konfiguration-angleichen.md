---
id: TASK-81
title: >-
  Abgleich _tpl_Project: Skills, Review-Register und Agenten-Konfiguration
  angleichen
status: Done
assignee: []
created_date: '2026-12-28T12:22:01Z'
updated_date: '2026-12-28T12:54:47Z'
field_updated_at:
  status: '2026-12-28T12:54:47.068Z'
  content: '2026-12-28T12:54:47.068Z'
labels: []
dependencies: []
priority: high
type: chore
ordinal: 106000
workflow_history:
  - at: '2026-12-28T12:22:02Z'
    status: To Do
  - at: '2026-12-28T12:54:47Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
In .agents/skills fehlen 27 der 74 Template-Skills: architecture-blueprint-generator, audit-integrity, bash-defensive-patterns, bash-linux, bash-scripting, breakdown-epic-pm, breakdown-feature-prd, breakdown-test, ci-cd-security, codeql, create-architectural-decision-record, create-implementation-plan, dependabot, editorconfig, fedora-linux-triage, github-actions-hardening, multi-stage-dockerfile, prd, repo-standardizer, secret-scanning, security-review, structured-autonomy-generate, structured-autonomy-implement, structured-autonomy-plan, test-gap-audit, threat-model-analyst, verification-planning. skills-lock.json hat 21005 Bytes (Template 27799). docs/skills-review.md und scripts/skills-review-check.sh fehlen (Review-Register). Native Agenten (7) und .opencode/plugins/bus-watcher entsprechen dem Template.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Fehlende Template-Skills geprueft und uebernommen oder projektspezifisch begruendet ausgelassen
- [x] #2 skills-lock.json aktualisiert; Hash-Werte stimmen
- [x] #3 docs/skills-review.md als Review-Register angelegt und mit scripts/skills-review-check.sh geprueft
- [x] #4 Skill-Zuordnung in docs/agents.md und CHANGELOG nachgezogen
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T12:54:47Z

---

Abgeschlossen über PR #134 (Merge 442e16e). 27 fehlende Template-Skills übernommen (78 gesamt, 4 projektspezifische Extras behalten); skills-lock.json gemischt (74 Einträge: 70 Template + 4 Extras; Hash-Werte aus Template-Lock, Registry-konsistent); docs/skills-review.md als Register mit 78 Zeilen angelegt, scripts/skills-review-check.sh --strict grün (74/74); Skill-Zuordnung in docs/agents.md, Index-Link, CHANGELOG. Alle Checks grün.

---
<!-- COMMENTS:END -->
