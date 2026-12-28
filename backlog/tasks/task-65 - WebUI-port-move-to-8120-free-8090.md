---
id: TASK-65
title: 'WebUI port: move to 8120, free 8090'
status: Done
assignee: []
created_date: '2026-12-21 20:26'
updated_date: '2026-12-21 20:43'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 90000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Directive 2026-12-21 (item 4): fixed ports. Elixir services use the block 8120-8129; the WebUI takes 8120 (currently 8090). Update compose, runtime config, docs and e2e.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Compose files expose and use 8120 for the WebUI
- [x] #2 Runtime configuration uses 8120
- [x] #3 Documentation references 8120 (and 8120-8129 as the Elixir block)
- [x] #4 e2e/Playwright base URL uses 8120
- [x] #5 8090 is no longer referenced
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-21 20:38
---
Gate test (validator), main a2163b1: ACs #1, #2, #4 demonstrated - podman-compose.yml uses WEBUI_PORT 8120 (lines 262/305/310); config/runtime.exs:42,45 and config/env-template:31 use 8120; test/e2e/playwright.config.js:23 baseURL http://localhost:8120. OPEN #3: docs reference 8120 (README.md:84, docs/architecture.md:229, docs/abnahme.md:27) but the 8120-8129 Elixir block is documented nowhere (grep: no match). OPEN #5: live 8090 references remain in docs/abnahme.md (lines 161, 179-194, 229, 250: UI/curl/checklist instructions); historic CHANGELOG.md:270 and ADR-0005:54 plus a generic port-range example in .agents/skills/docker-compose/SKILL.md:108 are not counted as live.
---

author: validator
created: 2026-12-21 20:43
---
Gate re-test (validator), main 9d3d971: AC #3 and #5 now demonstrated - docs/abnahme.md:162, README.md:86 and docs/architecture.md:229 document the 8120-8129 block with WebUI on 8120; the only remaining 8090 mentions (abnahme.md:163, README.md:87, architecture.md:229) explicitly state 8090 is no longer used. Live commands C1-C5 and FR-018 use 8120. All ACs checked.
---
<!-- COMMENTS:END -->
