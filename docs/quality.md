# Qualität

[README](../README.md) → [docs/index.md](index.md) → **quality.md**

Sprachneutrale Übersicht über Hook-Verträge und Qualitätsprüfungen. Rückverweis:
[AGENTS.md](../AGENTS.md).

## 1. Hooks installieren und ausführen

Hooks liegen unter `.githooks/hooks/{{hook-typ}}/{{laufnummer}}-{{name}}`.
Nach einem frischen
Klon sind sie nicht installiert. Installation ist manuell erforderlich:

```bash
bash .githooks/autohook.sh install
```

`autohook.sh` führt alle Skripte des jeweiligen Hook-Typs aus und liefert den
ersten fehlgeschlagenen Exit-Code zurück. Beim Install leitet es die zu
installierenden Typen aus den Verzeichnissen unter `.githooks/hooks/` ab;
`AUTOHOOK_HOOKS` (kommasepariert) überschreibt diese Auswahl.
`post-index-change` und `reference-transaction` werden nicht installiert.

Für Hooks, die `stdin` lesen, legt `autohook.sh` eine temporäre Datei unter
`<repo_root>/.tmp/` an und entfernt sie beim Beenden. Vorhandene fremde Hooks
werden vor dem Ersetzen nach `<ziel>.pre-autohook.bak` verschoben und die
Sicherung wird gemeldet. Existiert dieses Backup bereits, bricht die
Installation mit einem Exit-Code ungleich 0 ab, statt den Hook zu überschreiben.
Nach dem Install prüft `autohook.sh`, dass jeder konfigurierte Eintrag existiert
und ausführbar ist.

## 2. Prüfungen vor dem Commit

`pre-commit` prüft ausschließlich gestagte Dateien, nicht den gesamten Baum.
Einzige Ausnahme ist MegaLinter, das den gesamten Baum prüft, weil diese
Version keine Dateiliste annehmen kann.

| Hook | Prüfung | Verhalten |
|------|---------|-----------|
| `pre-commit/010-lint-and-format` | Python: nur bei vorhandenem `pyproject.toml` und installiertem `ruff` | Fehlt Voraussetzung oder Werkzeug: Hinweis, Exit 0; sonst Ruff-Lint und Formatprüfung |
| `pre-commit/010-lint-and-format` | YAML: gestagte `*.yml` und `*.yaml` mit `yamllint` | Fehlt `yamllint`: Hinweis, kein Blocker |
| `pre-commit/010-lint-and-format` | JSON: gestagte `*.json` mit `python3 -m json.tool`, ohne `tsconfig*.json` | `*.jsonc` ausgeschlossen; fehlt `python3`: Hinweis, kein Blocker |
| `pre-commit/010-lint-and-format` | Markdown: `markdownlint` | Nur Hinweis, kein Blocker |
| `pre-commit/010-lint-and-format` | MegaLinter über den gesamten Baum (einzige Ausnahme von der Beschränkung auf gestagte Dateien) | Nur wenn installiert; fehlt es: Hinweis |
| `pre-commit/020-hygiene` | Konfliktmarker, Case-Duplikate gegen den Index und Dateien über 1 MiB, jeweils für gestagte Dateien | Blockiert den Commit |
| `pre-commit/030-secret-scan` | Gestagter Diff | Lokales `gitleaks git --staged`, dann Podman-Image, dann Minimal-Fallback auf dem Diff |
| `pre-commit/040-typos` | Gestagte Textdateien vieler Erweiterungen | Nur Hinweis, kein Blocker |
| `pre-commit/050-markdown-links` | Markdown-Links | Lokal `lychee`, dann Podman-Image, andernfalls klare Meldung „übersprungen“ |
| `pre-commit/080-backlog-worktree` | Backlog nur im Haupt-Checkout ändern | Blockiert, wenn in einem verknüpften Worktree Pfade unter `backlog/` gestaged sind; im Haupt-Checkout keine Wirkung |

`pre-commit/020-hygiene` und `pre-commit/060-role-write-scope` verlangen Bash
4.4 oder neuer, weil sie `mapfile -d` verwenden. Die übrigen Hooks mit
`mapfile` — `010-lint-and-format`, `040-typos` und `050-markdown-links` —
verwenden `mapfile -t` und laufen ab Bash 4.0.

