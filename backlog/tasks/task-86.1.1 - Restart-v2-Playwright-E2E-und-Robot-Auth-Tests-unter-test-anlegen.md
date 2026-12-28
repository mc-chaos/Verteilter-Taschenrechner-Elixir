---
id: TASK-86.1.1
title: 'Restart v2: Playwright-E2E- und Robot-Auth-Tests unter test/ anlegen'
status: Done
assignee:
  - prover
created_date: '2026-12-28T14:53:40Z'
updated_date: '2026-12-28T17:47:13Z'
field_updated_at:
  status: '2026-12-28T17:47:13.389Z'
  content: '2026-12-28T17:47:13.389Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.4.1
  - TASK-85.5.1
references:
  - docs/testing.md
parent_task_id: TASK-86.1
type: task
ordinal: 134000
workflow_history:
  - at: '2026-12-28T14:53:40Z'
    status: To Do
  - at: '2026-12-28T16:46:20Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T17:47:13Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
E2E-Suite unter test/ gemäß docs/testing.md neu anlegen: Playwright-Tests für Rechnung, Ergebnis, History und Health; Robot-Framework-Tests für OIDC-Login (positiv/negativ); Observability-Nachweis (OTLP). Ausführung über scripts/acceptance.sh.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Playwright- und Robot-Tests liegen unter test/ und laufen grün
- [x] #2 Observability-Nachweis (Traces/Metriken) ist erbracht
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T16:46:20Z

---

Start: Frontend/Betrieb/Doku sind auf main (a11b87a); prover baut Playwright-E2E- und Robot-Auth-Tests unter test/ in Worktree M13-task-86.1.1-e2e auf und fuhrt sie gegen den Compose-Stack aus.

---

author: orchestrator
created: 2026-12-28T17:47:13Z

---

Erledigt in Commit 9d6f151 (Role: prover, Task: TASK-86.1.1): test/e2e (Playwright, 16 Tests: 4 Operationen, Fehler, History, Health, EN/DE, OIDC Login/Redirect/Logout, Collector-Trace-Nachweis), test/robot (4 Robot-OIDC-Tests), test/README.md inkl. uv run rfbrowser init chromium. Validiert auf main 510c800 ohne Temp-Patches: podman-compose build/up 13 Services, TLS /api/health 200, scripts/acceptance.sh Exit 0 (ExUnit 182 + Playwright 16), Robot 4 passed, Collector-Logs mit Trace-IDs/correlation_id. PR #160 gemergt als 5941cc4; alle Checks gruen.

---
<!-- COMMENTS:END -->
