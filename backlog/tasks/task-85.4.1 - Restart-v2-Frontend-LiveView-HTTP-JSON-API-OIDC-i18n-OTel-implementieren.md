---
id: TASK-85.4.1
title: >-
  Restart v2: Frontend (LiveView, HTTP/JSON-API, OIDC, i18n, OTel)
  implementieren
status: To Do
assignee:
  - smith
created_date: '2026-12-28T14:53:26Z'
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
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Frontend-App gemäß docs/SPECS.md und docs/architecture.md implementieren: Phoenix LiveView-Oberfläche für Ausdruck (zwei Integer-Operanden, ein Operator), HTTP/JSON-API mit 202 und Korrelations-ID (UUID), Ergebnis-, History- und Health-Endpunkte, gRPC-Client zum Backend (50051), OIDC-Anmeldung über Rauthy, EN/DE-Umschalter mit Default Englisch, OTel/OTLP-Export.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 LiveView und HTTP/JSON-API liefern 202 mit Korrelations-ID, Ergebnis, History und Health
- [ ] #2 OIDC-Login über Rauthy und EN/DE-Umschalter (Default EN) funktionieren
- [ ] #3 OTel/OTLP-Export ist konfiguriert; mix compile und mix test der App sind grün
<!-- AC:END -->
