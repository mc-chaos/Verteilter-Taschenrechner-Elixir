# Vorlage für ein Epic

[README](../../README.md) → [docs/index.md](../index.md) →
**templates/epic.md**

Ein Epic bündelt größere Ergebnisse innerhalb eines Meilensteins. Die
verbindlichen Regeln stehen in
[Task-Management, Abschnitt 4](../task-management.md#4-task-typen-und-hierarchie),
[Abschnitt 5](../task-management.md#5-pflichtfelder-und-soll-felder) und
[Abschnitt 6](../task-management.md#6-meilensteine).

## Feld und Titel

- **Titel:** `[epic] {{epic-titel}}`
- **CLI-Typ:** `task`
- **Pflichtangaben:** Beschreibung (`-d`), `--milestone`, `--assignee`,
  `--ref` für Spezifikation und Quellen sowie mindestens ein einzeln prüfbares
  `--ac`.
- **Parent:** keiner; das Epic hängt direkt am Meilenstein.

## Beschreibungstext

### Ziel, Scope und messbares Ergebnis

{{epic-ziel-kontext-scope-und-ergebnis}}

### Abnahmekriterien

- {{einzeln-prüfbares-epic-kriterium-1}}
- {{einzeln-prüfbares-epic-kriterium-2}}

### Definition of Ready

- Ziel, Scope und messbares Ergebnis sind beschrieben.
- Die Stories lassen sich aus dem Epic-Ergebnis ableiten.

### Definition of Done

- Alle zugeordneten Stories sind `Done` oder `Cancelled`.
- Das Epic-Ergebnis ist anhand der Abnahmekriterien nachgewiesen.

`--ac`-Werte enthalten keine Kommas. Die vollständige Definition und
Hierarchie stehen in [Task-Management](../task-management.md#4-task-typen-und-hierarchie).

## CLI-Kommando

Die Backlog-CLI wird immer über `scripts/backlog.sh` aufgerufen; siehe
[Task-Management](../task-management.md).

```bash
scripts/backlog.sh task create "[epic] {{epic-titel}}" \
  --type task \
  --description "{{epic-ziel-und-kontext}}" \
  --milestone {{meilenstein-kennung}} \
  --assignee {{rolle}} \
  --ref docs/SPECS.md#4-functional-requirements \
  --ac "{{epic-abnahmekriterium-1}}" \
  --ac "{{epic-abnahmekriterium-2}}"
```
