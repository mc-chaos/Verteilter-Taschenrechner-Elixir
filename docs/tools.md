# Werkzeuge und Bezugsquellen

[README](../README.md) → [docs/index.md](index.md) → **tools.md**

## 1. Zweck und Geltungsbereich

Diese Datei führt die Bezugsquellen und die Binary-Werkzeuge des Projekts. Sie
ist die Pflegestelle für alles, was das Projekt von außen bezieht oder als
Binary bereitstellt: Agent Skills, Language Server, Container-Images und
Werkzeuge, die die Hooks aufrufen.

**Bewusst ohne Versionsnummern.** Hier steht, woher etwas kommt und wie es
projektlokal beschafft wird — nicht, in welcher Version. Versionsangaben in
einer Dokumentation veralten schneller, als sie gepflegt werden, und führen
dazu, dass veraltete Versionen installiert werden. Wo eine Version festgehalten
werden muss, gehört sie in die Abhängigkeitsdatei des Projekts
(`package.json`, `pyproject.toml`) oder in `skills-lock.json`, das Commits
pinnt. Die Hooks pinnen ihre Container-Images im Code; auch diese Datei nennt
nur die Quelle.

## 2. Bezugsquellen

| Gegenstand | Quelle | Lizenz | Ablage im Projekt |
| --- | --- | --- | --- |
| Agent Skills | je Skill in `skills-lock.json` und [suggested_skills.md](suggested_skills.md) | je Quelle, als `LICENSE` im Skill-Verzeichnis | `.agents/skills/<name>/` |
| Language Server | siehe Abschnitt 3 | je Werkzeug | `.tools/` oder `node_modules/` |
| Container-Images der Hooks | `ghcr.io/gitleaks/gitleaks`, `docker.io/lycheeverse/lychee` | je Image | werden bei Bedarf geladen, nicht versioniert |

## 3. Binary-Werkzeuge

Alle Werkzeuge werden projektlokal beschafft; globale Installationen sind nicht
zulässig (siehe [AGENTS.md](../AGENTS.md), Abschnitt 5).

| Werkzeug | Zweck | Projektlokale Beschaffung | Aufruf |
| --- | --- | --- | --- |
| `pyright` | Language Server für Python | `npm install --save-dev pyright` | `npx pyright-langserver --stdio` |
| `python-lsp-server` | Alternative für Python | `uv add --dev python-lsp-server` | `uv run pylsp` |
| `typescript-language-server` | Language Server für TypeScript und JavaScript | `npm install --save-dev typescript-language-server typescript` | `npx typescript-language-server --stdio` |
| `gopls` | Language Server für Go | `go get -tool golang.org/x/tools/gopls@latest` (Go ab 1.24) | `go tool gopls` |
| `marksman` | Language Server für Markdown | Release-Binary nach `.tools/marksman` legen | `.tools/marksman server` |
| `vscode-json-languageserver` | Language Server für JSON | `npm install --save-dev vscode-json-languageserver` | `npx vscode-json-languageserver --stdio` |
| `yaml-language-server` | Language Server für YAML | `npm install --save-dev yaml-language-server` | `npx yaml-language-server --stdio` |
| `bash-language-server` | Language Server für Bash | `npm install --save-dev bash-language-server` | `npx bash-language-server start` |
| `dockerfile-language-server-nodejs` | Language Server für Dockerfiles | `npm install --save-dev dockerfile-language-server-nodejs` | `npx docker-langserver --stdio` |
| `robotframework-lsp` | Language Server für Robot Framework | `uv add --dev robotframework-lsp` | `uv run robotframework_ls` |
| `elixir-ls` | Elixir language server | Release zip into `.tools/elixirls/` | `.tools/elixirls/language_server.sh --stdio` |
| `Hex`, `Rebar` | Mix packages | `MIX_HOME=$PWD/.tools/mix mix local.hex --force; MIX_HOME=$PWD/.tools/mix mix local.rebar --force` | `MIX_HOME=$PWD/.tools/mix mix hex.info` |
| `rust-analyzer`, `jdtls`, `clangd` | Language Server ohne Paketmanager | Binary nach `.tools/` legen | Pfad in `opencode.jsonc` |
| `gitleaks` | Secret-Scan im `pre-commit`-Hook | lokal oder als Podman-Image | vom Hook aufgerufen |
| `lychee` | Markdown-Link-Check im `pre-commit`-Hook | lokal oder als Podman-Image | vom Hook aufgerufen |
| `markdownlint-cli` | Markdown-Lint im `pre-commit`-Hook, nur Hinweis | `npm install --save-dev markdownlint-cli` | `node_modules/.bin/markdownlint` |

