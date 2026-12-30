# Workflow

[README](../README.md) → [docs/index.md](index.md) → **workflow.md**

Regeln für Branches, Commits und den Weg nach `main`.
Rückverweis: [AGENTS.md](../AGENTS.md)

## 1. Branch-Namenskonvention

Zwei Phasen:

### Pre-Projekt-Phase

Solange `backlog/` nicht existiert:

- Branch und Worktree-Ordner: `{{branch-name}}` (kurzer Slug).
- Es gibt keine Task-ID und keine Branch-Musterprüfung; der Pull Request ist
  der Nachweis.

### Ab Projektstart

Ab Projektstart gehört jeder Feature-Branch und jeder Worktree genau zu einem
Task. Das Task-Muster lautet:

```text
^M[0-9]+(\.[0-9]+)?/task-[0-9]+(\.[0-9]+)*(-[a-z0-9-]+)?$
```

The milestone part remains `M<number>` with at most one dotted sublevel
(for example, `M13` or `M13.1`). The task part may have any number of dotted
numeric components; there is no one-suffix limit. For example,
`M13/task-92.1.2-fr014-retry-tests` is a valid branch for task `TASK-92.1.2`.

Zusätzlich ist für den Backlog der tägliche Branch `backlog/<JJJJ-MM-TT>`
zulässig. Er ist eine Ausnahme vom Task-Branch und braucht keinen eigenen
Worktree:

1. Tagsüber wird der Backlog im Haupt-Checkout und immer über die `backlog`-CLI
    geändert — auch von Subagenten, die in einem Worktree arbeiten.
2. Am Ende des Arbeitstages, spätestens vor einer Übergabe, legt
    `fast-generic` im Haupt-Checkout den Branch `backlog/<datum>` an und
    committet dort den Backlog-Stand mit dem Trailer `Role: backlog`.
3. Dieser Commit darf ausschließlich Pfade unter `backlog/` enthalten. Jeder
    andere Pfad im selben Commit fällt unter die Goldene Regel.
4. Der Branch wird mit `git merge --no-ff` nach `main` gemergt.

Die `backlog`-CLI löst das Projekt per Aufwärtssuche vom aktuellen
Verzeichnis auf. In einem Worktree findet sie deshalb `<worktree>/backlog/`
statt des Backlogs der Git-Wurzel. Führe `backlog` ausschließlich im
Haupt-Checkout aus – am einfachsten über `scripts/backlog.sh` oder mit
`BACKLOG_CWD=<git-root>` – und ändere `backlog/` nie in einem Worktree.
Der Hook `pre-commit/080-backlog-worktree` lehnt solche Commits ab.

Bis zum Merge sind die Backlog-Änderungen nur im Haupt-Checkout sichtbar.
`pre-push/010-prevent-main-push` lässt `backlog/<JJJJ-MM-TT>` neben dem
Task-Muster zu; ein Push auf `main` bleibt blockiert, auch wenn er einen Merge
enthält. `main` wird deshalb über einen Pull Request aus dem Backlog-Branch
auf GitHub aktualisiert.

Beispiele:

| Branch | Bedeutung |
| --- | --- |
| `{{branch-name}}` | Pre-Projekt |
| `M1/task-12` | Meilenstein M1, Task 12 |
| `M2/task-7-fix-lychee` | Meilenstein M2, Task 7, Slug `fix-lychee` |
| `M1.1/task-3.2` | Unter-Meilenstein M1.1, Task 3.2 |
| `M13/task-92.1.2-fr014-retry-tests` | Meilenstein M13, Task 92.1.2, Slug `fr014-retry-tests` |
| `backlog/2026-12-09` | täglicher Backlog-Branch |

