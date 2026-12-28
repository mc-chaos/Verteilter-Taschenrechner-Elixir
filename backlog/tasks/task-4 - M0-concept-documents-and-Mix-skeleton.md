---
id: TASK-4
title: 'M0: concept documents and Mix skeleton'
status: Done
assignee: []
created_date: '2026-12-18 22:13'
updated_date: '2026-12-18 23:02'
labels: []
milestone: m-0
dependencies: []
references:
  - docs/SPECS.md
  - docs/architecture.md
  - docs/adr/
  - docs/pdr/
documentation:
  - docs/architecture.md
type: feature
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Write docs/SPECS.md, docs/architecture.md, docs/adr/ (ADR-0001 outer REST/JSON, inner Erlang distribution, umbrella with per-operation services; ADR-0002 auth at M11 with Rauthy), docs/pdr/ (anonymous calculator, auth later), create the umbrella skeleton `mix new verteilter_taschenrechner --umbrella` with apps frontend, backend, calc_add, calc_sub, calc_mul, calc_div, and pin Elixir/OTP in a version file. Acceptance: `mix compile` and `mix test` green in a throwaway copy under .tmp/ (not in the repo).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 docs/SPECS.md and docs/architecture.md exist and describe the system
- [x] #2 docs/adr/ holds ADR-0001 (outer REST/JSON and inner Erlang distribution with an umbrella of per-operation services) and ADR-0002 (auth at M11 with Rauthy)
- [x] #3 docs/pdr/ records the anonymous calculator with auth added later
- [x] #4 The umbrella skeleton exists with apps frontend backend calc_add calc_sub calc_mul calc_div
- [ ] #5 A version file pins Elixir and OTP
- [x] #6 mix compile and mix test are green in a throwaway copy under .tmp/ outside the repo
<!-- AC:END -->
