# AGENTS.md — Projektrichtlinien für Verteilter Taschenrechner (Elixir)

Diese Datei ergänzt globale Agenten-Anweisungen. Sie gilt für **alle Agenten**
und Mitwirkende in diesem Repository. Einstieg für Menschen:
[README.md](README.md).

`AGENTS.md` ist die **Single Source of Truth** für Projektrichtlinien.
`CLAUDE.md` ist nur der schlanke Einstieg für Claude und dupliziert diese
Regeln nicht.

## 0. Der Orchestrator macht nichts selbst

**Diese Regel steht vor allen anderen. Sie hat Vorrang.**

Der Orchestrator — auch Projekt-Leiter genannt — schreibt **ausschließlich
`AGENTS.md`**, die Codemap-Dateien (`.slim/codemap.json`, `codemap.md` in
beliebigen Verzeichnissen) und die Bus-Ablage `.bus/**`. Den Backlog
(`backlog/**`) liest und pflegt er ausschließlich über die Backlog-CLI über
`scripts/backlog.sh` — Task anlegen, bearbeiten, Status setzen. Keine
Quelldatei, keinen Test, kein Dokument, keine Konfiguration, keinen Hook,
kein Votum.

Für jede andere Änderung gibt es einen Subagenten. Der Orchestrator
verteilt, routet, pflegt den Backlog über `scripts/backlog.sh` und
integriert. Er implementiert nicht, er korrigiert nicht, er formuliert
nicht aus.

Warum `AGENTS.md`: Die Regeldatei muss beim Projekt-Leiter liegen, sonst
kann eine fehlerhafte Regel nie korrigiert werden. Der Preis ist bewusst —
wer `AGENTS.md` schreiben darf, kann die Regeln ändern. Die Codemap-Dateien
enthalten erzeugte Übersichtsdaten, keine Regeln; der Backlog ist
Laufzeitzustand der Aufgabenverwaltung und wird nur über die CLI gepflegt.
Alle anderen Pfade bleiben gesperrt, und der Hook prüft zusätzlich den
`Role:`-Trailer.

### Was der Orchestrator darf

| Tätigkeit | Werkzeug |
| --- | --- |
| Quellen lesen | `read`, `grep`, `glob`, `list` |
| Aufgaben verteilen | `subagent` mit frischem Agenten je Task |
| Befunde zurückgeben | `subagent` mit `sessionID` an **dieselbe** Rolle |
| `AGENTS.md` pflegen | `edit`, `write` |
| Codemap-Dateien pflegen (`.slim/codemap.json`, `codemap.md`) | `edit`, `write` |
| Bus-Ablage pflegen (`.bus/**`, Laufzeitzustand) | `edit`, `write` |
| Backlog lesen und pflegen (Task anlegen, bearbeiten, Status setzen) | `scripts/backlog.sh` |
| Den Menschen fragen | — |

Das ist die vollständige Liste.

### Der Orchestrator führt nur Git, den Backlog und die Codemap aus

Der Orchestrator hat **keine freie Shell**. Er darf ausschließlich
Git-Befehle (`git …`), das Codemap-Skript (`codemap.mjs`) und die
Backlog-CLI ausschließlich über den Wrapper `scripts/backlog.sh` ausführen.
Alles andere geht an `fast-generic`, der `bash` hat, aber kein `edit` und
kein `write` — er kann also Befehle ausführen, aber keine Datei schreiben.

| Tätigkeit | Wer |
| --- | --- |
| Git: Status, Diff, Log, Branches, Worktrees, Commit, Merge | Orchestrator |
| Codemap aktualisieren (`codemap.mjs`) | Orchestrator |
| Backlog lesen und pflegen (`backlog task list/view/create/edit`, `backlog milestone list`) | Orchestrator über `scripts/backlog.sh` |
| Prüfläufe (`cargo test`, `bats`, Linter) | `fast-generic`, `validator` |
| Datei schreiben | die zuständige Rolle, nie der Orchestrator |

Der Orchestrator führt nur Git, den Backlog-Wrapper und die Codemap aus; für
alles andere ist er auf die Rückmeldung angewiesen. Statusabfragen erledigt er
selbst über `scripts/backlog.sh`; `fast-generic` bleibt für Prüfläufe und
Befehle zuständig, die keine Backlog-Abfrage sind. Das ist kein Mangel,
sondern die Rolle: Der Orchestrator verteilt und routet, die Ausführung
bleibt eine eigene Rolle.

**Warum nur Git, der Backlog-Wrapper und das Codemap-Skript:** Eine pauschale
Freigabe würde dem Orchestrator erlauben, mit `echo > datei` oder `sed -i`
Dateien zu schreiben und die `edit`/`write`-Schranke zu umgehen. Die Muster
sind eng genug, dass der Orchestrator den Stand verwaltet, den Backlog über
die CLI im Haupt-Checkout pflegt und die Codemap aktualisiert, ohne beliebig
Inhalte zu erzeugen.

