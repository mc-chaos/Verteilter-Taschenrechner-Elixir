---
id: TASK-10
title: 'M1 observability and docs: OTLP export, start command, README'
status: Done
assignee: []
created_date: '2026-12-18 23:06'
updated_date: '2026-12-19 01:37'
labels: []
milestone: m-1
dependencies: []
references:
  - README.md
  - docs/observability.md
  - apps/frontend
  - apps/backend
type: docs
ordinal: 10000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Make the M1 skeleton observable and documented: OTel SDK and OTLP export in frontend, backend and calc_add, trace propagation across the distribution hop, one correlated log line per calculation and a README that explains how to start the stack and see traces.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The OTel SDK in frontend and backend and calc_add exports OTLP to the collector
- [x] #2 Trace context is propagated across the distribution hop
- [x] #3 README documents the single start command and how to see traces
- [x] #4 One log line per calculation carries a correlation ID
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
created: 2026-12-19 01:13
---
Validation 2026-12-19 (validator): AC1 open - frontend and backend releases run the SDK and export OTLP (collector shows spans with service.name frontend and backend), but calc_add declares only opentelemetry_api and has no SDK of its own; its calc_add.add span is exported through the backend node, not from calc_add. AC2 checked - collector trace 11348874c52105989657090e8bb9a41c: frontend.backend_call (root) -> backend.calculate (parent f8f9b551f1508abb) -> calc_add.add and backend.redis.publish. AC3 checked - README 'Running locally' documents `podman-compose up -d`; the Observability section explains OTLP endpoint and the collector debug output. AC4 checked - frontend log line 'frontend: calculation <uuid> finished' carries the correlation ID; the backend worker sets Logger.metadata(correlation_id).
---

author: validator
created: 2026-12-19 01:37
---
Validation 2026-12-19 (validator): AC1 checked - commit 7c17d21 adds the OTel SDK and OTLP exporter to apps/calc_add/mix.exs. Rebuilt the calc_add image from main and restarted the container: the release starts [:opentelemetry, :opentelemetry_exporter, :opentelemetry_api], logs 'OTLP exporter successfully initialized', and the otel-collector received a span named calc_add.add with resource service.name=calc_add, service.instance.id=calc_add@calc-add (trace 78c393fd1861da7bce7038ccdb3cf26f, calc.left=4, calc.right=5). Frontend and backend export OTLP as before (collector shows service.name frontend and backend). All four ACs checked -> Done.
---
<!-- COMMENTS:END -->
