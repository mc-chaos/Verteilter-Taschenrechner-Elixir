---
id: TASK-50
title: M7 acceptance report
status: Done
assignee: []
created_date: '2026-12-19 12:05'
updated_date: '2026-12-19 13:27'
labels: []
milestone: m-7
dependencies: []
type: docs
ordinal: 49000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Final M7 acceptance report; AB7 stays with the human.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 docs/abnahme.md is filled with the real parameters and evidence per FR.
- [x] #2 The AB5 table and the AB6 votes are included.
- [x] #3 The AB7 scenario is handed to the human.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:08
---
M7 gate (validator) on main 9c257db. AC3: AB7 scenario documented in abnahme-bericht.md section 8 and handed over (pending the human; the AC says handed, not confirmed). AC1 open: docs/abnahme.md still has unresolved placeholders (html-tag, projekt-spezifische Ergaenzungen) and the FR evidence is in abnahme-bericht.md. AC2 open: AB5 table included, but no AB6 votes are included (AB6.1: no vote recorded).
---

author: validator
created: 2026-12-19 13:27
---
M7 re-gate (validator) on main dbe6eff. AC1: docs/abnahme.md is filled - parameters with values and sources (section 1), FR matrix (section 9), execution evidence (section 6), and abnahme-bericht.md is now a redirect stub. AC2: AB5 table included (section 6) and the AB6 gate votes are included (section 7, PR-38..41 table). Caveat: AB5.1 is still 'not met' (F4) and AB6.1 has no vote on the document yet - inclusion is satisfied, the acceptance status stays open. AC3 (AB7 handed over) unchanged; AB7 stays pending the human. PR #65 (30bf0a2). All ACs checked.
---
<!-- COMMENTS:END -->
