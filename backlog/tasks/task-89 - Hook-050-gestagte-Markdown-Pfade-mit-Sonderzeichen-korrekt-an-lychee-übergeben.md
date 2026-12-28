---
id: TASK-89
title: >-
  Hook 050: gestagte Markdown-Pfade mit Sonderzeichen korrekt an lychee
  übergeben
status: To Do
assignee:
  - warden
created_date: '2026-12-28T14:56:25Z'
labels: []
milestone: m-13
dependencies: []
references:
  - .githooks/hooks/pre-commit/050-markdown-links
priority: high
type: bug
ordinal: 138000
workflow_history:
  - at: '2026-12-28T14:56:26Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Der Pre-Commit-Hook .githooks/hooks/pre-commit/050-markdown-links liest die gestagten Markdown-Dateien mit 'git diff --cached --name-only' ein. Git quotet Pfade mit Nicht-ASCII-Zeichen (z. B. Umlaute, Gedankenstrich) standardmäßig (core.quotePath), sodass lychee byte-escapte Dateinamen wie "backlog/tasks/task-85 - …l\303\266schen.md" erhält und mit 'Input ... not found as file and not a valid URL' abbricht. Dadurch ist kein Commit mit solchen Dateinamen möglich (aktuell blockiert: Backlog-Branch mit M13-Tasks). Fix: Pfade unquotiert ausgeben (git -c core.quotePath=false bzw. -z mit mapfile -d ''), Verhalten sonst unverändert; lychee-Argumente weiterhin nur gestagte *.md ohne .agents/.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Hook 050 übergibt Pfade mit Umlauten/Sonderzeichen unquotiert an lychee; Commit mit solchen Dateinamen läuft durch
- [ ] #2 Verhalten für ASCII-Pfade, .agents/-Ausschluss und Überspringen ohne lychee bleiben unverändert; shellcheck -x ist grün
<!-- AC:END -->
