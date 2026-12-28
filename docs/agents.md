# Agenten

[README](../README.md) → [docs/index.md](index.md) → **agents.md**

Zentrale Übersicht der Agenten: Rollen, Rechte, Aufgaben und Einsatz.
Rückverweis: [AGENTS.md](../AGENTS.md)

## 1. Zweck

Diese Datei ist die zentrale und einzige Agenten-Übersicht des Projekts. Sie
enthält die verbindliche Rollen- und Pfadzuordnung, die Grenzen der Rollen
sowie den Katalog der Agenten mit Aufgabe, Einsatz und Rückgabe beziehungsweise
Votum. Die Rollen-Tabelle hier ist die alleinige Wahrheit für Rolle,
Schreibrecht und Agent; sie wird in anderen Dokumenten nicht wiederholt,
sondern nur verlinkt.

Bei einer offenen Menschen-Frage kann der Orchestrator das Council
befragen; ein Mehrheits-Votum gilt als Antwort des Menschen. Ablauf
und Grenzen stehen in [AGENTS.md](../AGENTS.md) Abschnitt 4, der
Bus-Mechanismus in [communication.md](communication.md) Abschnitt 1.

## 2. Rollen und Schreibhoheit

Ein Zweig, eine Rolle. Jede Rolle schreibt nur in ihrem Bereich; fremde Dateien
werden per Task angefordert.

| Rolle | Schreibrecht | Agent |
| --- | --- | --- |
| `orchestrator` | `AGENTS.md`, `.slim/codemap.json`, `codemap.md`, `*/codemap.md`, `backlog/**` | `orchestrator` |
| `governance` | `docs/`, `README.md`, `CHANGELOG.md`, `SECURITY.md`, `.agents/`, `CLAUDE.md` | `chronicler`, `documenter` |
| `smith` | `src/`, `crates/`, `services/backend/`, `services/frontend/`, `services/webui/`, `lib/`, `apps/*/lib`, `priv/**`, `apps/*/priv/**`, `apps/*/assets/**`, `pyproject.toml`, `uv.lock`, `Cargo.toml`, `Cargo.lock`, `package.json`, `tsconfig.json`, `tests/Cargo.toml`, `mix.exs`, `apps/*/mix.exs`, `mix.lock`, `.formatter.exs` | `smith` |
| `prover` | `tests/`, `test/`, `apps/*/test` | `prover` |
| `warden` | `podman-compose.yml`, `Containerfile`, `Containerfile.*`, `container/**`, `config/`, `services/db/`, `services/otel/`, `scripts/`, `.githooks/`, `.tools/`, `opencode.jsonc`, `VERSION`, `.megalinter.yaml`, `.yamllint`, `.gitignore`, `.editorconfig`, `.dockerignore`, `.containerignore`, `.opencode/`, `.github/`, `.cursorrules` | `warden` |
| `backlog` | `backlog/` | `fast-generic` |

Der Orchestrator darf zusätzlich die Bus-Ablage `.bus/**` schreiben; sie bleibt
Laufzeitzustand und wird nicht committet. Der Hook erlaubt für
`Role: orchestrator` `AGENTS.md`, die Codemap-Dateien
(`.slim/codemap.json`, `codemap.md`, `*/codemap.md`) und Pfade unter
`backlog/`. Pfade unter `backlog/` werden nur über die Backlog-CLI über
`scripts/backlog.sh` gepflegt, nicht über `edit`/`write`.

Diese Tabelle ist die verbindliche Rollen- und Pfadzuordnung. Der Hook
`.githooks/hooks/pre-commit/060-role-write-scope` lehnt einen Commit ab, wenn
gestagte Pfade außerhalb der zugehörigen Schreibhoheit liegen. Zusätzlich darf
`prover` unter `tests/` keine Manifest-Dateien schreiben. Der Hook prüft dafür
die Basisnamen `pyproject.toml`, `uv.lock`, `Cargo.toml`, `Cargo.lock`,
`package.json`, `package-lock.json`, `pnpm-lock.yaml` und `tsconfig.json`;
enthält ein Commit von `prover` eine solche Datei unter `tests/`, wird er
abgelehnt.

