---
id: TASK-24
title: >-
  M3 release: dependency and release policy (dependabot mix, CodeQL scope,
  version source, baseline tag)
status: Done
assignee: []
created_date: '2026-12-19 09:22'
updated_date: '2026-12-19 09:36'
labels: []
milestone: m-3
dependencies: []
type: chore
ordinal: 24000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 dependabot or renovate covers Hex dependencies and container images; CodeQL covers Elixir or the Python configuration is justified or removed
- [x] #2 the version source discrepancy (pyproject.toml 0.1.0 vs VERSION 0.2.0) is resolved per docs/workflow.md section 5; a baseline tag exists and the pre-push version check passes
- [x] #3 scripts/release.sh documents the release flow
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 09:36
---
Gate (validator): PR #32 (7626de7) verified. AC1: dependabot.yml covers mix (Hex); renovate.json covers container images (Containerfile, podman-compose.yml); CodeQL analyzes actions with the Python config removed and justified in the header. AC2: pyproject.toml 0.2.0 = VERSION 0.2.0; baseline tag v0.2.0 at HEAD; pre-push/020 passes for v0.2.0 (exit 0) and rejects v9.9.9 (exit 1). AC3: release.sh usage documents sources, options, exit codes and references docs/workflow.md sec. 5; --help exit 0.
---
<!-- COMMENTS:END -->
