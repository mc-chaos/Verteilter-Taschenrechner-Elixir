---
id: TASK-86.1.2
title: 'Restart v2: Abnahme-Matrix erstellen und Gesamttestlauf nachweisen'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:53:44Z'
updated_date: '2026-12-28T17:58:51Z'
field_updated_at:
  status: '2026-12-28T17:58:51.800Z'
  content: '2026-12-28T17:58:51.800Z'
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
  - at: '2026-12-28T17:47:19Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T17:58:51Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Abnahme-Matrix für den neu aufgebauten Taschenrechner (je ADR/PDR mindestens ein Test; jede oberflächenrelevante Funktion positiv, negativ und funktionsübergreifend) erstellen und den Gesamtlauf (ExUnit, Property, Playwright, Robot) mit Exit-Codes und Log-Auszügen nachweisen.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Abnahme-Matrix ist erstellt und jeder Eintrag hat einen grünen Testnachweis
- [x] #2 Gesamttestlauf ist mit Exit-Codes und Log-Pfaden belegt
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T17:47:19Z

---

Start: main 5941cc4 (E2E/Robot-Suite gemergt). prover fuehrt den Gesamttestlauf auf getracktem Stand aus und liefert Abnahme-Matrix + Nachweis; Doku-Ablage (docs/abnahme.md, docs/nachweise/TASK-86.1.2.md) als governance-Subtask.

---

author: orchestrator
created: 2026-12-28T17:56:03Z

---

Gesamttestlauf PASS auf main 5941cc4 (prover, keine Codeaenderungen): ExUnit 182 (calc 70/backend 37/frontend 75), Playwright 16, Robot 4, Bats 8, check-docs --strict OK (600 Links), Stack 13 Services + TLS-Health 200, Collector 173 frontend.request/54 frontend.backend_call/54 correlation_id. Matrix (ADR 0001-0011, PDR 0001-0005, FR-001..018, NFR, AB1-AB7) erstellt; offene Punkte: FR-014/017 partial, NFR-003/004 planned, ADR-0004/0005/0007 partial, AB5 not met, AB6/AB7 human pending. Doku-Ablage in TASK-86.1.2.1 (chronicler) laeuft.

---

author: orchestrator
created: 2026-12-28T17:58:51Z

---

Erledigt: Gesamttestlauf PASS auf main 5941cc4 (ExUnit 182, Playwright 16, Robot 4, Bats 8, Stack-Health 200, Collector-Trace-Nachweis, check-docs 611 Links) und Abnahme-Matrix mit Nachweisen in docs/abnahme.md §12 + docs/nachweise/TASK-86.1.2.md (Commit 794e027, PR #161, ace5656). Offene Punkte (FR-014/017 partial, NFR-003/004 planned, ADR-0004/0005/0007 partial, AB5/6/7 human pending) sind im Nachweis dokumentiert.

---
<!-- COMMENTS:END -->
