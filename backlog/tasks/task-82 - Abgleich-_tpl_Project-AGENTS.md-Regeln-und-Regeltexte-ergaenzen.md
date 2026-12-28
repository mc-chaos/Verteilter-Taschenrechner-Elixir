---
id: TASK-82
title: 'Abgleich _tpl_Project: AGENTS.md-Regeln und Regeltexte ergaenzen'
status: Done
assignee: []
created_date: '2026-12-28T12:22:02Z'
updated_date: '2026-12-28T13:09:10Z'
field_updated_at:
  status: '2026-12-28T13:09:10.812Z'
  content: '2026-12-28T13:09:10.812Z'
labels: []
dependencies: []
priority: high
type: docs
ordinal: 107000
workflow_history:
  - at: '2026-12-28T12:22:02Z'
    status: To Do
  - at: '2026-12-28T13:09:10Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Im Template vorhandene Regeln fehlen in Elixir: Freigabe von Rollen- und Berechtigungserweiterungen vor der Umsetzung (docs/workflow.md Abschnitt 7), X-Forwarded-For-Regel fuer Proxy und Client-Adresse (docs/security.md Abschnitt 7, nur falls Proxy genutzt), GitHub-Repo-Einrichtung (delete_branch_on_merge, Wiki aus, Beschreibung und Topics; docs/project-start.md) sowie Skill-Review-Regel. Vorhanden sind Spec vor Code, Council, Agent-Bus, Mensch-Assignee, Backlog-CLI-Recht. Bitte fehlende Regeltexte aus dem Template uebernehmen und anpassen.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Fehlende Regeltexte ergaenzt oder abweichend begruendet dokumentiert
- [x] #2 AGENTS.md und betroffene docs/*-Dateien sind konsistent
- [x] #3 CHANGELOG aktualisiert; Doku-Gates gruen
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T13:09:10Z

---

Abgeschlossen über PR #136 (Merge 0f411b4). Fehlende Regeltexte aus Template übernommen: Freigabe von Rollen-/Berechtigungserweiterungen vor der Umsetzung (AGENTS.md, docs/workflow.md §7, docs/quality.md §7), X-Forwarded-For-Overwrite-Regel für nginx-TLS-Sidecar (docs/security.md §9; Befund: config/webui/nginx.conf nutzt derzeit $proxy_add_x_forwarded_for, Änderung liegt bei warden/TDD), Skill-Review-Regel (AGENTS.md §3, docs/security.md §3), GitHub-Repo-Einstellungen beim Projektstart (docs/project-start.md §1). Abweichung: optionale Template-Sektionen Code-Stil, Done means, Never merges without a human, Maintenance matrix nicht übernommen; 'Never merges without a human' widerspricht der autonomen Merge-Direktive (Mensch 2026-12-21/E2). CHANGELOG aktualisiert, check-docs.sh und skills-review-check.sh grün.

---
<!-- COMMENTS:END -->