Der Secret-Scan verwendet als gepinnte Container-Version
`ghcr.io/gitleaks/gitleaks:v8.30.1`; die Linkprüfung verwendet
`docker.io/lycheeverse/lychee:0.24.2`. Beide Pins sind bei Bedarf anzupassen.
Im Worktree ist der Podman-Pfad für den Secret-Scan nicht nutzbar; der Hook
meldet dies ausdrücklich, statt stillschweigend Erfolg zu melden.

Ohne `gitleaks` erkennt der Fallback nur bekannte Muster (OpenAI, Stripe,
Slack-Webhooks, JWTs, Datenbank-URLs mit Zugangsdaten und generische
Zuweisungen wie `password=`), aber keine beliebigen Zugangsdaten. `gitleaks`
ist die empfohlene Voraussetzung; ohne das Werkzeug ist der Scan eine
Stichprobe und kein vollständiger Schutz.

Schlägt der Commit-Hook wegen eines MegaLinter-Cache-Fehlers fehl, den Commit
**genau einmal** wiederholen; der zweite Lauf baut den Cache neu auf.
Scheitert der Commit danach erneut, ist das ein echter Befund und keine
Cache-Störung: dann den gemeldeten Linter-Fehler beheben, statt den Commit
erneut zu wiederholen.

## 3. Push- und Commit-Prüfungen