### Marksman

Marksman ist ein eigenständiges Binary; die Releases liefern fertige Binaries
für Linux, macOS und Windows. Nach dem Download umbenennen, ausführbar machen
und nach `.tools/marksman` legen. `.tools/` ist in der `.gitignore`
ausgenommen. Auf macOS blockiert die Quarantäne das Binary; dann hilft
`xattr -d com.apple.quarantine .tools/marksman`.

Marksman braucht einen Projektwurzelordner: Entweder ein Git-Repository oder
eine `.marksman.toml` im Wurzelverzeichnis. Ohne sie arbeitet der Server im
Einzeldateimodus und findet keine Verweise über Dateigrenzen hinweg.

### robotframework-lsp

Das PyPI-Paket heißt `robotframework-lsp`, das Kommando dagegen
`robotframework_ls` — mit `ls`, nicht `lsp`. Der Server startet ohne Flag über
stdio; `--tcp`, `--host` und `--port` sind nur für einen TCP-Betrieb gedacht.
Lizenz: Apache-2.0. Das Paket zieht `robotframework` als Abhängigkeit nach.

Die Projektbeschreibung auf PyPI weist darauf hin, dass der Server vorrangig
für die Kunden von Robocorp und Sema4.ai gepflegt wird und die Unterstützung
für die neuesten Robot-Framework-Versionen nicht garantiert ist. Ein Projekt
prüft den Start deshalb mit einem Testaufruf, bevor es sich darauf verlässt.

### Bekannte Lücke bei den Hook-Werkzeugen

`markdownlint` löst der Hook projektlokal auf. `ruff`, `yamllint`, `typos` und
`megalinter` ruft er dagegen weiterhin über den `PATH` auf: Eine projektlokale
Installation dieser vier Werkzeuge wird vom Hook erst erkannt, wenn sie im
`PATH` liegt. Die Regel aus [AGENTS.md](../AGENTS.md) Abschnitt 5 ist für sie
damit noch nicht erfüllt; das Schließen der Lücke ist eine offene Aufgabe.

Projektlokal beschaffen lassen sie sich so:

| Werkzeug | Projektlokale Beschaffung | Aufruf |
| --- | --- | --- |
| `ruff` | `uv add --dev ruff` | `uv run ruff` |
| `yamllint` | `uv add --dev yamllint` | `uv run yamllint` |
| `typos` | Release-Binary nach `.tools/typos` legen | `.tools/typos` |
| `megalinter` | `uv add --dev megalinter` | `uv run megalinter run --runtimes auto` |

### `uvx` als Ausweichweg zweier Hooks

Zwei Hooks nutzen `uvx` als Ausweichweg: `commit-msg/010` für
`conventional-pre-commit` und `pre-push/040` für `commitizen`, jeweils mit
gepinnter Version. Beide bevorzugen das lokal installierte Werkzeug und fallen
erst dann auf `uvx` zurück. `uvx` führt ein Werkzeug in einer isolierten
Cache-Umgebung aus und legt keine Projektabhängigkeit an: Es ist damit kein
projektlokaler Bezug, aber auch keine globale Installation.

## 4. Pflege

- Jedes neue Werkzeug und jede neue Bezugsquelle bekommt eine Zeile in
  Abschnitt 2 oder 3 — ohne Versionsnummer.
- Wird eine Version gebraucht, gehört sie in die Abhängigkeitsdatei oder in
  `skills-lock.json`, nicht hierher.
- Ändert sich die Beschaffung eines Werkzeugs, wird die Zeile angepasst und
  der Aufruf in `opencode.jsonc` oder im Hook geprüft.
- Die Konfiguration der Language Server steht in [lsp.md](lsp.md); diese Datei
  führt nur die Beschaffung.

## 5. Bezug zu anderen Dokumenten

- [lsp.md](lsp.md) — wie Language Server konfiguriert werden
- [suggested_skills.md](suggested_skills.md) — Agent Skills und ihre Quellen
- `skills-lock.json` — gepinnte Commits der Skills
- [quality.md](quality.md) — Hooks und Prüfwerkzeuge
