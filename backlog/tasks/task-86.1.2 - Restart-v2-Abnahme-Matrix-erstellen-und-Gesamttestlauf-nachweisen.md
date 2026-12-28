---
id: TASK-86.1.2
title: 'Restart v2: Abnahme-Matrix erstellen und Gesamttestlauf nachweisen'
status: To Do
assignee:
  - prover
created_date: '2026-12-28T14:53:44Z'
labels: []
milestone: m-13
dependencies:
  - TASK-86.1.1
references:
  - docs/testing.md
  - docs/SPECS.md
parent_task_id: TASK-86.1
type: task
ordinal: 135000
workflow_history:
  - at: '2026-12-28T14:53:45Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Abnahme-Matrix für den neu aufgebauten Taschenrechner (je ADR/PDR mindestens ein Test; jede oberflächenrelevante Funktion positiv, negativ und funktionsübergreifend) erstellen und den Gesamtlauf (ExUnit, Property, Playwright, Robot) mit Exit-Codes und Log-Auszügen nachweisen.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Abnahme-Matrix ist erstellt und jeder Eintrag hat einen grünen Testnachweis
- [ ] #2 Gesamttestlauf ist mit Exit-Codes und Log-Pfaden belegt
<!-- AC:END -->