- Die Meilenstein-Kennung folgt den
  [Meilenstein-Regeln](task-management.md#6-meilensteine). Im Branch steht die
  **Projekt-Kennung** (`M1`, `M1.1`), nicht die Backlog-ID des Meilensteins
  (`m-0`). Backlog vergibt diese ID selbst und lässt sie sich nicht umbenennen.
- Die Task-ID im Branch ist die vollständige Zahl aus dem Dateinamen
  `task-<n>` unter `backlog/tasks/`; sie kann beliebig viele durch Punkte
  getrennte numerische Komponenten enthalten. Die Anzeige-ID `TASK-<n>` ist
  dieselbe ID in Großschreibung.
- Backlog legt einen unbekannten Meilenstein, der als `--milestone` übergeben wird,
  ohne Fehler neu an. Prüfe die vergebenen IDs mit
  `backlog milestone list --plain`, bevor du einen Branch benennst.
- Worktree-Namen folgen exakt dem Branch-Namen.
- Der Commit-Typ steht in der Commit-Nachricht, nicht im Branch-Namen.

**Prüfung durch den Hook:** `pre-push/010` prüft das Task-Muster oder das
Backlog-Muster, sobald `backlog/` im Repo-Root existiert. `BRANCH_PATTERN`
ersetzt das Muster (POSIX-ERE), `BRANCH_CHECK=off` deaktiviert die
Branch-Prüfung. Die Sperre für `main` und den Default-Branch bleibt davon
unberührt. Für einen Branch `M<n>/task-...` prüft der Hook zusätzlich, ob `M<n>`
der aktive Meilenstein ist: Ist genau ein anderer Meilenstein aktiv, blockiert
er; ist mehr als einer aktiv oder die Abfrage nicht möglich, warnt er nur.
Ohne `backlog/` (Pre-Projekt) gibt es keine Branch-Prüfung.
Ein direkter Commit auf `main` wird lokal von
`pre-commit/090-main-commit-guard` abgelehnt; Merge-Commits aus `git merge`
bleiben erlaubt, `MERGE_HEAD` wird worktree-sicher über
`git rev-parse --git-path MERGE_HEAD` bestimmt. Der `pre-push`-Schutz bleibt
unverändert.

### Synchronisation mit `origin/main`

Der lokale `main` wird regelmäßig mit `origin/main` synchronisiert —
spätestens zum Abschluss eines Epics oder Meilensteins. Pflicht-Prüfpunkt vor
dem Start eines neuen Meilensteins:

```bash
git fetch origin
git rev-list --left-right --count origin/main...main
```

Die linke Spalte zählt Commits nur auf `origin/main`, die rechte nur auf dem
lokalen `main`; beide müssen `0` liefern (`0<TAB>0`). Zeigt der Befehl
abweichende Werte, wird zuerst synchronisiert: ausstehende Commits gehen über
einen Branch und einen Pull Request nach `origin/main`, danach lokal
`git pull --ff-only origin main`. Erst dann beginnt neue Arbeit.

## 2. Commit-Konvention (Conventional Commits)

Format: `{{typ}}({{bereich}}): {{ergebnis}}` — Bereich optional.

Erlaubte Typen: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`,
`ci`, `build`, `perf`, `revert`, `bump`.

Der `commit-msg`-Hook (`conventional-pre-commit`, ersatzweise `uvx` oder eine
eingebaute Bash-Regel) erzwingt das Format lokal. Ab vorhandenem `backlog/`
verlangt er zusätzlich den `Task:`-Trailer; Ausnahme ist der tägliche
Backlog-Branch mit `Role: backlog`. Merge-Commits (`Merge pull request ...`)
sind erlaubt. Bei
`gh pr merge --merge` bleibt der plattformseitig erzeugte Standard-Betreff
unverändert; Task-ID und Meilenstein müssen nicht im Merge-Commit stehen. Sie
werden im Task und Pull Request nachgewiesen.

Ab Projektstart zusätzlich Trailer:

```text
  Role: {{rolle}}
  Task: {{task-id}}
```

In der Pre-Projekt-Phase entfällt der `Task:`-Trailer.

Beispiele:

- `feat(api): add health endpoint`
- `docs: describe worktree workflow`
- `fix(hooks): correct megalinter invocation`
- `chore: ignore generated reports`

## 3. Workflow-Befehle

```bash
# 1. main aktualisieren
#    Vor dem Start eines neuen Meilensteins gilt der Prüfpunkt aus Abschnitt 1:
#    git fetch origin und git rev-list --left-right --count origin/main...main
#    müssen in beiden Spalten 0 liefern.
git checkout main
git fetch origin
git rev-list --left-right --count origin/main...main
git pull --ff-only origin main

# 2. Worktree + Branch anlegen
git worktree add worktrees/{{branch-name}} -b {{branch-name}}

# 3. im Worktree arbeiten und committen
cd worktrees/{{branch-name}}

# 4. Branch pushen
git push -u origin {{branch-name}}

# 5. Pull Request öffnen
gh pr create --base main --head {{branch-name}}

# 6. Checks des Pull Requests abwarten
gh pr checks {{pr-nummer}} --watch

# 7. PR mergen (nach Review) und Branch löschen
gh pr merge {{pr-nummer}} --merge --delete-branch

# 8. Worktree entfernen, main aktualisieren
cd {{haupt-checkout}}
git worktree remove worktrees/{{branch-name}}
# Ein entferntes Worktree-Verzeichnis kann als prunable Eintrag zurückbleiben.
# Ohne prune verweigert git branch -d das Löschen des Branches.
git worktree prune
git branch -d {{branch-name}}
git checkout main
git pull --ff-only origin main
```

`origin` ist das GitHub-Repository des Projekts. `main` liegt dort und wird
ausschließlich über den Pull Request aktualisiert (`gh pr create` /
`gh pr merge`).

Ein Push ist Teil des normalen Workflows und braucht keine zusätzliche Freigabe
des Menschen. Direkte Pushes auf `main` bleiben verboten
(GitHub-Branch-Protection und `pre-push/010-prevent-main-push`); Änderungen
gehen über Branch und Pull Request.

`main` bewegt sich nur über den Pull Request: Schlägt das Nachziehen mit
`--ff-only` fehl, gibt es lokale Commits außerhalb eines PR. Ein direkter
Commit auf `main` wird lokal bereits von `pre-commit/090-main-commit-guard`
abgelehnt; Merge-Commits aus `git merge` bleiben erlaubt, `MERGE_HEAD` wird
worktree-sicher bestimmt. Der `pre-push`-Schutz bleibt unverändert.

## 4. Ausnahme: Hook umgehen

Nur wenn der menschliche Anwender es ausdrücklich anweist, darf der
`pre-push`-Hook mit `git push --no-verify` umgangen werden. Das ist die
Ausnahme, nicht die Regel.

## 5. SemVer- und Release-Regeln

SemVer und Release gelten für jedes Projekt.

- Versionierung nach [Semantic Versioning](https://semver.org/lang/de/):
  `MAJOR.MINOR.PATCH`.
- Versionsquelle ist die erste vorhandene Datei in dieser Reihenfolge:
  `[project].version` in `pyproject.toml`, `version` in `package.json`, dann
  die erste nichtleere Zeile in `VERSION`.
- Pre-Release-Suffixe sind zulässig, wenn sie in der Versionsquelle stehen.
  Ein Tag muss exakt `v` plus dem vollständigen Quellwert entsprechen.
- Tags: `v{{major}}.{{minor}}.{{patch}}` (`tag_format = "v$version"`).
- Tool: commitizen (`cz`) mit `cz_conventional_commits`; Konfiguration in
  `pyproject.toml` unter `[tool.commitizen]`.
- Zuordnung: `feat` → MINOR, `fix` → PATCH, `BREAKING CHANGE` → MAJOR.
- Vor dem ersten Release ist ein Baseline-Tag erforderlich, damit `cz bump` die
  nächste Version berechnen kann.

### Release-Ablauf

```bash
# 1. Release-Worktree und Branch anlegen
#    Ab Projektstart gehört der Release-Branch zu einem Release-Task.
git worktree add worktrees/M{{meilenstein}}/task-{{task-id}}-release \
  -b M{{meilenstein}}/task-{{task-id}}-release

# 2. Vorschau: naechste Version aus den Commits ableiten
uvx --from commitizen==4.20.1 cz bump --dry-run --yes

# 3. Version in der Versionsquelle schreiben (kein Commit, kein Tag)
uvx --from commitizen==4.20.1 cz bump --files-only --yes

# 4. Committen, pushen, PR oeffnen
git commit -am "chore(release): bump version to {{version}}"
git push -u origin M{{meilenstein}}/task-{{task-id}}-release

# 5. Nach dem Merge auf main den Tag setzen und pushen
git checkout main && git pull --ff-only origin main
git tag v{{version}}
git push origin v{{version}}
```

- `CHANGELOG.md` bleibt manuell (Keep a Changelog); `cz bump` schreibt es
  nicht.
- Der Tag-Abgleich ist ein exakter Vergleich mit `v` plus Versionsquelle.
  `pre-push/020` liest die erste vorhandene Quelle in der oben genannten
  Reihenfolge und überspringt die Prüfung mit Hinweis, wenn die Quelle oder
  das nötige Werkzeug fehlt oder die Version nicht lesbar ist.
- Ein Baseline-Tag verwendet `v` plus den vollständigen Versionswert,
  einschließlich eines vorhandenen Pre-Release-Suffixes.
- **Range-Check:** `pre-push/040` prüft die Commit-Range der tatsächlich
  gepushten Refs gegen `origin/<default-branch>`, nicht gegen ein
  Baseline-Tag. Das Baseline-Tag ist nur für `cz bump` und für den
  Versionsvergleich nötig. Fehlt der Remote-Default-Branch oder `cz`/`uvx`,
  überspringt der Hook mit Hinweis.
- **Frisches Remote:** Bei einem neu angelegten Remote ist `origin/HEAD` nicht
  gesetzt, und der Hook kann den Default-Branch nicht ermitteln. Setze ihn
  einmalig mit `git remote set-head origin -a`; danach läuft der Range-Check.

## 6. Worktrees (Pflicht)

Entwicklung findet in einem Git-Worktree statt. Der Haupt-Checkout bleibt auf
`main` und sauber.

- Worktree-Wurzel: `worktrees/` (gitignored, innerhalb des Projekts)
- Ordner und Branch tragen denselben Namen:
  - Pre-Projekt: `{{branch-name}}`, solange `backlog/` nicht existiert.
  - Ab Projektstart: der Branch folgt dem Task-Muster aus Abschnitt 1.

```bash
# Pre-Projekt
git worktree add worktrees/{{branch-name}} -b {{branch-name}}

# Ab Projektstart
git worktree add worktrees/M1/task-12 -b M1/task-12

git worktree list
```

- Hooks gelten automatisch (gemeinsames `.git/hooks`).
- Wenn ein `uv.lock` vorhanden ist, synchronisiert `post-checkout` die Umgebung
  mit `uv sync --frozen`; ohne Lockfile ist dieser Hook ein No-Op.
- Ein Worktree pro Task; keine parallelen Änderungen im selben Worktree.
- Anlage ist idempotent: existiert Branch oder Worktree, wird er
  weiterverwendet, nicht neu erzeugt.
- Ein Worktree mit nicht versionierten Änderungen wird nicht mit `--force`
  entfernt; erst sichern, dann entfernen.
- Kein direkter Commit auf `main`, auch nicht im Haupt-Checkout; der Hook
  `pre-commit/090-main-commit-guard` lehnt ihn ab, Merge-Commits aus
  `git merge` bleiben erlaubt.

### Aufräumen

```bash
git worktree remove worktrees/{{branch-name}}
# prunable Einträge entfernen, bevor der Branch gelöscht wird
git worktree prune
git branch -d {{branch-name}}
```

## 7. Schreibhoheit

Die verbindliche Rollen- und Pfadzuordnung sowie die Grenzen der Rollen stehen
in [agents.md](agents.md).

Rollen- und Berechtigungserweiterungen brauchen die Freigabe des Menschen oder
ein Mehrheits-Council-Votum **vor** der Umsetzung. Erst danach folgt die
Pflegereihenfolge Tabelle → Hook → Host-Berechtigungen (siehe
[AGENTS.md](../AGENTS.md)).

## 8. Kontext und Übergabe

- Nach jedem Epic und jedem Meilenstein führt der Orchestrator ein `compact`
  durch.
- Er schätzt seinen Kontextverbrauch mit; an der Grenze arbeitet er nicht
  weiter, sondern schreibt die Übergabe.
- Die Übergabe ist `docs/uebergabe.md`, kein Chat-Text: Stand je Task, nächste
  Schritte, offene Entscheidungen, bekannte Fallen, prüfende Befehle.
- Er meldet ausdrücklich, dass er übergibt, und beendet die Arbeit.

Details: [communication.md](communication.md).

## 9. Temporäre Dateien

- Projekt-Temp: `.tmp/` im Projekt-Root, gitignored.
- Pro Task `.tmp/{{task-id}}/`; am Task-Ende aufräumen.
- `.tmp/` nie committen.
- Kein Schreiben nach `~`, `/var/tmp` oder in fremde Projektverzeichnisse.
- Ausnahme: vom Harness bereitgestelltes Temp (`{{harness-temp}}`) für
  Werkzeug-Ausgaben.

## 10. Abnahme

Die projektweite Abnahme nach den Gates (Test, Judge, Devil, Review,
Dokumentation) richtet sich nach dem [Abnahme-Katalog](abnahme.md);
Qualitätsprüfungen und Hooks stehen in [quality.md](quality.md).
