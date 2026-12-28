---
id: TASK-6
title: 'M1 infra: compose stack for postgres, redis, collector and services'
status: Done
assignee: []
created_date: '2026-12-18 23:06'
updated_date: '2026-12-19 01:12'
labels: []
milestone: m-1
dependencies: []
references:
  - podman-compose.yml
  - config/
type: chore
ordinal: 6000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Define the M1 compose stack so the walking skeleton runs on one host: PostgreSQL 16, Redis 7, otel-collector, frontend, backend and calc_add wired through edge_net and core_net, with only the web UI reachable from the host.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 podman-compose up brings up PostgreSQL 16 and Redis 7 and otel-collector and frontend and backend and calc_add on one host
- [x] #2 Only the web UI is exposed on loopback (port from the environment file with default 8090)
- [x] #3 Networks edge_net and core_net are defined and used by the services
- [x] #4 Healthchecks are defined for the database and Redis
- [x] #5 Images are pinned and containers use a read-only rootfs with cap_drop ALL where possible
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: warden
created: 2026-12-18 23:11
---
Delivered: podman-compose.yml (db, mq, otel-collector on edge_net/core_net), config/config.exs, config/runtime.exs, config/otel-collector.yaml, config/env-template, .gitignore entry. Validations: podman-compose config exit 0; Elixir syntax check exit 0; mix compile exit 0. Blocked: the root environment template cannot be read or written - the security sentinel denies its path and .security/sentinel-allowlist.json has no exception. Commit 8e9e9dc. frontend/backend/calc_add left for TASK-8.
---

created: 2026-12-19 01:12
---
Validation 2026-12-19 (validator): reused the running compose stack - all six services Up on one host (db healthy, mq healthy, otel-collector, frontend, backend, calc_add; db=postgres:16-alpine, mq=redis:7-alpine). `podman-compose config` exit 0. Only published port: frontend 127.0.0.1:8090->4000 (podman ps and podman port agree, no other service publishes). Web UI answers HTTP 200 on http://localhost:8090/. AC1 and AC2 checked.
---
<!-- COMMENTS:END -->