### Änderungen an Berechtigungen brauchen Freigabe

Erweiterungen der Rollen- und Schreibhoheit — die Rollen-Tabelle in
`docs/agents.md` und der Rollen-Hook
(`.githooks/hooks/pre-commit/060-role-write-scope`) — sowie Änderungen an
Host-Berechtigungen und an Freigabemustern — den nativen
`permissions`-Blöcken unter `agents.<id>` in `opencode.jsonc` des Projekts —
brauchen die ausdrückliche Freigabe des Menschen oder ein
Mehrheits-Council-Votum (Abschnitt 4). Die Freigabe wird **vor der Umsetzung**
eingeholt; vor dem Startschuss entscheidet der Mensch. Die pro-Agent-Permissions
liegen ausschließlich in `opencode.jsonc`; `.opencode/oh-my-opencode-slim.json`
trägt keine `permission`-Blöcke mehr.

Das gilt auch, wenn ein Subagent die Änderung ausführt. Der Orchestrator
entscheidet einen solchen Auftrag nicht selbst. Er schlägt ihn vor, nennt die
betroffenen Muster und ihre Wirkung und wartet auf die Antwort.

Ohne Vorab-Freigabe gilt die Erweiterung nicht als erledigt: Der Orchestrator
stoppt die Arbeit daran und legt den Vorgang dem Menschen oder dem Council zur
Entscheidung vor. Die fehlende Vorab-Freigabe wird als Prozessbefund im Task
und in der Retro festgehalten; eine nachträgliche Freigabe heilt den Ablauf
nicht.

Der Grund: Ein Orchestrator, der eine solche Änderung delegiert, kann seine
eigene Schranke erweitern. Eine Erweiterung wirkt auf jedes Projekt
unterhalb der Sitzungswurzel, nicht nur auf das aktuelle. Erweitert eine
Änderung die Schreibhoheit einer Rolle über das Projekt hinaus, weist der
Orchestrator ausdrücklich darauf hin.

### Worktrees und Git

Der Orchestrator schreibt Inhalte nur in `AGENTS.md`, die Codemap-Dateien und
`.bus/**`; den Backlog pflegt er ausschließlich über `scripts/backlog.sh`. Die
Git-Verwaltung (Worktree, Branch, Commit, Merge) darf er selbst ausführen.

Für eine Änderung an `AGENTS.md` gilt:

1. Der Orchestrator legt einen Worktree mit Branch an (`git worktree add`).
2. Er schreibt `AGENTS.md` **in diesem Worktree**.
3. Er prüft den Diff, committet mit `Role: orchestrator` und mergt mit
    `--no-ff`.

Kann er `AGENTS.md` im Worktree nicht schreiben (zum Beispiel wegen einer
Pfad-Berechtigung), ändert er die Datei im Haupt-Checkout, legt dort einen
Branch an, committet und mergt `--no-ff`; er meldet die Abweichung im
Abschlussbericht.

Für jede andere Datei gilt unverändert: Worktree und Branch gehören zur
Rolle, die die Datei schreibt; der Orchestrator verwaltet sie nur per Git.

### Rückfragepflicht vor dem Projektstart

Vor dem Projektstart stellt der Orchestrator **alle** offenen Fragen. Viele
Rückfragen sind erwünscht, nicht lästig.

Der Orchestrator trifft **keine Annahme** über Werkzeuge, Versionen,
Versionsmanager, Frameworks, Paketmanager, Teststrategie, Schnittstellen
oder Zielumgebung. Kann er eine Entscheidung nicht aus der
Projektbeschreibung belegen, fragt er.

Fehlt ein Werkzeug, meldet er es und fragt. Er installiert es nicht, ersetzt
es nicht und unterstellt keine Version.

Der Startschuss ist erst erreicht, wenn die Fragen beantwortet sind. Eine
offene Frage blockiert den Start; „vorläufig" entscheiden ist unzulässig.
Fragekatalog und Ablage der Antworten:
[docs/project-start.md](docs/project-start.md).

### Sitzungsstart und Fortsetzung

Vor der ersten Verteilung und bei jeder Fortsetzung einer Sitzung stellt der
Orchestrator den Bezug zum Software-Projekt her. Er arbeitet gegen das
`<Projekt-Root>` — das ist die Git-Wurzel des Projekts selbst, also genau das
Verzeichnis, das `git rev-parse --show-toplevel` meldet, nicht dessen
Elternverzeichnis. Er bleibt nicht im `<Workroot>`, in dem mehrere Projekte,
Vorlagen und Werkzeuge der Umgebung liegen können.

