---
id: TASK-68
title: 'PDR follow-up: supersede PDR-0001 and PDR-0002'
status: Done
assignee: []
created_date: '2026-12-21 20:26'
updated_date: '2026-12-21 20:38'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 93000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Directive 2026-12-21 overrides PDR-0001 (anonymous calculator) and PDR-0002 (auth later): auth is now required. Write new PDRs that supersede both; mark the originals as superseded with a link. Do not silently rewrite their content.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 PDR-0001 is superseded by a new PDR (status + link recorded)
- [x] #2 PDR-0002 is superseded by a new PDR (status + link recorded)
- [x] #3 Original PDR content is preserved, nothing silently rewritten
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-21 20:38
---
Gate test (validator), main a2163b1: all ACs demonstrated - PDR-0001 and PDR-0002 each carry a Superseded-by banner linking PDR-0005 (line 3) and docs/pdr/README.md index lists both as superseded by PDR-0005; docs/pdr/PDR-0005-mandatory-authentication.md exists and declares supersedes both. Diff of merge 9939169: +2 lines per original file, no content removed or rewritten. Caveat: the in-file Status sections still read accepted; superseded is recorded in banner and index.
---
<!-- COMMENTS:END -->
