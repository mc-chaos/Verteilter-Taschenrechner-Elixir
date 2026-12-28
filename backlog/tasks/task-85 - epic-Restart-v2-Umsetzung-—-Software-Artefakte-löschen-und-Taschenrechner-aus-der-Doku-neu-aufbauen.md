---
id: TASK-85
title: >-
  [epic] Restart v2: Umsetzung — Software-Artefakte löschen und Taschenrechner
  aus der Doku neu aufbauen
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:50:44Z'
updated_date: '2026-12-28T17:59:01Z'
field_updated_at:
  status: '2026-12-28T17:59:01.094Z'
  content: '2026-12-28T17:59:01.094Z'
labels: []
milestone: m-13
dependencies: []
references:
  - docs/SPECS.md
  - docs/architecture.md
priority: high
type: task
ordinal: 110000
workflow_history:
  - at: '2026-12-28T14:50:45Z'
    status: To Do
  - at: '2026-12-28T17:59:01Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2 (Restart v2): Alle Software-Artefakte des Taschenrechners löschen und die Entwicklung auf Basis der vorhandenen Dokumentation (SPECS, Architektur, ADRs/PDRs) neu starten. Planning-Gate: PASS — Epic, Stories und Tasks sind im Meilenstein M13 zerlegt; Exit-Kriterien im Meilenstein beschrieben. Exit-Kriterien des Epics: (1) Löschung der Produktartefakte gemergt, CI bleibt grün; (2) Umbrella mit calc_proto und vier Rechenservices, Backend, Frontend und Betrieb neu aufgebaut; (3) alle Teil-PRs mit Role-Trailer, grünen Checks und Merge --no-ff gemergt; (4) Tests und Abnahme grün.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Alle Software-Artefakte des Taschenrechners sind gelöscht und der Lösch-PR ist gemergt
- [x] #2 Der Taschenrechner ist auf Basis der vorhandenen Doku neu aufgebaut (Umbrella, calc_proto, Services, Frontend, Betrieb)
- [x] #3 Alle Teil-PRs sind mit Role-Trailer, grünen Checks und --no-ff gemergt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T17:59:01Z

---

Erledigt: Loesch-PR #141 (e9ad886), Neuaufbau in PRs #144-#161 (Umbrella #158, Calc #145/#146/#148, Backend #149/#152/#153, Frontend #154/#156/#157, Betrieb #147/#159, Doku #155/#161), alle mit Role-Trailer, gruenen Checks und Merge-Commit gemergt. Tests/Abnahme gruen (182 ExUnit, 16 Playwright, 4 Robot, 8 Bats).

---
<!-- COMMENTS:END -->
