---
id: TASK-86.1.2.1
title: 'Restart v2: Abnahme-Matrix und Nachweise in docs/ ablegen'
status: Done
assignee:
  - '@chronicler'
created_date: '2026-12-28T17:47:32Z'
updated_date: '2026-12-28T17:58:51Z'
field_updated_at:
  status: '2026-12-28T17:58:51.727Z'
  content: '2026-12-28T17:58:51.727Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/abnahme.md
  - docs/testing.md
parent_task_id: TASK-86.1.2
type: docs
ordinal: 140000
workflow_history:
  - at: '2026-12-28T17:47:33Z'
    status: To Do
  - at: '2026-12-28T17:47:39Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T17:58:51Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Nach dem E2E- und Gesamttestlauf (TASK-86.1.2) die M13-Abnahme-Matrix (je ADR/PDR mindestens ein Test; oberflaechenrelevante Funktionen positiv, negativ, funktionsuebergreifend) in docs/abnahme.md ablegen, den Gesamtlauf mit Exit-Codes/Log-Auszuegen unter docs/nachweise/TASK-86.1.2.md belegen und veraltete Doku-Stellen bereinigen (docs/testing.md Testinventar/Pending-Hinweise, README/CHANGELOG/PROJECT, docs/security.md Rauthy-Image-Typo sebadoh -> sebadob).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 docs/abnahme.md enthaelt die M13-Abnahme-Matrix mit gruenem Testnachweis je Eintrag
- [x] #2 docs/nachweise/TASK-86.1.2.md belegt den Gesamttestlauf mit Exit-Codes und Log-Auszuegen
- [x] #3 docs/testing.md, README.md, CHANGELOG.md, docs/PROJECT.md und docs/security.md sind bereinigt; scripts/check-docs.sh --strict ist gruen
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T17:47:39Z

---

Start: chronicler bereinigt in Worktree M13-task-86.1.2.1-docs die veralteten Doku-Stellen (testing.md, README, CHANGELOG, PROJECT, security.md Typo, abnahme.md Hinweis); Matrix/Nachweis folgen nach prover-Report aus TASK-86.1.2.

---

author: orchestrator
created: 2026-12-28T17:58:51Z

---

Erledigt in Commit 794e027 (Role: governance, Task: TASK-86.1.2.1): docs/nachweise/TASK-86.1.2.md (Gesamttestlauf, ADR/PDR/FR/NFR/AB-Matrix, Invarianten-Block, offene Punkte), docs/abnahme.md §12 M13-Matrix, docs/index.md Link, docs/testing.md/README/CHANGELOG/PROJECT/SPECS/architecture an M13-Stand (182 ExUnit, 16 Playwright, 4 Robot, 2/8 Bats); docs/security.md war bereits korrekt (sebadob). scripts/check-docs.sh --strict Exit 0 (611 Links/Anker). PR #161 gemergt als ace5656; alle Checks gruen; geprueften Pfade seit 9d6f151 unveraendert.

---
<!-- COMMENTS:END -->