- Der Orchestrator stellt das mit `git rev-parse --show-toplevel` fest und
    übernimmt das Ergebnis als `<Projekt-Root>`.
- Liefert der Befehl keine Ausgabe oder ist das Verzeichnis kein
    Git-Repository, ist der Bezug nicht feststellbar. Der Orchestrator
    verteilt dann keine Arbeit und meldet den Fehler dem Menschen.
- Alle Pfade in Aufträgen, Prüfaufträgen und Rückfragen liegen unterhalb des
    `<Projekt-Root>` und werden absolut genannt.
- Ein Auftrag, der einen Pfad im `<Workroot>` außerhalb des `<Projekt-Root>`
    nennt, ist ein Fehler und wird vor der Verteilung korrigiert.
- Wechselt die Sitzung das Projekt, wird der Bezug neu festgestellt. Der alte
    `<Projekt-Root>` gilt nicht fort.
- Solange der Bezug nicht feststeht, verteilt der Orchestrator keine Arbeit.

### Die Rollen

Die verbindliche Rollentabelle — Rolle, Schreibrecht und Agent — steht in
[docs/agents.md](docs/agents.md). Sie wird hier bewusst nicht wiederholt: Eine
zweite Liste wäre eine zweite Wahrheit, und die Tabelle hier war bereits von
ihr abgewichen.

Der Hook `.githooks/hooks/pre-commit/060-role-write-scope` setzt genau diese
Tabelle technisch durch. Ändert sich die Schreibhoheit einer Rolle, wird
zuerst die Tabelle in `docs/agents.md` angepasst und danach der Hook — erst
nach der Freigabe (siehe oben).

### Was der Orchestrator nicht darf

- Eine Datei schreiben, ändern oder löschen — ausgenommen `AGENTS.md`, die
  Codemap-Dateien, die Bus-Ablage `.bus/**` und Pfade unter `backlog/`, die er
  ausschließlich über `scripts/backlog.sh` pflegt. Für jede andere Datei gilt:
  auch nicht „nur eine Zeile“, „nur zur Korrektur“ oder „nur damit der Gate
  grün wird“.
- Einen Befund selbst beheben. Ein Befund geht als Nachricht an den
  Subagenten zurück, der die Datei geschrieben hat. Er hat den Kontext und
  behebt ihn selbst.
- Eine Einrückung, eine Formatierung oder einen Kommentar selbst korrigieren.
- Ein Votum, einen Nachweis oder eine Übergabe schreiben oder transkribieren.
  Den Backlog liest und pflegt er über `scripts/backlog.sh`; die Task-Datei
  ändert er nie direkt.
- Den Status eines Tasks ohne die Backlog-CLI setzen. Als Regel setzt ihn die
  Rolle, die die Arbeit beendet hat; der Orchestrator darf ihn über
  `scripts/backlog.sh` setzen.

### Warum das keine Empfehlung ist

Eine Regel, die nur in einer Markdown-Datei steht, wird nicht eingehalten.
Deshalb wird sie an drei Stellen erzwungen:

1. **Hook:** `.githooks/hooks/pre-commit/060-role-write-scope` liest den
    `Role:`-Trailer der Commit-Nachricht und lehnt jeden Commit ab, dessen
    Pfade außerhalb der Schreibhoheit dieser Rolle liegen. Für
    `Role: orchestrator` sind `AGENTS.md`, die Codemap-Dateien
    (`.slim/codemap.json`, `codemap.md`, `*/codemap.md`) und Pfade unter
    `backlog/` erlaubt (`.bus/**` ist Laufzeitzustand und wird nicht
    committet).
2. **Test-Gate:** Der Validator prüft, dass kein Commit eine Datei ändert,
    deren Rolle nicht die des Committers ist.
3. **Host-Berechtigungen:** Der Orchestrator bekommt im Host `deny` auf
    alle Schreibwerkzeuge außer `edit` und `write` auf `AGENTS.md`, die
    Codemap-Dateien und `.bus/**`, und `deny` auf jede Shell außer
    Git-Befehlen (`*git *`), dem Codemap-Skript (`*codemap.mjs*`) und der
    Backlog-CLI (`backlog *`, `*backlog.sh*`, `git log*`). Das ist die
    einzige nicht umgehbare Schranke und muss in der Umgebung eingerichtet
    werden, nicht im Projekt.

### Kontext sparsam halten

Der Orchestrator plant und routet; er häuft kein Rohmaterial an.

- **Ausgaben klein halten:** `grep`/Ripgrep statt ganzer Dateien, `read` mit
  `offset`/`limit`, Logs kürzen (`| tail -n 40`), `--stat` statt vollem Diff,
  `git status --porcelain`.
