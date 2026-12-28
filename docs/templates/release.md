# Vorlage für einen Release-Task

[README](../../README.md) → [docs/index.md](../index.md) →
**templates/release.md**

Ein Release ist ein Task ohne Ebenenpräfix mit dem CLI-Typ `chore`. Er gehört
zu einem Release-Branch. Verbindlich sind die
[Release-Regeln und der Release-Ablauf](../workflow.md#5-semver--und-release-regeln)
sowie der allgemeine
[Workflow](../workflow.md#3-workflow-befehle).

## Felder und Titel

- **Titel:** `{{release-ergebnis}}` — ohne Ebenenpräfix.
- **CLI-Typ:** `chore`.
- **Meilenstein:** `{{meilenstein-kennung}}`.
- **Assignee:** `{{rolle}}`.
- **Versionsquelle:** erste vorhandene Quelle in dieser Reihenfolge:
  `[project].version` in `pyproject.toml`, `version` in `package.json`, dann
  erste nichtleere Zeile in `VERSION`; in diesem Projekt ist das `VERSION`.
- **Zielversion:** `{{version-aus-versionsquelle}}`.

Der Branch folgt dem Task-Muster aus
[Workflow, Abschnitt 1](../workflow.md#1-branch-namenskonvention) und dem
Release-Muster aus Abschnitt 5:
`M{{meilenstein-kennung}}/task-{{task-id}}-release`.

## Beschreibung und Abnahmekriterien

### Release-Umfang

{{release-umfang-und-relevante-commits}}

### Abnahmekriterien

- Die Zielversion entspricht dem Ergebnis von `cz bump` und der
  Versionsquelle.
- `CHANGELOG.md` wurde manuell im Format Keep a Changelog aktualisiert;
  `cz bump` schreibt diese Datei nicht.
- Vor dem ersten Release ist ein Baseline-Tag mit `v` plus dem vollständigen
  Wert der Versionsquelle vorhanden.
- Der Release-Branch wurde als Pull Request geöffnet und die PR-Checks wurden
  abgewartet.
- Nach dem Merge liegt auf `main` der Tag `v{{version}}`; er entspricht exakt
  `v` plus dem vollständigen Wert der Versionsquelle.

## Ablauf

1. Release-Branch und Worktree nach Abschnitt 5 anlegen.
2. Vorschau und Versionsänderung ausführen:

   ```bash
   uvx --from commitizen==4.20.1 cz bump --dry-run --yes
   uvx --from commitizen==4.20.1 cz bump --files-only --yes
   ```

3. `CHANGELOG.md` manuell aktualisieren.
4. Release-Änderung committen und den Branch pushen.
5. Pull Request öffnen; die Checks abwarten und den PR nach Review mergen.
   Die allgemeinen PR-Befehle stehen in
   [Workflow, Abschnitt 3](../workflow.md#3-workflow-befehle).
6. Auf `main` den Tag `v{{version}}` setzen und pushen.

Ein Baseline-Tag vor dem ersten Release verwendet ebenfalls `v` plus den
vollständigen Versionswert einschließlich eines vorhandenen Pre-Release-Suffixes.
Der Tag muss exakt zum Quellwert passen.

## CLI-Kommando

Die Backlog-CLI wird immer über `scripts/backlog.sh` aufgerufen; siehe
[Task-Management](../task-management.md).

```bash
scripts/backlog.sh task create "{{release-ergebnis}}" \
  --type chore \
  --description "{{release-umfang-und-zielversion}}" \
  --assignee {{rolle}} \
  --milestone {{meilenstein-kennung}} \
  --ref docs/workflow.md#5-semver--und-release-regeln \
  --ac "{{versionsquelle-und-zielversion-sind-abgeglichen}}" \
  --ac "{{changelog-ist-manuell-aktualisiert}}" \
  --ac "{{release-pr-ist-gemerged-und-tag-stimmt-exakt-mit-versionsquelle-ueberein}}"
```
