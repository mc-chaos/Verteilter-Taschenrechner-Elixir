---
id: TASK-85
title: >-
  [epic] Restart v2: Umsetzung — Software-Artefakte löschen und Taschenrechner
  aus der Doku neu aufbauen
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:50:44Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Workroot TASK-2 (Restart v2): Alle Software-Artefakte des Taschenrechners löschen und die Entwicklung auf Basis der vorhandenen Dokumentation (SPECS, Architektur, ADRs/PDRs) neu starten. Planning-Gate: PASS — Epic, Stories und Tasks sind im Meilenstein M13 zerlegt; Exit-Kriterien im Meilenstein beschrieben. Exit-Kriterien des Epics: (1) Löschung der Produktartefakte gemergt, CI bleibt grün; (2) Umbrella mit calc_proto und vier Rechenservices, Backend, Frontend und Betrieb neu aufgebaut; (3) alle Teil-PRs mit Role-Trailer, grünen Checks und Merge --no-ff gemergt; (4) Tests und Abnahme grün.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Alle Software-Artefakte des Taschenrechners sind gelöscht und der Lösch-PR ist gemergt
- [ ] #2 Der Taschenrechner ist auf Basis der vorhandenen Doku neu aufgebaut (Umbrella, calc_proto, Services, Frontend, Betrieb)
- [ ] #3 Alle Teil-PRs sind mit Role-Trailer, grünen Checks und --no-ff gemergt
<!-- AC:END -->
