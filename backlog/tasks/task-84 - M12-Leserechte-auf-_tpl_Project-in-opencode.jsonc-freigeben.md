---
id: TASK-84
title: 'M12: Leserechte auf _tpl_Project in opencode.jsonc freigeben'
status: Done
assignee:
  - warden
created_date: '2026-12-28T14:43:56Z'
updated_date: '2026-12-28T14:47:58Z'
field_updated_at:
  status: '2026-12-28T14:47:58.157Z'
  content: '2026-12-28T14:47:58.157Z'
labels: []
milestone: m-12
dependencies: []
priority: high
type: chore
ordinal: 109000
workflow_history:
  - at: '2026-12-28T14:43:56Z'
    status: To Do
  - at: '2026-12-28T14:47:58Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-4, vom Menschen freigegeben: In opencode.jsonc unter agents.<id>.permissions an Ende jeder Agentenliste (letzte Regel gewinnt) fuer alle vorhandenen Agenten (judge, orchestrator, smith, prover, warden, documenter, chronicler) vier Regeln anhaengen: external_directory allow fuer ~/opencode/opencode-slim-test/_tpl_Project/*, edit/write/apply_patch deny fuer denselben Pfad. read-/env-Regeln und Shell-Regeln unveraendert; _tpl_Project selbst wird nicht angefasst.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Alle vorhandenen Agenten haben die vier Regeln am Ende ihrer permissions-Liste
- [x] #2 opencode.jsonc bleibt gueltiges JSONC; read-/env- und Shell-Regeln unveraendert
- [x] #3 Aenderung ueber Worktree/Branch/PR mit Role: warden, Checks gruen, Reload-Gate im Bericht erwaehnt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T14:47:58Z

---

Abgeschlossen über PR #139 (Merge 4648ffe). In opencode.jsonc haben alle 7 Agenten (judge, orchestrator, smith, prover, warden, documenter, chronicler) die vier freigegebenen Regeln am Ende der permissions-Liste (external_directory allow, edit/write/apply_patch deny für ~/opencode/opencode-slim-test/_tpl_Project/*). JSONC validiert, read-/env- und Shell-Regeln unverändert; _tpl_Project nicht angefasst. Alle Checks grün. Reload-Gate: Laufzeitwirkung erst nach bestätigtem Host-Reload.

---
<!-- COMMENTS:END -->
