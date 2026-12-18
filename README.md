# {{projekt-name}}

> **Ausfüllhinweis (nach dem Ausfüllen löschen):** Ersetze alle Platzhalter
> in doppelten geschweiften Klammern (`{{…}}`). Lösche die Abschnitte, die
> als optional markiert sind und die dieses Projekt nicht braucht. Entferne
> danach diesen Hinweis.

{{Kurzbeschreibung in einem Satz: Was ist das, und was tut es?}}

## Zweck

{{Warum gibt es dieses Projekt? Welches Problem löst es, und für wen?}}

## Voraussetzungen

- Git
- Bash ≥ 4.0 (die Hooks nutzen `mapfile`; macOS liefert standardmäßig 3.2).
  Die Hooks `pre-commit/020-hygiene` und `pre-commit/060-role-write-scope`
  verlangen Bash ≥ 4.4 (wegen `mapfile -d`); die übrigen Hooks laufen ab
  Bash 4.0.
- Node.js (nur für den Visual Companion des `brainstorming`-Skills)
- Python ≥ 3.9 (nur für den Skill `omoslim-free-model-config`)
- {{weitere Werkzeuge, die dieses Projekt benötigt}}

## Setup

Dieses Verzeichnis ist eine Vorlage. Für ein neues Projekt wird es kopiert und
ohne die enthaltene Git-Historie neu initialisiert:

```bash
cp -r _tpl_Project {{projekt-name}}
cd {{projekt-name}}
rm -rf .git
git init -b main
backlog init "{{projekt-name}}" --agent-instructions none   # optional, wenn das Projekt backlog.md nutzt
git add .
git commit -m "chore: initial commit"
# Repository und Remote anlegen: siehe „Repository über GitHub CLI erzeugen“
git push -u origin main
bash .githooks/autohook.sh install   # erst nach dem ersten Push
```

Die Hooks werden erst nach dem ersten Push installiert: `pre-push/010`
blockiert Pushes auf `main`, und ein frisch initialisiertes Repository hat
noch keinen anderen Branch. Nutzt du im Abschnitt „Repository über GitHub CLI
erzeugen“ die Variante mit `--push`, entfällt der separate `git push`.

`rm -rf .git` ist der entscheidende Schritt: Die mitgelferte Historie, das
Remote und der Tag `v0.1.0` stammen aus dem Ursprungsprojekt und dürfen nicht
in das neue Projekt wandern. Nach `git init` beginnt die Historie leer.

{{weitere Einrichtungsschritte}}

## Nutzung

```bash
{{die wichtigsten Befehle: starten, testen, bauen}}
```

## Projektstruktur

| Pfad | Inhalt |
| ------ | -------- |
| `src/` | {{Quellcode}} |
| `tests/` | {{Tests}} |
| `docs/` | {{Dokumentation}} |
| `examples/` | Optionale, eigenständige Beispiele (z. B. `atdd-pricing/`) |
| `AGENTS.md` | Regeln für Agenten und Mitwirkende |

## Dokumentation

Doku-Einstieg: **[docs/index.md](docs/index.md)**

Anker-Kette: [README.md](README.md) → [docs/index.md](docs/index.md) →
[docs/PROJECT.md](docs/PROJECT.md)

Changelog: **[CHANGELOG.md](CHANGELOG.md)**

Sicherheitslücken melden: **[SECURITY.md](SECURITY.md)**

Fehlen die Doku-Dateien noch, lege sie an oder entferne die betreffenden Links.

Weitere Themen:
[Tests](docs/testing.md) · [Abnahme-Katalog](docs/abnahme.md) ·
[Observability](docs/observability.md) ·
[Product Decision Records](docs/pdr/README.md) ·
[Language Server](docs/lsp.md) ·
[Werkzeuge und Bezugsquellen](docs/tools.md) ·
[Testautomatisierung mit Robot Framework](docs/robotframework-atdd.md)

## Mitwirken

Alle Änderungen laufen über einen Feature-Branch und einen Pull Request gegen
`main`. Die verbindlichen Regeln stehen in **[AGENTS.md](AGENTS.md)**.

## Task-Hierarchie

Aufgaben sind hierarchisch als Epic → Story → Task → Subtask organisiert.
Details: [docs/task-management.md](docs/task-management.md).

## Versionierung

