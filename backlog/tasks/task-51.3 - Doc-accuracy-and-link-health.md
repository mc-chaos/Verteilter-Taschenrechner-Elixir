---
id: TASK-51.3
title: Doc accuracy and link health
status: Done
assignee: []
created_date: '2026-12-19 13:32'
updated_date: '2026-12-19 14:03'
labels: []
milestone: m-8
dependencies: []
parent_task_id: TASK-51
type: task
ordinal: 53000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Fix the stale spots found in the M8 recon: README.md:79 cites TASK-8, README.md:82 says PORT although the host port is WEBUI_PORT (podman-compose.yml:226), the hook list README.md:235-247 misses 060/070/080, docs/index.md misses release-notes.md and has a stale backlog note (:92-96), docs/testing.md:77,157 placeholders (AB4.2/F3), docs/architecture.md:20-22 and docs/SPECS.md:83 say "planned" for features that exist (FR-018 language toggle, bilingual UI). Also remove German prose from English docs per AGENTS.md section 4. Do NOT touch version strings (task 1 owns them).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 An offline link check (lychee) passes for the documentation.
- [x] #2 No stale TASK-8 reference or PORT claim remains.
- [x] #3 The hook list in README.md is complete.
- [x] #4 No German prose remains in English docs.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:55
---
Gate (validator, main 9b7f3da): AC2 no TASK-8 reference and no PORT claim left (README.md:83 uses WEBUI_PORT). AC3 README hook list matches .githooks/hooks: pre-commit 010-080, pre-push 010-040, commit-msg/010, post-merge/010, post-checkout/010. AC4 no German prose in the English docs; remaining hits are German anchor fragments (testing.md:85,227, README.md:201) and template tokens in abnahme.md:28,33. AC1 OPEN: lychee is not installed here and cannot be installed, so the named check could not run; an equivalent offline link check over 56 files and 440 links found one broken anchor: docs/task-management.md:296 points to testing.md#nachweise-müssen-versioniert-sein, a heading that no longer exists after testing.md was translated to English. Log: /tmp/opencode/m8-validator/linkcheck.log.
---

author: validator
created: 2026-12-19 14:03
---
Gate (validator, main aa345c3): AC1 judged PASS. lychee itself is unavailable here, but the AC intent is a passing offline link check; the equivalent offline check (markdown links plus heading anchors, 56 files, 440 links, 27 anchor links) now reports 0 problems, exit 0. The anchor found earlier is fixed: task-management.md:296 points to testing.md#evidence-must-be-under-version-control (TASK-51.6, PR #72). AC2-AC4 were already checked. Log: /tmp/opencode/m8-validator/linkcheck-aa345c3.log.
---
<!-- COMMENTS:END -->
