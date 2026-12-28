---
id: TASK-20
title: 'M3 repo: GitHub settings (branch protection, merge policy, metadata)'
status: Done
assignee:
  - Mensch
created_date: '2026-12-19 09:22'
updated_date: '2026-12-19 09:56'
labels: []
milestone: m-3
dependencies: []
type: chore
ordinal: 20000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 main is protected with required PR before merge and force-push disabled, proof via gh api in the task
- [x] #2 delete-branch-on-merge is enabled
- [x] #3 repository description and topics are set and the wiki is disabled
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 09:56
---
Gate Test (validator): PASS.

Independent verification via gh api (mc-chaos/Verteilter-Taschenrechner-Elixir):
- Repo settings: description set; has_wiki=false; 10 topics (calculator, distributed-systems, elixir, erlang, liveview, opentelemetry, phoenix, podman, postgresql, redis); delete_branch_on_merge=true.
- main protection: enforce_admins.enabled=true; required_pull_request_reviews present (required_approving_review_count=0); allow_force_pushes.enabled=false.

AC1 (PR before merge required, force-push disabled): met. AC2 (delete branch on merge): met. AC3 (description, topics, wiki off): met.
Council Q2: one in-time "ja" vote from the Workroot, no counter-votes -> majority ja, accepted.
---
<!-- COMMENTS:END -->