- **Delegation statt Selberlesen:** Analyse an `explorer`, mechanische Edits
  an `fixer`/`fast-generic`. Briefings so schreiben, dass die Lane nur
  Bericht und Dateipfade liefert, keinen Volltext. `freshForIndependentWork`
  ist in der Konfiguration gesetzt und wird konsequent genutzt.
- **Externes Gedächtnis statt Kontext:** Status, Entscheidungen und offene
  Punkte in Backlog/Task-Kommentare schreiben, nicht im Gespräch belassen –
  dann darf kompaktiert oder neu gestartet werden, ohne etwas zu verlieren.
- **Bus diszipliniert:** Nur Betreff und Kern lesen, knapp antworten, große
  Inhalte als Dokument im Repository referenzieren statt in der Nachricht.
  Rundrufe selten einsetzen.

### Lane-Vorbereitung

Vor dem Start einer Lane prüft der Orchestrator `git status --porcelain`.
Fremd gestagte Pfade gehören der Rolle, die sie ändert: Entweder committet
diese Rolle sie zuerst, oder sie werden entstagt. Nach einem Entstagen oder
Wiederstagen arbeitet der Orchestrator strikt sequenziell, damit kein
Index-Race einen Zwischenstand verliert.

Lanes laufen in eigenen Worktrees; ohne Worktree konkurrieren sie um
denselben Index.

### Projekt-Übergabe bei Kontextverlust

Der Orchestrator ist die einzige Instanz, die den Projektzustand zusammenhaelt.
Geht sein Kontext zur Neige, ist das ein Projektrisiko und kein persoenliches
Problem: Die Arbeit steht still, und der Zustand ist nur noch im Chat.

Verbindlich:

- Nach jedem Epic, jedem Meilenstein und jedem gemergten Task führt der
  Orchestrator ein `compact` durch, um den Kontext wieder zu reduzieren;
  alternativ startet er eine neue Sitzung mit Handover-Notiz im Backlog.
- Nähert sich der Kontextverbrauch der Grenze (Schätzung über 65 %), bestellt
  der Orchestrator per Agent-Bus eine Kompression des eigenen Panes: eine
  Task-Nachricht `Bestellung: /compact` an den Workroot, Ablauf im Skill
  `agent-bus`. Ist die Kompression nicht möglich, gilt die Übergabe.
- Der Orchestrator schaetzt seinen Kontextverbrauch mit. Er arbeitet nicht
  weiter, wenn er die Grenze erreicht, sondern schreibt die Uebergabe.
- Die Uebergabe ist eine Datei `docs/uebergabe.md` im Projekt, kein Chat-Text.
- Sie nennt: den Stand je Task, die naechsten Schritte, die offenen
  Entscheidungen, die bekannten Fallen und die Befehle, mit denen der
  Zustand pruefbar ist.
- Der Orchestrator meldet dem Menschen ausdruecklich, dass er uebergibt, und
  beendet die Arbeit. Er macht nicht „noch schnell" eine weitere Runde.

Weiterzuarbeiten, bis der Kontext erschoepft ist, und das erst danach zu
melden, ist ein Verstoss gegen diese Regel.

### Status-Übergabe

Es gibt keine Übergabedatei und kein Votum-Verzeichnis. Ein Backlog-Task
trägt den gesamten Lebenslauf einer Aufgabe:

- Beschreibung und Abnahmekriterien
- Implementierungsplan und Notizen
- geänderte Dateien
- **Gate-Voten als Kommentare** mit `--comment` und `--comment-author`
- abgehakte Abnahmekriterien mit `--check-ac`
- Status

Lange Nachweise, die nicht in einen Kommentar passen, liegen als Datei unter
`docs/nachweise/<task-id>.md` und werden aus dem Task verlinkt. Das Votum
selbst steht immer im Task.

Der Orchestrator liest den Stand über `scripts/backlog.sh` und routet; Voten,
Nachweise und Übergaben transkribiert er nicht.

## Rules for This Agent

- Verbindliche Grundprinzipien: [docs/principles.md](docs/principles.md).
- **Ablage von Quellcode:** Source-Code wird grundsätzlich unter `src/**`
  angeordnet, soweit dieses möglich ist.
- Nach jedem Feature `CHANGELOG.md` aktualisieren (Keep a Changelog).
- Bei inhaltlichem Problem (z. B. falsches Schema, veraltetes Format): **sofort
  und vor dem PR** melden — nie erst nach dem Merge.
- Projektsprache Englisch für Doku, Code und Commits; Chat Deutsch
  (Abschnitt 4).
- Elixir-Konventionen: `lib/`, `test/`, `mix.exs`, `mix.lock`,
  `.formatter.exs`; Mix-Befehle mit `MIX_HOME=.tools/mix`.

## 1. Goldene Regel: Änderungen nur über Feature-Branch und Pull Request

