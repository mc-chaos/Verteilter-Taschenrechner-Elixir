# Spezifikation — {{projektname}}

[README](../README.md) → [docs/index.md](index.md) → **SPECS.md**

> Grundgerüst für die Spezifikation. Alle Platzhalter im Format `{{name}}` sind
> zu ersetzen.

## 1. Zweck und Geltungsbereich

{{kurzbeschreibung-der-spezifikation}}

- **Geltungsbereich:** `{{geltungsbereich}}`
- **Version:** `{{version}}`
- **Status:** `{{status}}`

## 2. Zusammenfassung

{{kurze-zusammenfassung}}

## 3. Ziele und Nicht-Ziele

### Ziele

- `{{ziel-1}}`

### Nicht-Ziele

- `{{nicht-ziel-1}}`

## 4. Funktionale Anforderungen

| ID | Anforderung | Priorität | Akzeptanzkriterium |
|----|-------------|-----------|--------------------|
| FR-001 | `{{beschreibung}}` | `{{prioritaet}}` | `{{kriterium}}` |
| FR-002 | `{{beschreibung}}` | `{{prioritaet}}` | `{{kriterium}}` |

## 5. Nicht-funktionale Anforderungen

| ID | Anforderung | Kategorie | Zielwert |
|----|-------------|-----------|----------|
| NFR-001 | `{{beschreibung}}` | `{{kategorie}}` | `{{zielwert}}` |

## 6. User Stories

User Stories erhalten fortlaufende IDs im Format `US-001`, `US-002` usw.

### US-001: {{titel}}

- **Akteur:** `{{akteur}}`
- **Ziel:** `{{ziel}}`
- **Nutzen:** `{{nutzen}}`
- **Abnahmekriterien:**
  - [ ] `{{abnahmekriterium}}`
- **Epic:** `{{epic-task-id}}`
- **Umsetzende Tasks:** `{{task-id-1}}, {{task-id-2-oder-keine}}`

Jede Story ist mit einem oder mehreren Tasks verknüpft. Jeder umsetzende Task
nennt die Story-ID über `--ref`, zum Beispiel `--ref US-001`.

## 7. Schnittstellen und Daten

- **Schnittstellen:** siehe [architecture.md](architecture.md)
- **Datenmodell:** `{{datenmodell}}`

## 8. Randbedingungen und Annahmen

- **Technische Randbedingungen:** `{{technische-randbedingungen}}`
- **Annahmen:** `{{annahmen}}`

## 9. Abnahmekriterien

- [ ] `{{kriterium-1}}`
- [ ] `{{kriterium-2}}`

## 10. Offene Fragen

- [ ] `{{frage-1}}`

## 11. Referenzen

- [docs/index.md](index.md) — Dokumentations-Index
- [docs/PROJECT.md](PROJECT.md) — Projektübersicht
- [docs/architecture.md](architecture.md) — Architektur

## 12. Änderungshistorie

| Datum | Version | Änderung | Autor |
|-------|---------|----------|-------|
| `{{datum}}` | `{{version}}` | Initiales Grundgerüst | `{{autor}}` |