Zusätzlich gibt es je Rolle eine Sperrliste (`role_denied_paths`), die die
Erlaubnisliste schlägt. `smith` darf keine Testpfade schreiben (`*/src/test/*`,
`*/__tests__/*`, `*/spec/*`, `*_test.go`, `*_test.py`, `test_*.py`,
`*Test.java`, `*Tests.java`, `*IT.java`, `*.test.*`, `*.spec.*`); sie gehören
`prover`.

- Der Orchestrator schreibt `AGENTS.md` und die Codemap-Dateien
  (`.slim/codemap.json`, `codemap.md` in beliebigen Verzeichnissen); sonst
  keine Datei. Pfade unter `backlog/` pflegt er ausschließlich über die
  Backlog-CLI über `scripts/backlog.sh`; siehe
  [AGENTS.md, Abschnitt 0](../AGENTS.md#0-der-orchestrator-macht-nichts-selbst).
- **Smith und Prover schreiben nicht ineinander.** Der Prover kommt nicht
  an `src/`, der Smith nicht an `tests/`. Das ist die technische
  Absicherung von TDD: wer implementiert, kann keinen Test abschwächen.
- `docs/` gehört `governance`. Weder Smith noch Prover schreiben
  Dokumentation; sie melden den Bedarf als Befund.
- Ein Task über mehrere Bereiche wird zerlegt.
- Vor dem Commit den Diff gegen den eigenen Bereich prüfen.
- Jeder Commit trägt den `Role:`-Trailer. Der Hook
  `.githooks/hooks/pre-commit/060-role-write-scope` prüft ihn gegen diese
  Tabelle.
- Es gibt **keine** Pre-Projekt-Ausnahme für Schreibrechte. Vor dem ersten
  Commit gilt dieselbe Tabelle.
- Der Status eines Tasks wird als Regel von der Rolle gesetzt, die die
  Arbeit beendet hat. Der Orchestrator darf den Backlog über
  `scripts/backlog.sh` (create, edit, set status) lesen und pflegen; er
  schreibt kein Votum, kein Nachweis und keine Übergabe.

## 3. Grenzen der Rollen

Die Agenten `smith`, `prover` und `warden` haben zusätzlich zu `edit` und
`write` mutierende Bash-Muster gesperrt: `sed -i`, `tee`, `cp`, `mv`, `rm`
sowie `git push`, `merge`, `rebase`, `reset`, `restore`, `stash`,
`checkout`, `apply`, `worktree` und `branch`. `git add` und `git commit`
dürfen sie selbst ausführen; der Hook
`.githooks/hooks/pre-commit/060-role-write-scope` bleibt die inhaltliche
Schranke und prüft die gestagten Pfade gegen die Rolle.

Die Agenten `documenter` und `chronicler` (Rolle `governance`) haben eine
eingeschränkte Shell, die nur `git add` und `git commit` erlaubt.

**Bekannte Lücke:** Eine Ausgabeumleitung wie `cargo test > datei` ist
weiterhin möglich. Sie kann eine Datei erzeugen, die ohne `git add` nicht in
den Index gelangt; wer sie stagt, muss mit dem Hook rechnen, der die
gestagten Pfade gegen die Rolle prüft, und ein unsauberer Arbeitsbaum fällt
dem Test-Gate auf. Die harte Schranke bleibt die Host-Berechtigung.

## 4. Agenten-Katalog

Quellen dieser Tabelle sind die `description`-Felder in
`.opencode/oh-my-opencode-slim.json` (Abschnitt `agents`), die Gates in
[project-start.md](project-start.md#5-gates), `AGENTS.md` Abschnitt 0 und 5
sowie [workflow.md](workflow.md). Für `fixer`, `explorer`, `oracle`,
`observer` und `designer` ist die Host-Agentenkonfiguration die Quelle. Wo
keine Quelle eine Zuständigkeit belegt, bleibt das Feld leer.

| Agent | Aufgabe | Einsatz | Rückgabe/Votum |
| --- | --- | --- | --- |
| `orchestrator` | Projekt-Leiter: verteilt Aufgaben, routet Befunde, verwaltet Branches und Worktrees, merged nach grünen Gates | Verteilt und routet, prüft den Status und integriert; schreibt nur `AGENTS.md`, die Codemap-Dateien und die Bus-Ablage; der Backlog wird über `scripts/backlog.sh` gepflegt | Prüft mit `backlog task view`, ob alle fünf Voten vorliegen; kann Statusabfragen über `scripts/backlog.sh` selbst ausführen; transkribiert kein Votum |
| `smith` | Implementiert Produktcode; macht den roten Test des Provers grün, ohne ihn zu berühren | Produktcode unter `src/`, `crates/` und `services/`; nicht für Tests, Dokumentation oder Infrastruktur | `PASS`, `FAIL` oder `BLOCKED` mit Arbeitsverzeichnis, Kommandos und Exit-Status, geänderten Dateien; unter 150 Wörtern |
| `prover` | Schreibt Tests vor der Implementierung und liefert den roten Test mit Fehlernachweis | Tests unter `tests/`; nicht für die Implementierung des getesteten Verhaltens | `PASS`, `FAIL` oder `BLOCKED` mit Arbeitsverzeichnis, Kommandos und Exit-Status, geänderten Dateien; unter 150 Wörtern |
| `warden` | Betriebsfläche: Compose, Container-Konfiguration, Datenbank- und Collector-Setup, Skripte, Hooks und Werkzeug-Installation | Nicht für Produktcode, Tests oder Dokumentation | `PASS`, `FAIL` oder `BLOCKED` mit Arbeitsverzeichnis, Kommandos und Exit-Status, geänderten Dateien; unter 150 Wörtern |
| `fixer` | Begrenzte mehrdateiige oder mechanische Änderungen | Nicht für Untersuchung, Designentscheidungen, kleine klare Fixes oder kontextreiche Schreibaufgaben | — |
| `validator` | Prüft Formatter, Linter und Tests; liefert Befehle, Exit-Codes und Logs. Prüft nicht, ob die Abnahmekriterien erfüllt sind | Test-Gate als erstes Gate | Votum selbst in den Backlog-Task; Antwort an den Orchestrator mit höchstens 150 Wörtern |
| `paladin` | Security-Agent; prüft Security und Review-Befunde mit der Review-Methode | Devil bei fertigen Änderungen und Review-Gate | Voten `pass`, `fail`, `fail-mit-Auflagen`; Votum selbst in den Backlog-Task |
| `skeptic` | Versucht vor der Umsetzung, den Vorschlag gezielt zu brechen | Devil vor der Umsetzung, falls im Host installiert | Votum selbst in den Backlog-Task |
| `judge` (Skill) | Prüft, ob alle Abnahmekriterien erfüllt und alle Nachweise vorhanden sind; prüft nicht die Codequalität | Judge-Gate nach dem Test-Gate | Votum selbst in den Backlog-Task |
| `chronicler` | Aktualisiert `CHANGELOG.md`, `README.md`, `SECURITY.md` und `docs/*.md` | Dokumentations-Gate; Rolle `governance` | Votum selbst in den Backlog-Task |
| `documenter` | Agent der Rolle `governance`; pflegt mit `chronicler` unter anderem `SECURITY.md` | Rolle `governance` | — |
| `fast-generic` | Führt Befehle aus, die der Orchestrator nicht ausführen darf; hat `bash`, aber kein `edit` und kein `write` | Prüfläufe; Statusabfragen sind nicht mehr reserviert an `fast-generic`, der Orchestrator kann sie über `scripts/backlog.sh` ausführen; legt im Haupt-Checkout den täglichen Backlog-Branch an | — |
| `explorer` | Nur lesende Erkundung der Codebasis, parallele Suchen, offizielle Dokumentation, aktuelle APIs und knifflige Bugs | Bekannte Dateien direkt lesen und bereits im Kontext vorhandene Fakten direkt nutzen | — |
| `oracle` | Eskalation für große Architektur, Hochrisiko-Abwägungen, Vereinfachung oder Debugging nach zwei fehlgeschlagenen Fixes | Nicht für routinemäßige Verifikation | — |
| `observer` | Analyse von Bildern, PDFs oder Diagrammen, nicht von reinem Text | Vollständigen Dateipfad und Ziel übergeben; erfordert ein vision-fähiges Modell | — |
| `designer` | Gesamte UI/UX: Layout, Hierarchie, Motion, Styling und responsives Verhalten | Nutzerorientierte Texte separat prüfen, ohne die Visuals zu ändern | — |

Aufgabe und Einsatz dieser fünf stammen aus der Host-Agentenkonfiguration;
ein Rückgabevertrag ist dort nicht beschrieben.

## 5. Wann welcher Agent

Die Gate-Kette lautet **Test → Judge → Devil → Review → Dokumentation →
Merge**. Die Gates laufen nacheinander; Judge läuft erst mit dem Test-Votum
als Eingabe, und der Merge erfolgt erst, wenn alle fünf Voten (Test, Judge,
Devil, Review, Dokumentation) vorliegen und grün sind.

| Gate | Agent | Aufgabe im Gate |
| --- | --- | --- |
| Test | `validator` | Formatter, Linter und Tests prüfen; Befehle, Exit-Codes und Logs liefern |
| Judge | Skill `judge` | Abnahmekriterien und Nachweise prüfen |
| Devil | `skeptic` vor der Umsetzung; `paladin` bei fertigen Änderungen | Vorschlag beziehungsweise fertige Änderung gezielt brechen; ist `skeptic` nicht verfügbar, übernimmt der Orchestrator die Gegenposition und vermerkt das im Votum |
| Review | `paladin` plus Review-Methode aus [docs/templates/review.md](templates/review.md) | Security und Review-Befunde prüfen |
| Dokumentation | `chronicler` | `CHANGELOG.md`, `README.md`, `SECURITY.md` und `docs/*.md` aktualisieren |
| Merge | `orchestrator` | Merged nur, wenn alle Gates grün sind |

Darüber hinaus gelten die Einsatzregeln aus den `description`-Feldern:

- `smith` implementiert Produktcode und macht den roten Test des Provers
  grün, ohne Tests, Dokumentation oder Infrastruktur zu schreiben.
- `prover` schreibt zuerst den roten Test unter `tests/` und liefert ihn mit
  Fehlernachweis, bevor die Implementierung existiert.
- `warden` ist für die Betriebsfläche zuständig, nicht für Produktcode,
  Tests oder Dokumentation.
- `fast-generic` führt aus, was der Orchestrator nicht ausführen darf, und
  kann selbst keine Datei schreiben. Statusabfragen sind nicht mehr
  reserviert an `fast-generic`; der Orchestrator kann sie über
  `scripts/backlog.sh` selbst ausführen.

## 6. Pflege

- Ein Thema pro Datei: Diese Datei bleibt die einzige Agenten-Übersicht;
  Rollen-Tabelle und Grenzen werden hier und nicht in einer zweiten Liste
  gepflegt.
- Ändert sich die Schreibhoheit einer Rolle, wird zuerst die Tabelle in
  Abschnitt 2 angepasst und danach der Hook
  `.githooks/hooks/pre-commit/060-role-write-scope`.
- Neue Dokumente werden in [docs/index.md](index.md) eingetragen und in die
  Anker-Kette aufgenommen.