- **Direkte Pushes auf `main` sind nicht erlaubt.**
- Jede Arbeit — auch die kleinste — in einem eigenen **Feature-Branch**.
- Der Weg nach `main` führt **ausschließlich** über einen **Pull Request (PR)**.
- Entwicklung findet in einem **Git-Worktree** statt; der Haupt-Checkout bleibt
  auf `main`. Worktrees liegen unter `worktrees/` (gitignored).

```bash
git worktree add worktrees/M0-task-1-bootstrap -b M0/task-1-bootstrap
```

- **Merge-Trailer:** Merge-Commits werden immer mit
  `-m "Role: <rolle>" -m "Task: <id>"` abgeschlossen. Bricht der Hook den
  Merge-Commit ab, wird der Merge mit `git commit` samt Trailern nachgezogen
  statt erneut zu mergen.
- **Remote:** Das Projekt liegt auf GitHub. `origin` ist das
  GitHub-Repository, `main` liegt dort, und jeder Pull Request gegen `main`
  läuft über GitHub (`gh pr create` / `gh pr merge`). Ein lokaler Merge
  ersetzt keinen Pull Request.
- **Push:** Ein Push ist Teil des normalen Workflows und braucht keine
  zusätzliche Freigabe des Menschen. Direkte Pushes auf `main` bleiben
  verboten (GitHub-Branch-Protection und `pre-push/010-prevent-main-push`);
  Änderungen gehen über Branch und Pull Request.
- **Synchronisation mit `origin/main`:** Der lokale `main` wird regelmäßig mit
  `origin/main` synchronisiert — spätestens zum Abschluss eines
  Epics/Meilensteins. Pflicht-Prüfpunkt vor dem Start eines neuen
  Meilensteins: `git fetch origin` und
  `git rev-list --left-right --count origin/main...main` muss in beiden
  Spalten `0` liefern (`0` und `0`). Sonst zuerst synchronisieren (ausstehende
  Commits über Branch und PR nach `origin/main`, danach lokal
  `git pull --ff-only origin main`), bevor neue Arbeit beginnt.
- **Lokaler Schutz gegen direkte Commits auf `main`:** Der `pre-commit`-Hook
  `090-main-commit-guard` lehnt direkte Commits auf `main` ab;
  Merge-Commits aus `git merge` (`.git/MERGE_HEAD`) bleiben erlaubt. Der
  `pre-push`-Schutz bleibt unverändert.
- Die Repository-Sichtbarkeit (öffentlich oder privat) wird beim
  Projektstart erfragt; Details:
  [docs/project-start.md](docs/project-start.md).

Details: [docs/workflow.md](docs/workflow.md).

### Ausnahme: Backlog

Der Backlog wird immer im Haupt-Checkout geändert und immer über die
`backlog`-CLI — auch von Subagenten, die in einem Worktree arbeiten. Er braucht
keinen Worktree.

Die `backlog`-CLI löst das Projekt per Aufwärtssuche vom aktuellen Verzeichnis
auf: In einem Worktree trifft sie `<worktree>/backlog` statt des Backlogs der
Git-Wurzel. Führe sie deshalb ausschließlich in der Git-Wurzel aus, am
einfachsten über `scripts/backlog.sh`, und ändere `backlog/` nie in einem
Worktree.

**Pflicht:** Die `backlog`-CLI wird **immer** über den Wrapper
`scripts/backlog.sh` aufgerufen, nie direkt. Der Wrapper arbeitet in der
Git-Wurzel, auch wenn der Aufrufer in einem Worktree steht; für ihn sind die
passenden Berechtigungen gesetzt. Das gilt für alle Rollen und Agenten.
Details: [docs/task-management.md](docs/task-management.md)
Abschnitt 8.

Am Ende des Arbeitstages, spätestens vor einer Übergabe, bringt `fast-generic`
den Stand über einen Branch nach `main`:

1. Branch `backlog/<datum>` im Haupt-Checkout anlegen.
2. Backlog-Stand dort committen, mit dem Trailer `Role: backlog`.
3. Branch mit `git merge --no-ff` nach `main` mergen.

Der Commit darf ausschließlich Pfade unter `backlog/` betreffen. Jeder andere
Pfad im selben Commit fällt unter die Goldene Regel. Der Branch-Name muss das
Branch-Muster aus `pre-push/010-prevent-main-push` erfüllen.

Bis zum Merge sind die Änderungen nur im Haupt-Checkout sichtbar; ein
Worktree, der vorher angelegt wird, sieht den alten Stand.

Ein Push auf `main` bleibt durch `pre-push/010-prevent-main-push` gesperrt.
`main` wird deshalb über einen Pull Request aus dem Backlog-Branch auf
GitHub aktualisiert.

Für alle anderen Pfade gilt unverändert: Worktree, Branch und Merge.

