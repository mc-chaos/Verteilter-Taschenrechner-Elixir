---
id: TASK-71
title: 'M12: Replace the internal Erlang distribution with gRPC'
status: Done
assignee: []
created_date: '2026-12-21 20:28'
updated_date: '2026-12-22 00:54'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 96000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Directive 2026-12-21 (item 1), answer Q38 in TASK-69: gRPC REPLACES the internal Erlang distribution; it is not added alongside it. The SOAP replacement part of the directive is irrelevant for this project (no SOAP service). Migrate the internal service communication (backend and calc_* services) from Erlang distribution to gRPC.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 An ADR supersedes the Erlang-distribution part of ADR-0001: gRPC is the transport
- [x] #2 A protobuf contract for the calculator operations exists
- [x] #3 Backend and calc_* services talk gRPC instead of Erlang distribution
- [x] #4 Compose files and configuration are updated for gRPC
- [x] #5 ExUnit tests are green
- [x] #6 Documentation (README, docs/*.md, CHANGELOG) is updated
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-22 00:54
---
Gate test (validator), main 1662697: all ACs demonstrated. #1 ADR-0011 (accepted) explicitly supersedes the Erlang-distribution part of ADR-0001. #2 apps/calc_proto/priv/proto/calculator/v1/calculator.proto defines Calculator and Backend services. #3 gRPC servers/stubs in backend and calc_* apps; grep rpc.call/BACKEND_NODE/CALC_*_NODE in apps/*/lib: no match; no Node.connect/:rpc leftovers. #4 podman-compose.yml uses BACKEND_GRPC_PORT 50051 and CALC_ADD_GRPC_PORT 50052; no RELEASE_NODE/BACKEND_NODE in compose or env-template. #5 MIX_HOME=.tools/mix mix test: 48 passed (1 property, 47 tests), exit 0; mix format --check-formatted exit 0. #6 ADR-0011, README.md:104, docs/architecture.md, abnahme, threat-model, SPECS and CHANGELOG M12 section updated.
---
<!-- COMMENTS:END -->
