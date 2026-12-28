---
id: TASK-80
title: 'Abgleich _tpl_Project: Skripte, Hooks und GitHub-Dateien angleichen'
status: Done
assignee: []
created_date: '2026-12-28T12:22:01Z'
updated_date: '2026-12-28T12:44:21Z'
field_updated_at:
  status: '2026-12-28T12:44:21.154Z'
  content: '2026-12-28T12:44:21.154Z'
labels: []
dependencies: []
priority: high
type: chore
ordinal: 105000
workflow_history:
  - at: '2026-12-28T12:44:21Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Abgleich mit _tpl_Project (Stand 2026-12-28). Fehlende Skripte: scripts/backlog-hygiene.sh, scripts/check-docs.sh, scripts/skills-review-check.sh. Abweichende Skripte: scripts/doctor.sh (die beratenden Pruefungen advisory/check-docs fehlen), scripts/clean-tmp.sh, scripts/normalize-markdown.sh, scripts/backlog.sh. Hook 090-prevent-main-commit heisst im Template 090-main-commit-guard; Inhalte weichen ab bei commit-msg/010-conventional-commits, pre-commit/050-markdown-links, pre-commit/060-role-write-scope, pre-push/010-prevent-main-push. bats-Test tests/unit/prevent-main-commit.bats deckt 3 Faelle ab, Template hat 6. Fehlende Dateien: .github/copilot-instructions.md, .cursorrules; PR-Template heisst pull_request_template.md statt PULL_REQUEST_TEMPLATE.md.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Fehlende Skripte uebernommen oder projektspezifisch begruendet ausgelassen
- [x] #2 Hooks und bats-Tests auf Template-Stand gebracht (090-Benennung, Abweichungen geprueft)
- [x] #3 GitHub-Dateien (.github/copilot-instructions.md, PULL_REQUEST_TEMPLATE.md, .cursorrules) ergaenzt
- [x] #4 Doku (Hook-Tabelle, quality.md) und CHANGELOG aktualisiert, Gates gruen
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T12:44:21Z

---

Abgeschlossen über PR #132 (f1b2e59) und Follow-up PR #133 (2066ec8). Skripte backlog-hygiene.sh, check-docs.sh, skills-review-check.sh neu; doctor.sh/clean-tmp.sh/normalize-markdown.sh/backlog.sh angeglichen. Hooks: 090-main-commit-guard, commit-msg Task-Trailer, 050 .agents ausgeschlossen, 060 role_denied_paths + .cursorrules, pre-push Meilenstein-Bindung. GitHub: PULL_REQUEST_TEMPLATE.md, copilot-instructions.md, .cursorrules. bats pre-commit-main-guard 6/6, autohook 2/2. Doku und CHANGELOG aktualisiert, alle Checks grün.

---
<!-- COMMENTS:END -->
