# {{projektname}} — Projektübersicht

[README](../README.md) → [docs/index.md](index.md) → **PROJECT.md**

> Grundgerüst für die Projektbeschreibung. Alle Platzhalter im Format
> `{{name}}` sind zu ersetzen. Diese Datei dient als Startpunkt und wird im
> Projektverlauf gepflegt.

## 1. Kurzbeschreibung

{{kurzbeschreibung-des-projekts}}

| Feld | Wert |
|------|------|
| Projektname | `{{projektname}}` |
| Status | `{{status}}` |
| Verantwortlich | `{{verantwortlich}}` |
| Repository | `{{repository}}` |
| Startdatum | `{{startdatum}}` |
| Zieltermin | `{{zieltermin}}` |

## 2. Zweck und Vision

- **Problem:** `{{problem}}`
- **Vision:** `{{vision}}`
- **Nutzen:** `{{nutzen}}`

## 3. Ziele und Nicht-Ziele

### Ziele

- `{{ziel-1}}`
- `{{ziel-2}}`

### Nicht-Ziele

- `{{nicht-ziel-1}}`

## 4. Scope

### Im Scope

- `{{im-scope-1}}`

### Außerhalb des Scope

- `{{out-of-scope-1}}`

## 5. Stakeholder und Rollen

| Rolle | Name | Verantwortung |
|-------|------|---------------|
| Auftraggeber | `{{name}}` | `{{verantwortung}}` |
| Projektleitung | `{{name}}` | `{{verantwortung}}` |
| Entwicklung | `{{name}}` | `{{verantwortung}}` |
| Betrieb | `{{name}}` | `{{verantwortung}}` |

## 6. Architektur (Überblick)

{{kurzbeschreibung-der-architektur}}

### Komponenten

| Komponente | Aufgabe | Technologie |
|------------|---------|-------------|
| `{{komponente}}` | `{{aufgabe}}` | `{{technologie}}` |

### Architekturdiagramm

```text
{{diagramm-oder-link}}
```

## 7. Technologie-Stack

| Bereich | Technologie | Version |
|---------|-------------|---------|
| Sprache | `{{sprache}}` | `{{version}}` |
| Framework | `{{framework}}` | `{{version}}` |
| Datenbank | `{{datenbank}}` | `{{version}}` |
| CI/CD | `{{tooling}}` | `{{version}}` |

## 8. Daten und Schnittstellen

- **Datenquellen:** `{{datenquellen}}`
- **Interne Schnittstellen:** `{{interne-schnittstellen}}`
- **Externe Systeme:** `{{externe-systeme}}`

## 9. Sicherheit und Compliance

- **Authentifizierung/Autorisierung:** `{{authentifizierung-und-autorisierung}}`
- **Datenklassifizierung:** `{{datenklassifizierung}}`
- **Compliance-Anforderungen:** `{{compliance-anforderungen}}`
- **Secret-Management:** Sensible Werte nur in lokaler Konfiguration, die in der
  `.gitignore` steht — niemals im Repository.

## 10. Qualitätssicherung

- **Linting/Format:** `{{werkzeuge-oder-keine}}` (optional, Details in `AGENTS.md`)
- **Tests:** `{{testwerkzeuge-oder-keine}}` (optional)
- **Reviews:** Pull Request ist Pflicht (siehe `AGENTS.md`)

## 11. Meilensteine

| Kennung | Meilenstein | Zieltermin | Status |
|---------|-------------|------------|--------|
| `{{kennung}}` | `{{meilenstein}}` | `{{zieltermin}}` | `{{status}}` |
| `{{kennung}}` | `{{meilenstein}}` | `{{zieltermin}}` | `{{status}}` |

Die Kennung folgt dem Muster `M<Zahl>` oder `M<Zahl>.<Zahl>` (zum Beispiel
`M1` oder `M1.1`). Zulässige Statuswerte sind `geplant`, `aktiv`,
`abgeschlossen` und `abgebrochen`. Die Regeln für Meilensteine stehen in
[docs/task-management.md](task-management.md) und
[docs/project-start.md](project-start.md).

## 12. Risiken und Annahmen

| Risiko | Auswirkung | Maßnahme |
|--------|------------|----------|
| `{{risiko}}` | `{{auswirkung}}` | `{{massnahme}}` |

### Annahmen

- `{{annahme-1}}`

## 13. Offene Fragen

- [ ] `{{frage-1}}`
- [ ] `{{frage-2}}`

## 14. Referenzen

- `README.md` — Einstieg und Setup
- `AGENTS.md` — Projektrichtlinien und Workflow
- `docs/` — weiterführende Dokumentation

## 15. Änderungshistorie

| Datum | Version | Änderung | Autor |
|-------|---------|----------|-------|
| `{{datum}}` | `{{version}}` | Initiales Grundgerüst | `{{autor}}` |