| Hook | Prüfung | Verhalten |
|------|---------|-----------|
| `pre-push/010` | Geschützte Branches und Branch-Bindung an Tasks | Blockiert `main` und den dynamisch ermittelten Default-Branch; `PROTECTED_BRANCHES` ergänzt weitere Branches, `main` bleibt immer geschützt. Mit vorhandenem `backlog/` muss jeder gepushte, nicht geschützte Branch dem Task-Muster `M<Zahl>/task-<ID>` oder `backlog/<JJJJ-MM-TT>` entsprechen; `BRANCH_PATTERN` ersetzt das Muster (POSIX-ERE), `BRANCH_CHECK=off` deaktiviert die Branch-Prüfung. Ohne `backlog/`: keine Branch-Prüfung |
| `pre-push/020` | Push von Tags gegen die Projektversion | Nur bei tatsächlich gepushten `refs/tags/v*`. Versionsquelle wie in [workflow.md](workflow.md#5-semver--und-release-regeln) beschrieben (erste vorhandene Datei aus `pyproject.toml`, `package.json`, `VERSION`); der Tag muss exakt `v` plus Version sein; fehlt die Quelle oder das nötige Werkzeug: Hinweis und Exit 0 |
| `pre-push/030` | `uv lock --check` | Wird ohne `uv.lock` oder `uv` übersprungen |
| `pre-push/040` | Tatsächlich gepushte Refs gegen `origin/<default-branch>` | Fehlt der Remote-Default-Branch oder `cz`/`uvx`: Hinweis und Exit 0 |
| `commit-msg/010` | Conventional-Commit-Format | `conventional-pre-commit`, danach `uvx` mit Version `conventional-pre-commit==4.5.0`, danach eingebaute Bash-Regel; Formatverstöße blockieren auch ohne externe Abhängigkeit |
| `post-merge/010`, `post-checkout/010` | `uv sync --frozen` | No-Op ohne `uv.lock` oder `uv` |

Für den Commit-Nachrichten-Check ist `conventional-pre-commit==4.5.0`
gepinnt und bei Bedarf anzupassen. `commitizen==4.20.1` ist ebenfalls gepinnt.
`typos` wird vom Hook als lokales Werkzeug ohne Versionsbindung aufgerufen;
eine gepinnte Version gibt es dafür nicht.

## 4. Optionale Python- und uv-Prüfungen

Die folgenden Regeln gelten nur, wenn die jeweils genannten Projektdateien
existieren:

- **Python (optional; `pyproject.toml`):** Ruff wird nur ausgeführt, wenn
  zusätzlich `ruff` installiert ist. Ohne Ruff gibt es einen Hinweis und Exit 0.
- **uv (optional; `uv.lock`):** `pre-push/030` prüft das Lockfile mit
  `uv lock --check`; `post-merge` und `post-checkout` führen `uv sync --frozen`
  nur mit vorhandenem `uv.lock` und installiertem `uv` aus.
- Der Tag-Abgleich liest die Version nur bei einem tatsächlichen Tag-Push und
  aus der ersten vorhandenen Quelle (`pyproject.toml`, `package.json`,
  `VERSION`).

## 5. Startprobe

`scripts/doctor.sh` prüft die Hooks einschließlich `core.hooksPath` und
Symlink-Ziel sowie die Ausführbarkeit der Hook-Skripte. `uv`/`python3` werden
geprüft, wenn `pyproject.toml` oder `uv.lock` vorhanden ist; die
Lockfile-Prüfung läuft nur bei vorhandenem `uv.lock`. `skills-lock.json` wird
mit `jq`, ersatzweise mit `python3`, validiert; fehlen beide Werkzeuge, gibt es
eine Warnung. Ein fehlendes `backlog/` wird ebenfalls als Warnung gemeldet.
Zusätzlich prüft die Startprobe die Versionsquelle und – bei vorhandenem
`backlog/` – den aktuellen Branch gegen das Task-Muster (Verstoß: Warnung).
Einträge in `skills-lock.json` mit `skillPathScope: "project"` werden gegen die
tatsächlich vorhandene Datei geprüft; fehlt sie, gibt es eine Warnung mit den
betroffenen Pfaden. Einträge mit `skillPathScope: "upstream"` verweisen auf das
Upstream-Repository und werden nicht geprüft.
Exit 1 wird nur bei echten Fehlern zurückgegeben.

Im Auslieferungszustand der Vorlage sind die Hooks nicht installiert. Die
Startprobe leitet fünf erwartete Hook-Typen aus den Verzeichnissen unter
`.githooks/hooks/` ab und meldet die fünf fehlenden Typen als Fehler; insgesamt
liegen dort 13 Hook-Skripte. Sie endet mit Exit 1.
Das ist erwartet und kein Mangel der Vorlage; nach
`bash .githooks/autohook.sh install` läuft sie fehlerfrei.

## 6. Markdown-Einrückung normalisieren

Der `EDITORCONFIG_EDITORCONFIG_CHECKER` weist jede Zeile zurück, deren
führende Leerzeichen kein Vielfaches von `indent_size` sind. Agenten, die
Voten und Nachweise schreiben, rücken Fortsetzungszeilen unter nummerierten
Listen häufig mit drei oder fünf Leerzeichen ein — bei `indent_size = 2` ist
das ein Gate-Befund.

`scripts/normalize-markdown.sh` korrigiert das vor dem Commit:

```bash
scripts/normalize-markdown.sh docs/nachweise/  # ein Verzeichnis
scripts/normalize-markdown.sh                  # alle versionierten Markdown-Dateien
```

Das Skript ändert ausschließlich die Einrückung, lässt Inhalte in
Codeblöcken unangetastet und verändert weder Text noch Struktur.

## 7. Schreibhoheit der Rollen

`.githooks/hooks/pre-commit/060-role-write-scope` setzt die Tabelle aus
[agents.md](agents.md) technisch durch. Der Hook liest den
`Role:`-Trailer der Commit-Nachricht und lehnt jeden Commit ab, dessen
gestagte Pfade außerhalb der Schreibhoheit dieser Rolle liegen.

`Role: orchestrator` darf `AGENTS.md` und die Codemap-Dateien
(`.slim/codemap.json`, `codemap.md`, `*/codemap.md`) schreiben. Ein Commit
mit dieser Rolle, der einen anderen Pfad stagt, wird abgelehnt. Siehe
[AGENTS.md, Abschnitt 0](../AGENTS.md#0-der-orchestrator-macht-nichts-selbst).

Der Hook ersetzt keine Host-Berechtigungen. Die harte Schranke ist `deny` auf
alle Schreibwerkzeuge des Orchestrators im Host, ausgenommen `edit` und
`write` auf `AGENTS.md` und die Codemap-Dateien, und `deny` auf jede Shell;
sie muss in der Umgebung eingerichtet werden, nicht im Projekt.

## 8. Dokumentation

- Dokumentation im selben Task aktualisieren, vor dem Merge.
- Veraltete oder falsche Dokumentation löschen, nicht kommentieren.
- Dokumentation beschreibt den bestätigten Ist-Zustand, nicht eine Absicht.
- Ein Thema pro Datei; sprechende Dateinamen.
- Kommentare erklären das Warum, nicht das Was.

## 9. Weiterführende Dokumente

- [Testkonzept](testing.md)
- [Observability-Konzept](observability.md)
- [Testautomatisierung mit Robot Framework](robotframework-atdd.md) — optionales
  ATDD-Beispiel unter `examples/atdd-pricing/` mit eigener `pyproject.toml`
  und `uv.lock`; die Wurzel-`pyproject.toml` bekommt dafür keine
  Robot-Abhängigkeit.
