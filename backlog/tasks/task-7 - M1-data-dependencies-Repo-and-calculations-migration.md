---
id: TASK-7
title: 'M1 data: dependencies, Repo and calculations migration'
status: Done
assignee: []
created_date: '2026-12-18 23:06'
updated_date: '2026-12-19 01:12'
labels: []
milestone: m-1
dependencies: []
references:
  - apps/backend
  - mix.exs
  - mix.lock
type: feature
ordinal: 7000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Add the runtime dependencies for the M1 backend (Phoenix/LiveView, Ecto/Postgrex, Redix, OpenTelemetry), configure the Ecto Repo from environment variables and create the calculations migration so the backend can persist results.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Phoenix/LiveView and Ecto/Postgrex and Redix and OpenTelemetry dependencies are added and mix deps.get is green
- [x] #2 The Ecto Repo is configured from environment variables
- [x] #3 A migration creates the calculations table with id uuid and left_operand and right_operand and operator and result and inserted_at
- [x] #4 mix ecto.migrate runs successfully against the compose PostgreSQL
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
created: 2026-12-19 01:12
---
Validation 2026-12-19 (validator): `MIX_HOME=$PWD/.tools/mix mix deps.get` exit 0; deps present (backend: ecto_sql, postgrex, redix, opentelemetry*; frontend: phoenix, phoenix_live_view, opentelemetry*). Migration against the compose PostgreSQL: the exact command documented in the podman-compose header (release eval with Ecto.Migrator) exited 0 with 'Migrations already up'; `\d calculations` in the compose db shows id uuid PK, left_operand, right_operand, operator, result, inserted_at. `mix ecto.migrate -r Backend.Repo` against a local PostgreSQL 16 also exited 0. AC1 and AC4 checked.
---
<!-- COMMENTS:END -->
