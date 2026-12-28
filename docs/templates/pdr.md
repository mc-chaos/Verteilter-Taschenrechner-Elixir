# Vorlage für Product Decision Records

Diese Vorlage ergänzt die verbindliche Inline-Vorlage in
[docs/pdr/README.md](../pdr/README.md). Namenskonvention, Statuswerte, Index
und Prozess stehen dort. Eine neue PDR-Datei erhält den Namen
`PDR-NNNN-{{kurztitel}}.md`; Nummer und Kurztitel werden gemäß dieser
Konvention eingesetzt.

Die Statuswerte sind feste Bezeichner und bleiben in dieser Schreibweise.
Ersetze alle übrigen Platzhalter durch verifizierte Angaben. Entferne
optionale Abschnitte, die nicht benötigt werden. Zusätzliche Unterabschnitte
sind zulässig, wenn sie die Entscheidung verständlicher machen. Der
auslösende Task wird über `scripts/backlog.sh` angelegt und gepflegt; siehe
[Task-Management](../task-management.md).

```markdown
# PDR-NNNN: {{titel}}

- **Status:** `proposed`
- **Datum:** {{JJJJ-MM-TT}}
- **Autor:** {{name-oder-rolle}}
- **Auslösender Task:** `{{task-id}}`
- **Ersetzt durch:** PDR-NNNN: {{titel}} (`PDR-NNNN-{{kurztitel}}.md`)

## Produktkontext

{{produktproblem-ziele-scope-und-entscheidungsfrage}}

## Nutzer und Nutzung

{{betroffene-nutzer-bedarf-und-nutzungssituation}}

## Entscheidung

{{getroffene-produktentscheidung}}

### {{optionaler-unterabschnitt}}

{{einzelentscheidung-annahme-oder-bedingung}}

## Begründung

{{warum-die-entscheidung-den-produktkontext-und-nutzerbedarf-erfüllt}}

## Konsequenzen

- **Positiv:** {{positive-auswirkungen}}
- **Negativ:** {{negative-auswirkungen-oder-keine}}
- **Risiken:** {{risiken-und-umgang-damit-oder-keine}}

## Alternativen

- **{{alternative}}:** verworfen, weil {{begründung}}.

## Referenzen

- {{spezifikation-nachweis-oder-zugehöriger-record}}

## Nachtrag (optional)

### {{JJJJ-MM-TT}} — {{kurzer-titel}} (Task `{{task-id}}`)

{{ergänzung-und-begründung; ursprüngliche-entscheidung-bleibt-unverändert}}
```

## Pflege nach der Annahme

Eine spätere Produktentscheidung, die eine PDR ersetzt, wird als neuer PDR
dokumentiert. Der frühere Record bleibt bestehen und erhält bei Ablösung den
Status `superseded` sowie einen Link auf den Nachfolger. Die Zeile „Ersetzt
durch“ ist nur bei diesem Status zu verwenden; sonst wird sie entfernt.
Ergänzende Erläuterungen oder begrenzte Präzisierungen kommen als datierter,
Task-verknüpfter Nachtrag ans Ende des Records. Ein Nachtrag ändert weder
rückwirkend die ursprüngliche Entscheidung noch automatisch deren Status.
Füge nur die Unterabschnitte ein, die für die konkrete Entscheidung
erforderlich sind.
