---
id: TASK-79
title: 'Abgleich _tpl_Project: Doku-Dateien und Vorlagen nachziehen'
status: Done
assignee: []
created_date: '2026-12-28T12:21:38Z'
updated_date: '2026-12-28T13:03:58Z'
field_updated_at:
  status: '2026-12-28T13:03:58.676Z'
  content: '2026-12-28T13:03:58.676Z'
labels: []
dependencies: []
priority: high
type: docs
ordinal: 104000
workflow_history:
  - at: '2026-12-28T12:21:39Z'
    status: To Do
  - at: '2026-12-28T13:03:58Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Abgleich mit _tpl_Project (Stand 2026-12-28). Fehlende Doku-Dateien: docs/best-practices-code-dokumentation.md, docs/skills-review.md. Fehlende Vorlagen unter docs/templates/: analyse.md, backlog-config.yml, decision.md, epic.md, frage.md, meilensteine.md, meilenstein.md, pdr.md, planung.md, release.md, spike.md, story.md, task.md. Vorlagen aus dem Template uebernehmen und projektspezifisch (Elixir) anpassen, in docs/index.md verlinken.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Fehlende Doku-Dateien aus dem Template uebernommen oder begruendet ausgelassen
- [x] #2 docs/templates um die 13 fehlenden Vorlagen ergaenzt und an Elixir angepasst
- [x] #3 docs/index.md verlinkt alle neuen Dateien; relative Links und Anker gueltig
- [x] #4 Doku-Gates gruen, CHANGELOG nachgezogen, Aenderung ueber Branch und PR
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T13:03:58Z

---

Abgeschlossen über PR #135 (Merge 9c1abcb; ExUnit-Erstlauf Port-Konflikt 50052, Rerun grün). docs/best-practices-code-dokumentation.md und 13 Vorlagen (analyse, backlog-config.yml, decision, epic, frage, meilensteine, meilenstein, pdr, planung, release, spike, story, task) aus Template übernommen und an Elixir/ExDoc/scripts/backlog.sh angepasst; docs/index.md verlinkt alle (594 Links/Anker gültig); CHANGELOG nachgezogen.

---
<!-- COMMENTS:END -->
