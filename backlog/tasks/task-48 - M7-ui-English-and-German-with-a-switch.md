---
id: TASK-48
title: 'M7 ui: English and German with a switch'
status: Done
assignee: []
created_date: '2026-12-19 12:05'
updated_date: '2026-12-19 13:27'
labels: []
milestone: m-7
dependencies: []
type: feature
ordinal: 47000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Second UI language German, default English (see AGENTS.md section 4).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Gettext is set up, English is the default.
- [x] #2 A German translation exists and a language switch in the UI.
- [x] #3 An E2E test toggles the language and asserts both languages.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: validator
created: 2026-12-19 13:08
---
M7 gate (validator) on main 9c257db. AC1: Gettext set up, Locale default en. AC2: German .po exists and the layout has the locale-switch links (English/Deutsch); ?lang is kept in the session. AC3 open: localization_test.exs is an ExUnit test, no Playwright E2E toggles the language.
---

author: validator
created: 2026-12-19 13:27
---
M7 re-gate (validator) on main dbe6eff. AC3: calculator.spec.js:137-160 toggles the nav locale switch to German and back, asserting html lang=en/de plus the English and German labels and button names; PR #62 (634d3dd). All ACs checked.
---
<!-- COMMENTS:END -->
