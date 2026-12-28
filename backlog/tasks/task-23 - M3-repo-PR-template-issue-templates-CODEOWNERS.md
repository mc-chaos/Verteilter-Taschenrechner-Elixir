---
id: TASK-23
title: 'M3 repo: PR template, issue templates, CODEOWNERS'
status: Done
assignee: []
created_date: '2026-12-19 09:22'
updated_date: '2026-12-19 09:40'
labels: []
milestone: m-3
dependencies: []
type: chore
ordinal: 23000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 PR template, issue templates and CODEOWNERS exist under .github/
- [x] #2 the files are referenced from README or docs
- [x] #3 ownership follows the role table from the .github ownership task
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 09:36
---
Gate (validator): PR #31 (4c05d3a) partially verified. AC1: pull_request_template.md, ISSUE_TEMPLATE/{bug_report,config,question}.md, CODEOWNERS exist under .github/. AC3: CODEOWNERS path groups mirror the role table (apps/, config/, container/, mix.exs, mix.lock, test/, docs/, backlog/, .github/, .githooks/, scripts/), all mapped to the single human owner @mc-chaos. AC2 OPEN: no reference to the templates/CODEOWNERS found in README.md or docs/ (grep exit 1).
---

author: validator
created: 2026-12-19 09:40
---
Gate (validator): AC2 verified. PR #34 (df7d9d9) references .github/pull_request_template.md, .github/ISSUE_TEMPLATE/ and .github/CODEOWNERS from README.md 'Contributing' (lines 186-188); all referenced files exist. AC1-AC3 checked, task Done.
---
<!-- COMMENTS:END -->
