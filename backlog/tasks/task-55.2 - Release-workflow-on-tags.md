---
id: TASK-55.2
title: Release workflow on tags
status: Done
assignee:
  - warden
created_date: '2026-12-19 14:06'
updated_date: '2026-12-19 14:45'
labels: []
milestone: m-9
dependencies: []
parent_task_id: TASK-55
type: task
ordinal: 63000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
docs/workflow.md:181-203 and scripts/release.sh describe the release, but nothing runs it automatically. Add a workflow triggered by `v*` tags: verify the tag matches VERSION, run `scripts/release.sh --dry-run` (or the documented equivalent), create a GitHub Release. One file. Owner: warden.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A v* tag triggers the release workflow.
- [x] #2 The workflow fails if the tag does not match VERSION.
- [x] #3 A dry-run succeeds on a test tag in a PR/branch context.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 14:45
---
Test gate PASS (validator), main 6618158, /home/sbrechmann/opencode/opencode-slim-test/Verteilter-Taschenrechner-Elixir
- release.yml: on push tags v* and workflow_dispatch; tag is checked against VERSION; scripts/release.sh --dry-run; GitHub Release only on push.
- Run 50500133432 (workflow_dispatch on main, input tag v0.2.0): success; log "Tag v0.2.0 stimmt mit VERSION ueberein"; dry run ok; release step skipped.
- Run 50500195935 (input v0.2.1): failure at "Verify tag matches VERSION": "Tag v0.2.1 stimmt nicht mit v0.2.0 aus VERSION ueberein".
- gh release list: empty, no release created.
AC #1 verified from the trigger declaration, #2 and #3 from the runs above.
---
<!-- COMMENTS:END -->
