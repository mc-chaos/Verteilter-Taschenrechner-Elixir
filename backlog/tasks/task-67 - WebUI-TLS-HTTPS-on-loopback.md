---
id: TASK-67
title: WebUI TLS (HTTPS on loopback)
status: Done
assignee: []
created_date: '2026-12-21 20:26'
updated_date: '2026-12-21 23:10'
labels: []
milestone: m-12
dependencies: []
type: task
ordinal: 92000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Directive 2026-12-21 (item 5): serve the WebUI over TLS. The certificate source (self-signed on loopback vs configured cert path) is still a human decision - blocked-open under Q39.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 WebUI answers over HTTPS on loopback
- [x] #2 Certificate source documented: step-ca container issues the certificates (Q39 answered)
- [x] #3 Docs and e2e/Playwright base URL updated for HTTPS
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-21 23:02
---
Gate test (validator), main 4f380e9: AC #1 demonstrated - curl --cacert certs/root_ca.crt https://localhost:8120/auth/v1/.well-known/openid-configuration -> 200; listener 127.0.0.1:8120 (loopback only); Playwright BASE_URL https://localhost:8120 (playwright.config.js:11,58); no verification disabled (grep ignoreHTTPSErrors/acceptInsecureCerts/insecureSkipVerify/NODE_TLS_REJECT_UNAUTHORIZED exit 1; only SPKI pinning, which still verifies the chain). OPEN #2: no doc records the certificate source as blocked-open pending Q39 - Q39 was answered 2026-12-21 (smallstep CA container), and grep finds no step-ca/root_ca mention in docs; the AC wording is obsolete and needs a decision. OPEN #3: e2e base URL is https, but docs still state http://localhost:8120 (docs/abnahme.md:27,161,181-196,231,252; README.md:84-86) with no HTTPS/TLS update.
---

author: orchestrator
created: 2026-12-21 23:03
---
Q39 answered by the human: no ad-hoc self-signed certificate; a small step-ca container issues the certificates (pattern from Verteilter-Taschenrechner-Java). Implemented as the step-ca compose service plus the nginx TLS sidecar; the root is certs/root_ca.crt.
---

author: validator
created: 2026-12-21 23:08
---
Gate re-test (validator), main 98cd4fc: AC #3 demonstrated - no http://localhost:8120 remains in README.md/docs (grep, no match); README.md:86, docs/abnahme.md:27,161,183-197 and FR-018:254 use https://localhost:8120 with the dev CA; Playwright BASE_URL https://localhost:8120 (playwright.config.js:11); architecture.md:240-241 documents the step-ca/webui topology, security.md:172-176 WEBUI_SCHEME. STILL OPEN #2 'Certificate source documented as blocked-open pending Q39': the source IS documented (orchestrator comment 2026-12-21 23:03; architecture.md:241) but as ANSWERED, not blocked-open - Q39 was decided, so the AC text is now false-by-fact and cannot honestly be checked. Needs re-wording by the task owner (e.g. 'Certificate source documented (Q39 answered)'); once reworded it is demonstrably met.
---

author: validator
created: 2026-12-21 23:10
---
Final gate (validator), main 98cd4fc: all ACs demonstrated. AC #1: https://localhost:8120 discovery 200 with certs/root_ca.crt, 127.0.0.1:8120 loopback only, no certificate verification disabled. AC #2 (reworded): step-ca issues the certificates, Q39 answered, documented in architecture.md:240-241, security.md and the orchestrator comment. AC #3: docs use https://localhost:8120, no http://localhost:8120 left, Playwright BASE_URL https. PASS.
---
<!-- COMMENTS:END -->