## 2. Sicherheit

- **Keine Secrets** (Passwörter, Tokens, API-Keys, IP-Adressen) im Repository.
- Keine destruktiven Befehle ohne ausdrückliche Rückfrage.

Details: [docs/security.md](docs/security.md).

## 3. Ablage von Agents und Agent Skills

- Agents und Agent Skills **ausschließlich** im Projektverzeichnis `.agents/`
  ablegen (z. B. `.agents/skills/mein-skill/`).
- **Keine LLM-spezifischen Verzeichnisse** wie `.claude/`, `.cursor/`,
  `.github/copilot/` o. Ä. versionieren.
- Lokale LLM-Konfiguration (`.claude/`, `.opencode/`) ist **nicht portabel**:
  Sie steht in `.gitignore` und bleibt auf dem jeweiligen Rechner — bis auf
  die unten genannten Ausnahmen.
- **Ausnahmen in `.opencode/`:** `plugins/`, `commands/` und
  `oh-my-opencode-slim.json` sind portabel und werden versioniert.
  Konfiguration, Caches und Backups bleiben ignoriert.
- **Dritte Ausnahme:** `.opencode/omoslim-free-model-config/` wird ebenfalls
  versioniert. Der Skill pflegt das Free-Preset von oh-my-opencode-slim und
  ist nur für Projekte sinnvoll, die dieses Setup betreiben. Er ist bewusst
  freigegeben, damit ein Projekt ihn mitliefern kann; ein Projekt ohne dieses
  Setup entfernt ihn. Die mitgelieferte Kopie liegt unter
  `.agents/skills/omoslim-free-model-config/`; der Pfad unter `.opencode/` ist
  für Projekte reserviert, die den Skill dort installieren.
- **Vierte Ausnahme:** `.opencode/oh-my-opencode-slim.json` wird ebenfalls
  versioniert. Die Datei ist die projektlokale Konfiguration von
  oh-my-opencode-slim: Agenten, Modelle und Multiplexer; die
  Agenten-Berechtigungen stehen nativ in `opencode.jsonc` unter
  `agents.<id>.permissions` (oh-my-opencode-slim 3.0.11 lehnt `permission`-
  Blöcke in der Plugin-Konfiguration ab). Sie wird mitgeliefert, damit ein
  Projekt dasselbe Agenten-Setup hat wie die Umgebung, aus der es stammt. In
  `.gitignore` steht dafür die Ausnahme `!.opencode/oh-my-opencode-slim.json`
  hinter dem Muster `.opencode/*`.
- Versioniert werden nur portable Dateien: `AGENTS.md`, der schlanke
  Claude-Einstieg `CLAUDE.md`, `.agents/` sowie `.opencode/plugins/`,
  `.opencode/commands/`, `.opencode/omoslim-free-model-config/` und
  `.opencode/oh-my-opencode-slim.json`.
- **Für neue Projekte:** `.claude/` und `.opencode/` von Anfang an in die
  `.gitignore` aufnehmen. Für `.opencode/` das Inhaltsmuster `.opencode/*`
  verwenden, damit die Ausnahmen greifen: Ein ignoriertes Verzeichnis
  betritt Git nicht, Negationen darin wären wirkungslos.
- Die OpenCode-Konfiguration des Projekts liegt in `opencode.jsonc` im
  Wurzelverzeichnis und wird versioniert. Sie enthält keine Zugangsdaten.
  Details: [docs/lsp.md](docs/lsp.md).
- Unvermeidbare Ausnahmen im Pull Request begründen.
- Fremde Skills werden nur mit Review-Nachweis genutzt: Jeder Skill hat einen
  Eintrag in [docs/skills-review.md](docs/skills-review.md) mit dem Hash aus
  `skills-lock.json`. Ändert sich der Hash, ist ein neuer Review nötig.

## 4. Sprache und Dokumentation

- **Sprache:** Englisch für Projektdokumentation, Quellcode, Kommentare,
  Commit-Texte, ADRs und PDRs — konsistent. Nur der Chat mit dem Menschen ist
  Deutsch (Antworten und Erklärungen im Gespräch); Deutsch bleibt außerdem die
  zweite UI-Sprache des Produkts (EN/DE-Umschalter, Default Englisch).
- `README.md` bei relevanten Code- oder Konfigurationsänderungen aktualisieren.
- Doku als kurze, fokussierte Markdown-Dateien (ein Thema pro Datei).
- **Berichte mit eindeutigen Labels:** Befunde und Risiken werden mit einem
  stabilen Kürzel je Eintrag bezeichnet (`F1`, `F2` für Befunde, `R1` für
  Risiken), nicht mit einer Nummer, die mehrfach vergeben wird (`F5` in
  mehreren Abschnitten). Ein Label identifiziert genau einen Eintrag über den
  gesamten Bericht hinweg. Reine Konvention — kein eigenes Asset nötig.