Semantic Versioning (SemVer) ist für jedes Projekt verbindlich. Details zu
Versionsquelle, Tag-Regel und Release-Ablauf stehen in
[docs/workflow.md](docs/workflow.md#5-semver--und-release-regeln).
Versions-Tags haben das Format `v` gefolgt von der Version, zum Beispiel
`v{{version}}`.

<!-- ===================================================================== -->
<!-- Optionale Abschnitte: löschen, wenn das Projekt sie nicht nutzt.      -->
<!-- ===================================================================== -->

## Task-Management (backlog.md)

> **Optional.** Löschen, wenn das Projekt kein Task-Management braucht.

Dieses Repository nutzt **[backlog.md](https://github.com/MrLesk/Backlog.md)**
(CLI `backlog`) zur Verwaltung von Aufgaben. Tasks liegen unter `backlog/tasks/`.

```bash
# Backlog initialisieren (einmalig)
backlog init "{{projekt-name}}" --agent-instructions none

# Aufgaben auflisten
backlog task list --plain

# Neue Aufgabe anlegen
backlog task create "Titel" -d "Warum" --ac "Kriterium 1" --ac "Kriterium 2"
```

## Repository über GitHub CLI erzeugen

Voraussetzung: `gh` ist installiert und angemeldet.

```bash
gh auth login
```

Neues Repository anlegen und klonen:

```bash
gh repo create "{{projekt-name}}" --{{sichtbarkeit}} --clone
cd "{{projekt-name}}"
```

Ein vorhandenes lokales Verzeichnis als Repository veröffentlichen:

```bash
git init
git add .
git commit -m "chore: initial commit"
gh repo create "{{projekt-name}}" --{{sichtbarkeit}} --source=. --remote=origin --push
```

`{{sichtbarkeit}}` ist `public` oder `private`; die Antwort kommt aus dem
Projektstart-Interview (siehe [docs/project-start.md](docs/project-start.md)).

Installiere die Hooks erst **nach dem ersten Push**. Der `pre-push`-Hook
blockiert Pushes auf den dynamisch ermittelten Default-Branch sowie auf
`main`; nach der Installation muss die erste Veröffentlichung daher bereits
erfolgt sein.

## Git-Workflow und Hooks

> **Optional.** Löschen, wenn das Projekt keine Git-Hooks nutzt.

Nach einem frischen Klon sind die Hooks nicht installiert. Installiere sie
manuell:

```bash
bash .githooks/autohook.sh install
```

Autohook führt alle zu einem Hook-Typ gehörenden Skripte aus und gibt den
ersten fehlgeschlagenen Exit-Code zurück. Die zu installierenden Hook-Typen
lassen sich über `AUTOHOOK_HOOKS` konfigurieren. `post-index-change` und
`reference-transaction` werden nicht installiert.

Neue Hook-Skripte liegen in `.githooks/hooks/{{hook-typ}}/`. Die dreistellige
Nummer im Dateinamen legt die Reihenfolge fest; Skripte müssen ausführbar sein.

### Hook-Prüfungen

Kurzübersicht (Details in [docs/quality.md](docs/quality.md)):

- `pre-commit/010` — Linting und Formatierung (Python, YAML, JSON, Markdown,
  MegaLinter).
- `pre-commit/020-hygiene` — Konfliktmarker, Case-Duplikate, große Dateien.
- `pre-commit/030-secret-scan` — Secret-Scan des gestagten Diffs.
- `pre-commit/040-typos` — Tippfehlerprüfung.
- `pre-commit/050-markdown-links` — Markdown-Links.
- `pre-push/010` — geschützte Branches und Branch-Bindung an Tasks.
- `pre-push/020` — Tags gegen die Projektversion.
- `pre-push/030` — `uv lock --check`.
- `pre-push/040` — gepushte Refs gegen `origin/<default-branch>`.
- `commit-msg/010` — Conventional-Commit-Format.
- `post-merge/010`, `post-checkout/010` — `uv sync --frozen`.

Branch-Muster und optionale Prüfwerkzeuge stehen in
[docs/workflow.md](docs/workflow.md) und [docs/quality.md](docs/quality.md).

## Startprobe

> **Optional.** Löschen, wenn das Projekt kein `scripts/doctor.sh` enthält.

```bash
scripts/doctor.sh
```

Die Startprobe prüft die Hooks einschließlich `core.hooksPath` und Symlink-Ziel,
die Ausführbarkeit der Hook-Skripte, `skills-lock.json` mit `jq` sowie das
Vorhandensein von `backlog/`. Sie prüft `uv` und ein Lockfile nur, wenn diese
im Projekt vorhanden sind. Fehlendes `jq` oder `backlog/` wird als Warnung
gemeldet. Exit 1 gibt es nur bei echten Fehlern; fehlendes Python oder `uv`
allein lässt die Probe nicht fehlschlagen.

Im Auslieferungszustand der Vorlage sind die Hooks nicht installiert. Die
Startprobe meldet dann fünf fehlende Hooks und endet mit Exit 1 — das ist
erwartet. Nach `bash .githooks/autohook.sh install` läuft sie fehlerfrei.

## Python und Code-Qualität

> **Optional.** Nur behalten, wenn das Projekt `pyproject.toml` und/oder
> `uv.lock` verwendet. Prüfschritte an die tatsächliche Konfiguration anpassen.

Ein `uv.lock` kann Abhängigkeiten fixieren. Wenn Projekt und Lockfile vorhanden
sind, richtet `uv sync --frozen` die Umgebung daran aus:

```bash
uv sync --frozen
```

Die Python-Prüfung im `pre-commit`-Hook läuft nur, wenn `pyproject.toml`
vorhanden und `ruff` installiert ist. Ohne diese Voraussetzungen gibt sie einen
Hinweis aus und beendet sich erfolgreich. `pre-push` prüft ein vorhandenes
Lockfile mit `uv lock --check`; Lifecycle-Hooks führen `uv sync --frozen` nur
bei vorhandenem Lockfile und `uv` aus.

## Konfiguration und Secrets

> **Optional.** Löschen, wenn das Projekt keine lokale Konfiguration braucht.

Die Vorlage für die lokale Konfiguration liegt als `.env.example` im
Repository. Kopiere sie und trage die lokalen Werte nur in der Kopie ein:

```bash
cp .env.example .env
```

`.env` ist in `.gitignore` ausgeschlossen und wird nie committet. Secrets
(Passwörter, Tokens, API-Keys) gehören ausschließlich dorthin, niemals in
Markdown-Dateien oder ins Git. Die Vorlage enthält nur Platzhalter und
Kommentare; sie ist die einzige Datei mit Umgebungsvariablen, die versioniert
wird.

## Testautomatisierung (ATDD)

> **Optional.** Löschen, wenn das Projekt keine Akzeptanztests mit Robot
> Framework braucht.

Ein lauffähiges ATDD-Beispiel liegt unter
`examples/atdd-pricing/`: fachliche Szenarien, Keywords, Glue-Library und ein
minimales Demo-Testobjekt, mit eigener `pyproject.toml` und `uv.lock`.
Dokumentation: **[docs/robotframework-atdd.md](docs/robotframework-atdd.md)**

```bash
cd examples/atdd-pricing
uv sync
uv run robot --pythonpath src -d reports tests/acceptance
```

## Architektur der Template-Komponenten

> **Optional.** Löschen, wenn das Projekt diese Komponenten nicht übernimmt.

| Komponente | Pfad | Zweck |
| --- | --- | --- |
| Autohook-Dispatcher | `.githooks/autohook.sh` | Installiert Hook-Einstiege und startet die Skripte pro Hook-Typ |
| Hook-Skripte | `.githooks/hooks/<typ>/` | Enthält die Prüfungen und Abläufe des jeweiligen Hook-Typs |
| Editor-Konfiguration | `.editorconfig` | Vereinheitlicht Editor-Einstellungen |
| MegaLinter-Konfiguration | `.megalinter.yaml` | Konfiguriert MegaLinter, sofern das Projekt ihn nutzt |
| OpenCode-Konfiguration | `opencode.jsonc` | Aktiviert die Language Server; siehe [docs/lsp.md](docs/lsp.md) |
| Python-Projektkonfiguration | `pyproject.toml` (optional) | Projektmetadaten und gegebenenfalls Python-Werkzeuge |
| Skill-Lockdatei | `skills-lock.json` | Hält Skill-Metadaten fest, sofern verwendet |
| Agent Skills | `.agents/skills/` | Ablage portabler Agent Skills |
| Judge-Skill | `.agents/skills/judge/SKILL.md` | Prüft Task-Abnahmekriterien und Nachweise, nicht die Codequalität |
| Spec-Delta-Vorlage | `docs/templates/spec-delta.md` | Vorlage für dokumentierte Spezifikationsänderungen |
| Spec-Vorlage | `docs/templates/spec.md` | Vorlage für Spezifikationen |

---

*Diese README bei relevanten Code- oder Konfigurationsänderungen aktualisieren.*
