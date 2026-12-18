# Architektur — {{projektname}}

[README](../README.md) → [docs/index.md](index.md) → **architecture.md**

> Grundgerüst für die Architekturdokumentation. Alle Platzhalter im Format
> `{{name}}` sind zu ersetzen.

## 1. Überblick

{{kurze-architekturbeschreibung}}

## 2. Kontext und Ziele

- **Fachlicher Kontext:** `{{fachlicher-kontext}}`
- **Technische Ziele:** `{{technische-ziele}}`
- **Qualitätsmerkmale:** `{{qualitaetsmerkmale}}`

## 3. Systemkontext (C4 Level 1)

| Akteur/System | Beschreibung | Beziehung |
|---------------|--------------|-----------|
| `{{akteur-oder-system}}` | `{{beschreibung}}` | `{{beziehung}}` |

```text
{{systemkontext-diagramm}}
```

## 4. Container/Komponenten (C4 Level 2/3)

| Container/Komponente | Verantwortung | Technologie |
|----------------------|---------------|-------------|
| `{{komponente}}` | `{{verantwortung}}` | `{{technologie}}` |

## 5. Datenmodell

- **Entitäten:** `{{entitaeten}}`
- **Beziehungen:** `{{beziehungen}}`
- **Persistenz:** `{{datenhaltung}}`

## 6. Schnittstellen

| Schnittstelle | Typ | Beschreibung |
|---------------|-----|--------------|
| `{{schnittstelle}}` | `{{typ}}` | `{{beschreibung}}` |

## 7. Deployment und Betrieb

- **Umgebungen:** `{{umgebungen}}`
- **Deployment:** `{{deployment}}`
- **Observability:** siehe [Observability-Konzept](observability.md); hier
  Signale, Exportweg, Backend und Verantwortliche eintragen.

## 8. Querschnittsthemen

- **Sicherheit:** `{{sicherheit}}`; Bedrohungen je Komponente siehe
  [threat-model.md](threat-model.md)
- **Fehlerbehandlung:** `{{fehlerbehandlung}}`
- **Konfiguration:** `{{konfiguration}}`

## 9. Architekturentscheidungen

Wichtige Entscheidungen werden als ADR dokumentiert:
[docs/adr/README.md](adr/README.md)

## 10. Offene Fragen

- [ ] `{{frage}}`

## 11. Referenzen

- [docs/index.md](index.md) — Dokumentations-Index
- [docs/PROJECT.md](PROJECT.md) — Projektübersicht
- [docs/adr/README.md](adr/README.md) — Architecture Decision Records