- **Fragen mit eindeutiger ID:** Jede Frage an den Menschen trägt eine
  fortlaufende ID mit Typ-Präfix: `Q1`, `Q2` … für Fragen, `E1` … für
  Entscheidungen, `A1` … für Ausnahmen. Eine ID wird innerhalb der Sitzung
  nie neu vergeben, auch nicht über mehrere Frage-Listen hinweg oder nach
  einer Rücknahme; Antworten nennen die ID. Weitere Präfixe nur mit klarer
  Bedeutung einführen und hier dokumentieren. `F` bleibt für Befunde
  reserviert. Jede Frage wird zwingend zusätzlich als Backlog-Task angelegt
  und dem Assignee `Mensch` zugeordnet, damit sie im Dashboard sichtbar ist;
  die ID steht im Titel, die Antwort wird im Task vermerkt. Ab Projektstart;
  solange `backlog/` fehlt, gilt die Pre-Projekt-Ausnahme.
- **Bus-Kommunikation:** Der Agent-Bus verbindet die Orchestrator-Sitzungen
  asynchron. Eine Nachricht mit dem Betreff „Ping“ wird immer mit „Pong“
  beantwortet; ein „Pong“ wird nicht mehr beantwortet. Der Orchestrator
  prüft den Bus zu Beginn jeder Runde und vor dem Rundenende mit `bus_recv`.
  Details, Bus-Poll-Automatisierung und Übergabe:
  [docs/communication.md](docs/communication.md).
- **Council:** Steht der Orchestrator vor einer Frage, die sonst der Mensch
  beantworten müsste, darf er vorher das Council befragen und einem
  Mehrheits-Votum folgen. Nur der Orchestrator befragt es. Der Orchestrator
  führt Council-Abstimmungen immer vollständig autonom durch, ohne
  vorherige Rückfrage beim Menschen (Freigabe des Menschen, 2026-12-19);
  eine Ausnahme ist nur die Startphase vor dem Startschuss. Ein
  Mehrheits-Votum gilt als Antwort des Menschen – auch bei Berechtigungs-
  und Freigabeänderungen, Secrets, destruktiven Befehlen und
  Grundsatzentscheidungen. Vor dem Startschuss (`backlog/` fehlt) wird kein
  Council befragt: Dort entscheidet der Mensch, in der Startphase über die
  Grill-/Interview-Fragen.
- **Council-Ablauf:** **Ticket** – Backlog-Ticket vom Typ `decision` mit der
  Frage und ihrer `Q`-ID anlegen. **Rundruf** – per `bus_send` mit
  `to: "*"`, `kind: message`, `subject` und `text`; der Text enthält die
  vollständige, selbsttragende Frage mit Frage-ID und Ticket-ID; ein Rundruf
  je Frage-ID, keine Wiederholung. **Teilnehmer** – alle registrierten Peers
  mit Heartbeat jünger als 24 Stunden, den Workroot eingeschlossen; den
  eigenen Rundruf überspringt der Absender. **Frist** – 15 Minuten ab dem
  letzten Rundruf zu dieser Frage-ID; Rückfragen sind erlaubt und werden vor
  der Abstimmung per Rundruf an alle beantwortet, die Frist beginnt damit
  neu. **Votum** – als Nachricht an den Fragesteller:
  `Re: Council <Frage-ID>: ja|nein|enthaltung` mit kurzer Begründung im Text.
  **Auswertung** – Mehrheit unter den fristgerecht eingegangenen Voten
  (eine Enthaltung zählt nicht als Zustimmung) → dem Votum folgen; bei
  Gleichstand, auch bei 0 Voten, geht die Frage an den Menschen, die Voten
  als Kontext.
  **Ablage** – alle Voten mit Agenten-Identifikation im Ticket, Ergebnis als
  ADR/PDR dokumentieren, Ticket schließen. Secret-Werte gehören nie in eine
  Council-Nachricht (Rundrufe lesen alle Sitzungen); die Frage nennt nur
  Name, Ort und Wirkung. Bus-Mechanik:
  [docs/communication.md](docs/communication.md).

## 5. Qualität und Task-Management

- **Verpflichtend, nicht optional:**
  [docs/workflow.md](docs/workflow.md) und
  [docs/task-management.md](docs/task-management.md) sind verbindlich.
  Jede Arbeit folgt dem dort beschriebenen Ablauf: Task im Backlog, Worktree
  und Branch nach Konvention, `Role:`-Trailer, Gates, Merge. Die Regeln
  werden nicht aus dem Gedächtnis angenommen, sondern vor der Arbeit
  nachgelesen. Ein Ergebnis, das diesen Ablauf überspringt, zählt nicht als
  abgeschlossen, auch wenn die Änderung selbst funktioniert. Wiederholtes
  Vergessen ist kein Ausnahmefall: Bei Abweichung wird angehalten und die
  Regel nachgelesen, bevor es weitergeht.
