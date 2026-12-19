# Dokumentation — Index

[README](../README.md) → **docs/index.md** → [PROJECT.md](PROJECT.md)

Zentraler Einstiegspunkt für die Projektdokumentation. Von hier aus sind alle
vorhandenen Dokumente unter `docs/` erreichbar. Das README verlinkt auf diesen
Index und auf `docs/PROJECT.md`.

## Dokumente

| Dokument | Pfad | Beschreibung |
|----------|------|--------------|
| README | [../README.md](../README.md) | Einstieg, Setup und Nutzung |
| Grundprinzipien | [principles.md](principles.md) | Verbindliche Arbeitsprinzipien |
| Projektstart | [project-start.md](project-start.md) | Walking Skeleton, Spikes, Gates, Metriken |
| Post-Finish | [post-finish.md](post-finish.md) | Meilenstein-Abschluss und Validierungs-Vorlage |
| Workflow | [workflow.md](workflow.md) | Branches, Commits, Workflow-Befehle |
| Agenten-Übersicht | [agents.md](agents.md) | Rollen, Schreibhoheit, Agenten-Katalog und Gates |
| Task-Management | [task-management.md](task-management.md) | Backlog und Aufgaben |
| Qualität | [quality.md](quality.md) | Hooks und sprachneutrale Qualitätsprüfungen |
| Tests | [testing.md](testing.md) | Teststrategie und Testnachweise |
| Sicherheit | [security.md](security.md) | Sicherheitsregeln |
| Abnahme | [abnahme.md](abnahme.md) | Ausgefüllte Abnahme für M7: Parameter, AB1–AB7, FR-Matrix, Nachweise und Voten (Single Source of Truth) |
| Abnahme-Bericht (Weiterleitung) | [abnahme-bericht.md](abnahme-bericht.md) | Weiterleitung auf abnahme.md, ohne eigenen Inhalt |
| Threat-Model | [threat-model.md](threat-model.md) | Bedrohungen je Komponente (STRIDE) |
| Projektdokumentation | [PROJECT.md](PROJECT.md) | Projektübersicht (Zielbild, Scope, Architektur) |
| Architektur | [architecture.md](architecture.md) | Architektur-Grundgerüst (C4, Schnittstellen) |
| Spezifikation | [SPECS.md](SPECS.md) | Anforderungs- und Spezifikations-Grundgerüst |
| Architekturentscheidungen | [adr/README.md](adr/README.md) | ADR-Verzeichnis, Vorlage und Prozess |
| Produktentscheidungen | [pdr/README.md](pdr/README.md) | PDR-Verzeichnis, Vorlage und Prozess |
| Werkzeuge und Bezugsquellen | [tools.md](tools.md) | Bezugsquellen und projektlokale Beschaffung der Werkzeuge |
| Language Server | [lsp.md](lsp.md) | OpenCode-Konfiguration und Language Server |
| Observability | [observability.md](observability.md) | Logs, Metriken und Traces |
| Testautomatisierung (ATDD) | [robotframework-atdd.md](robotframework-atdd.md) | Robot-Framework-Beispiel unter `examples/atdd-pricing/` |
| Kommunikation | [communication.md](communication.md) | Agent-Bus, Kontext und Übergabe |
| Empfohlene Skills | [suggested_skills.md](suggested_skills.md) | Empfohlene Agent-Skills und Installation |
| Projektrichtlinien | [../AGENTS.md](../AGENTS.md) | Agenten-Regeln und Workflow |
| Judge-Skill | [../.agents/skills/judge/SKILL.md](../.agents/skills/judge/SKILL.md) | Prüfung im Judge-Gate |

## Vorlagen

- [feature.md](templates/feature.md) — Feature-Prompt-Template
- [bug.md](templates/bug.md) — Bug-Prompt-Template
- [refactor.md](templates/refactor.md) — Refactoring-Prompt-Template
- [review.md](templates/review.md) — Review-Prompt-Template
- [votum.md](templates/votum.md) — Vorlage für ein Gate-Votum
- [adr.md](templates/adr.md) — ADR-Prompt-Template
- [spec-delta.md](templates/spec-delta.md) — Spezifikationsänderung
- [spec.md](templates/spec.md) — Vorlage für eine neue Spezifikation

## Anker-Kette

Die Dokumente verweisen in einer festen Reihenfolge aufeinander:

```text
README.md  ->  docs/index.md  ->  docs/PROJECT.md
README.md  ->  docs/index.md  ->  docs/principles.md
README.md  ->  docs/index.md  ->  docs/project-start.md
README.md  ->  docs/index.md  ->  docs/post-finish.md
README.md  ->  docs/index.md  ->  docs/architecture.md
README.md  ->  docs/index.md  ->  docs/adr/README.md
README.md  ->  docs/index.md  ->  docs/pdr/README.md
README.md  ->  docs/index.md  ->  docs/SPECS.md
README.md  ->  docs/index.md  ->  docs/suggested_skills.md
README.md  ->  docs/index.md  ->  docs/workflow.md
README.md  ->  docs/index.md  ->  docs/agents.md
README.md  ->  docs/index.md  ->  docs/quality.md
README.md  ->  docs/index.md  ->  docs/security.md
README.md  ->  docs/index.md  ->  docs/task-management.md
README.md  ->  docs/index.md  ->  docs/templates/feature.md
README.md  ->  docs/index.md  ->  docs/templates/bug.md
README.md  ->  docs/index.md  ->  docs/templates/refactor.md
README.md  ->  docs/index.md  ->  docs/templates/review.md
README.md  ->  docs/index.md  ->  docs/templates/votum.md
README.md  ->  docs/index.md  ->  docs/templates/adr.md
README.md  ->  docs/index.md  ->  docs/templates/spec-delta.md
README.md  ->  docs/index.md  ->  docs/templates/spec.md
README.md  ->  docs/index.md  ->  docs/testing.md
README.md  ->  docs/index.md  ->  docs/observability.md
README.md  ->  docs/index.md  ->  docs/lsp.md
README.md  ->  docs/index.md  ->  docs/tools.md
README.md  ->  docs/index.md  ->  docs/robotframework-atdd.md
README.md  ->  docs/index.md  ->  docs/abnahme.md
README.md  ->  docs/index.md  ->  docs/threat-model.md
```

- [README.md](../README.md) verlinkt auf diesen Index.
- Dieser Index verlinkt auf alle vorhandenen Dokumente unter `docs/`.
- Die Detail-Docs (`workflow`, `quality`, `security`, `task-management`,
  `project-start`) verlinken zurück zu `AGENTS.md` und diesem Index.

## Geplante Dokumente

- Das Verzeichnis `backlog/` ist nach dem Klonen noch nicht vorhanden. Ein
  Projekt muss `backlog init` ausführen; Aufgaben liegen danach in
  `backlog/tasks/` (siehe [Task-Management](task-management.md)).

## Hinweise

- Ein Thema pro Datei (kurze, fokussierte Markdown-Dateien).
- Neue Dokumente werden hier im Index eingetragen und in die Anker-Kette
  aufgenommen.
