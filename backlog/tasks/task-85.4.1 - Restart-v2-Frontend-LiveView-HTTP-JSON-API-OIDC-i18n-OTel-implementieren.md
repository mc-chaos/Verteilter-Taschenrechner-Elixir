---
id: TASK-85.4.1
title: >-
  Restart v2: Frontend (LiveView, HTTP/JSON-API, OIDC, i18n, OTel)
  implementieren
status: Done
assignee:
  - smith
created_date: '2026-12-28T14:53:26Z'
updated_date: '2026-12-28T17:38:07Z'
field_updated_at:
  status: '2026-12-28T17:38:07.673Z'
  content: '2026-12-28T17:38:07.673Z'
labels: []
milestone: m-13
dependencies:
  - TASK-85.3.1
references:
  - docs/SPECS.md
  - docs/architecture.md
parent_task_id: TASK-85.4
type: feature
ordinal: 131000
workflow_history:
  - at: '2026-12-28T14:53:26Z'
    status: To Do
  - at: '2026-12-28T15:43:22Z'
    from: To Do
    status: In Progress
  - at: '2026-12-28T16:16:23Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3]}
  - at: '2026-12-28T16:36:44Z'
    from: Done
    status: In Progress
  - at: '2026-12-28T17:38:07Z'
    from: In Progress
    status: Done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Frontend-App gemäß docs/SPECS.md und docs/architecture.md implementieren: Phoenix LiveView-Oberfläche für Ausdruck (zwei Integer-Operanden, ein Operator), HTTP/JSON-API mit 202 und Korrelations-ID (UUID), Ergebnis-, History- und Health-Endpunkte, gRPC-Client zum Backend (50051), OIDC-Anmeldung über Rauthy, EN/DE-Umschalter mit Default Englisch, OTel/OTLP-Export.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 LiveView und HTTP/JSON-API liefern 202 mit Korrelations-ID, Ergebnis, History und Health
- [x] #2 OIDC-Login über Rauthy und EN/DE-Umschalter (Default EN) funktionieren
- [x] #3 OTel/OTLP-Export ist konfiguriert; mix compile und mix test der App sind grün
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-28T15:43:22Z

---

Start: Backend (TASK-85.3.1, Merge 13cb9a0) und config/ (PR 147) sind auf main; smith implementiert Frontend in Worktree M13-task-85.4.1-frontend von main 13cb9a0.

---

author: orchestrator
created: 2026-12-28T16:16:23Z

---

Erledigt in Commit c7bb84f (Role: smith, Task: TASK-85.4.1; rebased auf d479601): Frontend mit LiveView, HTTP/JSON-API (/api/health, /api/calculate, /api/results/:id, /api/history), gRPC-Backend-Client (50051, x-correlation-id/traceparent), OIDC (PKCE/S256, EdDSA, Discovery-Fallback), AuthGuard, EN/DE-Gettext (Default EN), OTel. Lokal deps.get, compile --warnings-as-errors, format check, mix test (70 Tests), Route-/Health-Smoke Exit 0. PR #154 gemergt als d09b4e0; alle Checks gruen (Backend 37, Calc 70).

---

author: orchestrator
created: 2026-12-28T16:36:44Z

---

Befund aus TASK-85.4.2 (prover, Commit 34ea206, 68/75 Frontend-Tests mit lazy_html-Pfad gruen, 7 Fehler + 4 ohne Dep): (F1) Frontend.Oidc.get/1 und fetch_opt/2 nutzen Keyword.get(config, to_string(key)) mit binaerem Key -> Keyword-Liste wirft bei fehlenden Keys/leeren opts; bricht Discovery-Fallback, verify/2-Defaults, /auth/callback, authorization_uri/2. (F2) Test-Dependency lazy_html (only: :test) fehlt in apps/frontend/mix.exs fuer Phoenix.LiveViewTest. Task wieder auf In Progress; smith behebt beides.

---

author: orchestrator
created: 2026-12-28T17:38:07Z

---

F1/F2-Fix in Commit 44e4652 (Role: smith, Task: TASK-85.4.1): Frontend.Oidc config lookup keyword/map/atom/string-safe; lazy_html only: :test ergaenzt. PR #156 gemergt als e73f3ee; Frontend-Tests in PR #157 (a11b87a) mit 75 Tests gruen, gesamt 182 ExUnit. Task wieder Done.

---
<!-- COMMENTS:END -->