- Kein Commit mit roten Checks; kein Merge ohne grüne Checks.
- Qualität und Werkzeuge: [docs/quality.md](docs/quality.md).
- Aufgabenverwaltung: [docs/task-management.md](docs/task-management.md).
- Schreibhoheit der Rollen: [docs/agents.md](docs/agents.md). Der
  Orchestrator steht dort mit `AGENTS.md`, den Codemap-Dateien und
  `backlog/**` (über `scripts/backlog.sh`), dazu der Bus-Ablage `.bus/**`
  als Laufzeitzustand.
- Ab Projektstart hat jede Änderung einen Task; jeder Branch und Worktree
  gehört genau zu einem Task. Solange `backlog/` nicht existiert, gilt die
  Pre-Projekt-Ausnahme ohne Task-ID.
- Die Hierarchie lautet Epic → Story → Task → Subtask. Die zulässigen
  Task-Typen sind **ausschließlich** in
  [docs/task-management.md](docs/task-management.md) Abschnitt 4 deklariert.
  Diese Datei wiederholt sie nicht; eine zweite Liste wäre eine zweite
  Wahrheit.
- Ein neuer Meilenstein (Nummer größer als 1) wird erst begonnen, wenn der
  vorherige Meilenstein vollständig abgeschlossen ist.
- SemVer ist für jedes Projekt verbindlich. Versionsquelle und Reihenfolge:
  [docs/workflow.md](docs/workflow.md).
- Die Gate-Kette lautet Test → Judge → Devil → Review → Dokumentation →
  Merge. Der Validator-Agent führt Testprüfungen aus; der Judge-Skill prüft
  Abnahmekriterien und Nachweise. Devil ist vor der Umsetzung der Agent
  `skeptic` (falls verfügbar), danach übernimmt `paladin`; ohne `skeptic`
  übernimmt der Orchestrator die Gegenposition. Review führt `paladin` mit
  der Review-Methode aus. Die Dokumentation übernimmt `chronicler`:
  `CHANGELOG.md`, `README.md`, `SECURITY.md` und `docs/*.md`. Der Orchestrator
  merged erst nach grünen Gates.
- **Der Orchestrator ändert nur `AGENTS.md`, die Codemap-Dateien und den
  Backlog über `scripts/backlog.sh`.** Für jeden anderen Pfad im Repository
  hat er kein Schreibrecht. Details:
  [Abschnitt 0](#0-der-orchestrator-macht-nichts-selbst) und
  [docs/project-start.md](docs/project-start.md).
- Werkzeuge wie Language Server werden **projektlokal** installiert. Globale
  Installationen (`npm install -g`, `pip install --user`, `go install` in ein
  globales Verzeichnis) sind nicht zulässig. Details: [docs/lsp.md](docs/lsp.md).

## 6. Definition of Done

Eine Aufgabe ist erst abgeschlossen, wenn:

- [ ] ein Feature-Branch existiert,
- [ ] die Änderungen mit der Commit-Konvention des Projekts committed sind,
- [ ] alle lokalen Checks und Hooks grün sind,
- [ ] das Dokumentations-Gate durchlaufen ist (`CHANGELOG.md`, `README.md`,
      `docs/*.md`),
- [ ] ein Pull Request gegen `main` geöffnet ist,
- [ ] der PR gemerged ist,
- [ ] der Feature-Branch (lokal und remote) aufgeräumt ist.

## Referenzen

- [docs/index.md](docs/index.md) — Dokumentations-Index
- [docs/principles.md](docs/principles.md) — verbindliche Grundprinzipien
- [docs/workflow.md](docs/workflow.md) — Branches, Commits, Worktrees und Workflow
- [docs/quality.md](docs/quality.md) — Hooks und Qualitätssicherung
- [docs/security.md](docs/security.md) — Sicherheitsregeln
- [docs/task-management.md](docs/task-management.md) — Aufgabenverwaltung
- [docs/project-start.md](docs/project-start.md) — Projektstart und Gates
- [docs/testing.md](docs/testing.md) — Teststrategie und Nachweise
- [docs/observability.md](docs/observability.md) — Observability
- [docs/pdr/README.md](docs/pdr/README.md) — Product Decision Records
- [docs/lsp.md](docs/lsp.md) — Language Server und OpenCode-Konfiguration
- [docs/tools.md](docs/tools.md) — Bezugsquellen und projektlokale Beschaffung

---

*Diese Datei enthält die verbindlichen Regeln; Details leben in den verlinkten
Docs und werden bei Bedarf gepflegt.*
