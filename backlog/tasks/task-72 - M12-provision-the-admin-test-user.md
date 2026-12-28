---
id: TASK-72
title: 'M12: provision the admin test user'
status: Cancelled
assignee: []
created_date: '2026-12-21 23:03'
updated_date: '2026-12-22 00:55'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 97000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The admin test user admin-test@example.com is not provisioned in Rauthy and its env password violates the current policy; the Robot admin-login test falls back to the bootstrap admin.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 scripts/rauthy-bootstrap.sh provisions admin-test@example.com idempotently
- [ ] #2 Its password comes from the environment and satisfies the current policy
- [ ] #3 The Robot suite logs in as that admin without the bootstrap fallback
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-22 00:55
---
Cannot be completed on the existing Rauthy DB: Rauthy 0.38.4 applies users.json only to an empty database, and the bootstrap API key is rejected; the Robot suite falls back to the bootstrap admin admin@localhost. Decision: no destructive DB reset; the fallback is accepted.
---
<!-- COMMENTS:END -->
