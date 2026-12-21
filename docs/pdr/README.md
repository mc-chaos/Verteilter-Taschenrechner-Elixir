# Product Decision Records (PDR)

[README](../../README.md) → [docs/index.md](../index.md) → **pdr/README.md**

Dieses Verzeichnis enthält die Product Decision Records (PDRs) des Projekts.

## Zweck und Abgrenzung

PDRs halten Produkt- und Scope-Entscheidungen nachvollziehbar fest. ADRs
dokumentieren Architekturentscheidungen. Bei Überschneidungen wird jede
Entscheidung, die die Architektur ändert, als ADR festgehalten.

## Task-Pflicht

Ein PDR entsteht nie ohne Task. Sobald `backlog/` initialisiert ist, braucht
jeder PDR einen **eigenen Task vom Typ `decision`**, der den Record über
`--doc` verlinkt; der Record nennt die Task-ID zurück. Solange es kein
initialisiertes Backlog gibt (Pre-Projekt), entfällt die Task-ID, und der Pull
Request ist der Nachweis. Ab Projektstart gilt die Task-Pflicht ohne Ausnahme.
Siehe [Task-Management](../task-management.md) und
[Grundprinzipien](../principles.md).

## Namenskonvention

```text
PDR-NNNN-{{kurztitel}}.md
```

- `NNNN` ist vierstellig und fortlaufend (PDR-0001, PDR-0002, ...).
- `{{kurztitel}}` steht in kebab-case.
- Zulässig sind nur Buchstaben, Ziffern und Bindestrich.

## Statuswerte

| Status | Bedeutung |
|--------|-----------|
| `proposed` | Vorschlag, noch nicht entschieden |
| `accepted` | angenommen und gültig |
| `rejected` | abgelehnt |
| `deprecated` | veraltet, aber noch referenziert |
| `superseded` | durch einen neueren Record ersetzt |

Beim Status `superseded` den ersetzenden Record verlinken.

## Verbindliche Inline-Vorlage

Neue PDR-Dateien anhand dieser Vorlage anlegen:

````markdown
# PDR-NNNN: {{titel}}

## Datum/Autor

- **Datum:** {{YYYY-MM-DD}}
- **Autor:** {{Name oder Rolle}}

## Task-ID

`{{task-id}}`

## Status

`proposed`

## Kontext

{{warum-ist-eine-entscheidung-noetig}}

## Entscheidung

{{entscheidung}}

## Konsequenzen

- Positiv: {{positive-konsequenzen}}
- Negativ: {{negative-konsequenzen}}
- Risiken: {{risiken}}

## Alternativen

- {{alternative}} — verworfen, weil {{grund}}

## Referenzen

- {{referenzen}}
````

## Index

Den Index manuell pflegen:

| PDR | Titel | Status |
|-----|-------|--------|
| [PDR-0001](PDR-0001-anonymous-calculator.md) | The calculator is anonymous | `superseded` by PDR-0005 |
| [PDR-0002](PDR-0002-auth-later.md) | Authentication comes later | `superseded` by PDR-0005 |
| [PDR-0003](PDR-0003-bilingual-ui.md) | Bilingual web UI with an EN/DE switch | `accepted` |
| [PDR-0004](PDR-0004-m11-data-policy-and-test-user.md) | M11 data policy and test-user provisioning | `accepted` |
| [PDR-0005](PDR-0005-mandatory-authentication.md) | Authentication is mandatory | `accepted` |

## Prozess

1. Branch erstellen (siehe [AGENTS.md](../../AGENTS.md)).
2. PDR-Datei anhand der verbindlichen Vorlage anlegen und die Task-ID darin
    nennen.
3. Den Index hier pflegen.
4. Die Datei in [docs/SPECS.md](../SPECS.md) und im auslösenden Task
    verlinken. Der Task hat den Typ `decision` und verlinkt den Record über
    `--doc`.
5. Pull Request öffnen.
