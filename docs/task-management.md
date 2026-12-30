# Task-Management

[README](../README.md) → [docs/index.md](index.md) → **task-management.md**

Aufgabenverwaltung mit backlog.md. Das Backlog ist in diesem Repository
initialisiert (`backlog/`); eine Neuanlage in anderen Projekten erfolgt mit
`backlog init`. Die CLI wird hier immer über `scripts/backlog.sh` aufgerufen,
damit sie auch aus einem Worktree im Haupt-Checkout arbeitet.
Rückverweis: [AGENTS.md](../AGENTS.md)

## 1. Tool

- Task-Management über **backlog.md** (CLI `backlog`).
- Passender Agent-Skill: **`project-manager-backlog`**.
- Tasks liegen unter `backlog/tasks/`.
- In diesem Projekt läuft jeder CLI-Aufruf über `scripts/backlog.sh`; die
  Beispiele unten zeigen die Argumente der CLI.

## 2. Befehle

```bash
# Backlog initialisieren (einmalig)
# --agent-instructions none verhindert, dass backlog eine eigene AGENTS.md
# schreibt und die Projektregeln überschreibt.
backlog init "{{projekt-name}}" --agent-instructions none

# Aufgaben auflisten
backlog task list --plain

# Neue Aufgabe anlegen: je Kriterium ein --ac, keine Kommas im Text.
# Die Ebene steht im Titel, nicht im Typ; siehe Abschnitt 4.
backlog task create "[epic] {{epic-titel}}" \
  --type task \
  --ref docs/SPECS.md#4-funktionale-anforderungen \
  --ac "{{epic-abnahmekriterium}}"

backlog task create "[story] {{story-titel}}" \
  --type task \
  --parent {{epic-task-id}} \
  --ref docs/SPECS.md#4-funktionale-anforderungen \
  --ac "{{story-abnahmekriterium}}"

backlog task create "{{task-titel}}" \
  --type feature \
  --parent {{parent-task-id}} \
  --dep {{dependency-task-id}} \
  --ref docs/SPECS.md#4-funktionale-anforderungen \
  --doc docs/architecture.md \
  --ac "{{abnahmekriterium-1}}" \
  --ac "{{abnahmekriterium-2}}"

# Architektur- oder Produktentscheidung anlegen
backlog task create "[decision] {{entscheidungs-titel}}" \
  --type task \
  --doc docs/adr/ADR-NNN-{{kurztitel}}.md \
  --ref docs/SPECS.md#4-funktionale-anforderungen \
  --ac "{{entscheidung-und-record-nachvollziehbar}}"

# Felder nachreichen, wenn sie erst spaeter bekannt sind
backlog task edit {{task-id}} \
  --modified-file {{dateipfad-1}} \
  --modified-file {{dateipfad-2}} \
  --plan "1. Vertrag festlegen 2. Umsetzung erstellen"
```

**Keine Kommas in `--ac`-Werten.** Die CLI zerlegt Kommas in separate Kriterien;
aus neun werden sonst einundzwanzig Fragmente. Aufzählungen mit „und“, „—“ oder
„:“ formulieren.

Der Umsetzungsplan gehört in das Backlog-Feld `--plan` beziehungsweise in den
Task, nicht in `docs/SPECS.md`. Nur der Orchestrator stimmt offene Fragen mit
dem Menschen ab; Subagenten fragen nicht (siehe
[Grundprinzipien](principles.md)).

Der Orchestrator **liest** Task-Dateien nicht, um sie zu verstehen. Er fragt
`backlog task list --plain` ab und routet. Die Task-Datei ist die
Arbeitsgrundlage des Subagenten.

## 3. Definition of Ready (leaf)

Ein Task ist startbar, wenn alle Punkte erfüllt sind:

1. Ergebnis in einem Satz beschreibbar.
2. Abnahmekriterien einzeln prüfbar, keine Oder-Bedingungen.
3. Genau eine ausführende Rolle.
4. Schreibbedarf vollständig in einem Bereich.
5. In einer Session abschließbar, ohne Kontextwechsel.
6. Abhängigkeiten benannt und erledigt oder als Vorbedingung markiert.
7. Testart und Nachweis benannt.
8. Keine offene Frage, die nur der Mensch beantworten kann.

Verletzt ein Task einen Punkt, wird er zerlegt. Nach drei erfolglosen
Zerlegungsversuchen: `Blocked` und Analyse-Task.

## 4. Task-Typen und Hierarchie

Dieser Abschnitt ist die **einzige** Deklaration der Task-Typen. `AGENTS.md`
verweist hierher und wiederholt die Liste nicht.

### Vom CLI akzeptierte Typen

`backlog task create --type` akzeptiert in der verbreiteten Version 1.49.2
ausschließlich:

`bug`, `feature`, `enhancement`, `task`, `chore`, `docs`, `spike`

Ein Aufruf mit `--type epic`, `--type story` oder `--type decision` bricht
mit `Invalid type` ab.

### Fachliche Ebenen

Die fachliche Ebene ist davon unabhängig und wird im **Titel** kenntlich
gemacht:

| Ebene | Titelpräfix | CLI-Typ |
| --- | --- | --- |
| Epic | `[epic]` | `task` |
| Story | `[story]` | `task` |
| Entscheidung | `[decision]` | `task` |
| Task | ohne Präfix | `feature`, `enhancement`, `task`, `chore`, `docs`, `spike`, `bug` |
| Subtask | ohne Präfix | wie Task |

Beispiel: `backlog task create "[decision] Redis Streams statt AMQP"
--type task --doc docs/adr/ADR-001-....md`.

Der Präfix ist Pflicht, damit `backlog task list --plain` die Ebene zeigt,
ohne dass eine zweite Typquelle existiert. Die `--parent`-Verknüpfung bleibt
unverändert und trägt die Hierarchie.

### Warum nicht der Typ

Ein Typ, den das CLI nicht kennt, ist keine Abstraktion, sondern ein
Vertrag, den das Werkzeug bricht. Die Ebene im Titel zu führen, hält die
Hierarchie sichtbar und die Task-Datei trotzdem gültig.

Die Hierarchie wird jeweils mit `--parent` verknüpft:

| Ebene | Bedeutung |
| --- | --- |
| Epic | Ein Epic bündelt ein größeres Ergebnis in Stories; es ist kein einzelner umsetzbarer Task. |
| Story | Eine Story beschreibt ein nutzer- oder fachlich sichtbares Ergebnis innerhalb eines Epics; sie ist kein Implementierungs-Task. |
| Task | Ein Task liefert ein eigenständig prüfbares Ergebnis für eine Story oder direkt für ein Epic; er ist keine Sammelstelle für mehrere unabhängige Ergebnisse. |
| Subtask | Ein Subtask zerlegt einen Task in einen kleineren Arbeitsschritt; er ist kein eigenständiger Ersatz für das übergeordnete Ergebnis. |

Verknüpfung: `Epic → Story → Task → Subtask`. Ein Child erhält die ID seines
direkten Parents über `--parent`. Tasks dürfen auch direkt unter einem Epic
liegen, wenn keine Story-Ebene erforderlich ist.

Task IDs may contain any number of dot-separated numeric components, for
example `TASK-92.1.2` (filename `task-92.1.2`); there is no one-sublevel
limit. The branch uses the complete numeric ID after `task-`. This is separate
from the milestone identifier, whose format is defined in section 6.

### Definition of Ready nach Ebene

- **Epic:** Ziel, Scope und messbares Ergebnis sind beschrieben; die Stories
  lassen sich daraus ableiten.
- **Story:** Nutzer- oder Fachnutzen und prüfbare Abnahmekriterien sind
  beschrieben; Abhängigkeiten und zugehöriges Epic sind benannt.
- **Task und Subtask:** Es gelten vollständig und unverändert die acht
  verbindlichen Leaf-Task-Regeln aus Abschnitt 3.

### Definition of Done nach Ebene

- **Epic:** Alle zugeordneten Stories sind abgeschlossen und das Epic-Ergebnis
  ist anhand seiner Kriterien nachgewiesen.
- **Story:** Alle zugeordneten Tasks sind abgeschlossen und die Story-Kriterien
  sind nachgewiesen.
- **Task und Subtask:** Abnahmekriterien sind erfüllt, Tests und Nachweise
  liegen vor, Änderungen sind geprüft und der Backlog-Status ist abgeschlossen.
- **Decision:** Der verknüpfte Record ist `accepted` oder die Entscheidung wurde
  dort begründet verworfen; der Record nennt die Task-ID zurück.

Ein `decision`-Task betrifft eine Architektur- oder Produktentscheidung.
Pflichtfeld `--doc` verweist auf
`docs/adr/ADR-NNN-{{kurztitel}}.md` oder
`docs/pdr/PDR-NNN-{{kurztitel}}.md`; die Record-Datei nennt die auslösende
Task-ID. Siehe [ADR-Prozess](adr/README.md) und
[PDR-Prozess](pdr/README.md).

### Verknüpfung zwischen Task und Dokumentation

Der Task verweist mit `--doc` auf die zugehörige Dokumentation und mit `--ref`
auf Spezifikationen und weitere Quellen. Ein ADR, PDR oder
[docs/SPECS.md](SPECS.md) nennt die ID des Tasks, der den Eintrag ausgelöst hat.
Für `CHANGELOG.md` gilt diese Rückverlinkung nicht, da es Release-Dokumentation
ist. Vorlagen: [Spezifikation](templates/spec.md),
und [Spec-Delta](templates/spec-delta.md).

## 5. Pflichtfelder und Soll-Felder

Pflicht (die CLI erzwingt nur den Titel, fachlich gilt mehr):

- Titel als Ergebnisformulierung
- `-d` Beschreibung: Ergebnis und Kontext, mit Verweis auf die Spezifikation
- `--ac` je Abnahmekriterium, einzeln prüfbar
- Schreibbereich: `--ref` für Spec/Quellen und betroffene Pfade
- ausführende Rolle (`--assignee`)
- Testart und Nachweis

Nach Möglichkeit füllen (soll, nicht muss):

| Feld | Flag | Wann |
| --- | --- | --- |
| Typ | `--type` | immer; erlaubte Typen in Abschnitt 4 |
| Parent | `--parent <ID>` | bei Stories, Tasks und Subtasks; nur bei `create` |
| Abhängigkeiten | `--depends-on` / `--dep` | wenn Vorbedingungs-Tasks existieren |
| Referenzen | `--ref` | Spezifikation, Quellen, betroffene Dateien |
| Dokumentation | `--doc` | zugehörige Doku; Pflicht für `decision` |
| Geänderte Dateien | `--modified-file` | nach der Arbeit, project-root-relativ |
| Plan | `--plan` | bei Arbeitsbeginn; bei `create` nur in aktivem Status erlaubt |
| Meilenstein | `--milestone` | ab Projektstart; Regeln in Abschnitt 6 |
| Labels | `--labels` (create), `--add-label` (edit) | wenn sinnvoll |
| Priorität | `--priority` | wenn sinnvoll |
| DoD | `--dod` | projektspezifische Punkte zusätzlich zu den Defaults |

Regel: Ein Feld nur füllen, wenn die Information existiert. Nicht erfinden.
Fehlt sie, wird sie als offene Frage im Task vermerkt oder der Task geht auf
`Blocked`.

## 6. Meilensteine

Die Kennung folgt `M<Zahl>`, bei Bedarf mit Unterstufe `M<Zahl>.<Zahl>`, etwa
`M1` oder `M1.1`. Zulässige Statuswerte sind `geplant`, `aktiv`,
`abgeschlossen` und `abgebrochen`.

Ein Meilenstein wird im Backlog angelegt und in der Meilenstein-Tabelle von
[docs/PROJECT.md](PROJECT.md) geführt; die Tabelle pflegt ein anderer Subagent und
wird hier nicht dupliziert. Der zugehörige Branch folgt dem Muster in
[workflow.md](workflow.md#1-branch-namenskonvention).

Ein neuer Meilenstein (Nummer größer als 1) wird erst begonnen, wenn der
vorherige Meilenstein vollständig abgeschlossen ist.

Ein Meilenstein ist `abgeschlossen`, wenn alle zugeordneten Tasks abgeschlossen,
Gate-Nachweise verlinkt, Meilenstein-Metriken erfasst und eine Retro durchgeführt
sind. Abgeschlossene und abgebrochene Meilensteine bleiben mit ihrem Status in
der Tabelle erhalten; ihre Tasks wandern ins Backlog-Archiv.

## 7. Task-Status

Die zulässigen Statuswerte stehen in `backlog/config.yml`. Nach
`backlog init` wird dort zusätzlich `Cancelled` aufgenommen; die Schreibweise
muss exakt der Konfiguration entsprechen.

`Cancelled` gilt für Tasks, die nicht mehr erledigt werden: abgebrochene
Spikes, überholte oder obsolete Fragen, ersetzte Tasks. Es gilt nicht für
erledigte Arbeit (das ist `Done`) und ist kein Ersatz für `Blocked`:
Blockiert heißt, der Task wartet auf etwas und wird weiterverfolgt.

Pflicht bei `Cancelled` ist ein Kommentar mit dem Grund:

`backlog task edit <task-id> --comment "<grund>" --comment-author <agent>`

Ein `Cancelled` ohne Grund ist ungültig.

`Cancelled` ist geschlossen, zählt aber nicht als erledigt: Definition of
Done, Metriken und Meilenstein-Abschluss behandeln den Task als nicht
abgeschlossen.

**Spikes** (Typ `spike`) sind zeitboxed und haben ein Erkenntnisziel. Ein
Spike endet mit `Done` oder `Cancelled`, nie offen:

- `Done`: Die Ausgangsfrage ist beantwortet und die Decision ist
  festgehalten. Ein Spike ohne Antwort ist kein `Done`.
- `Cancelled`: keine brauchbare Antwort, Zeitbox überschritten oder die
  Frage ist überholt.

Der Meilenstein-Status `abgebrochen` (Abschnitt 6) ist davon getrennt.

Solange `backlog/` fehlt, ist dieser Abschnitt eine Vorgabe für Projekte:
es gibt hier keinen Task-Status zu setzen (siehe die Pre-Projekt-Ausnahme
in Abschnitt 9).

## 8. Nachweis

- Status, Kommentare, Abnahmekriterien und sonstige Backlog-Daten werden tagsüber
  im Haupt-Checkout und immer über die `backlog`-CLI geändert — auch von Subagenten,
  die in einem Worktree arbeiten. Dafür ist kein eigener Worktree nötig. Die CLI
  löst das Projekt per Aufwärtssuche vom aktuellen Verzeichnis auf und würde in
  einem Worktree `<worktree>/backlog/` treffen; daher ausschließlich im
  Haupt-Checkout ausführen, am einfachsten über `scripts/backlog.sh` (Details:
  [workflow.md](workflow.md)). Dies gilt auch für den Orchestrator; er darf
  den Backlog über `scripts/backlog.sh` lesen und pflegen (create, edit,
  set status).
- Am Ende des Arbeitstages, spätestens vor einer Übergabe, legt
  `fast-generic` im Haupt-Checkout den täglichen Branch
  `backlog/<JJJJ-MM-TT>` an, committet den Backlog-Stand mit dem Trailer
  `Role: backlog` und mergt ihn mit `git merge --no-ff` nach `main`.
- Der Commit darf ausschließlich Pfade unter `backlog/` enthalten; jeder andere
  Pfad im selben Commit fällt unter die Goldene Regel. Bis zum Merge sind die
  Änderungen nur im Haupt-Checkout sichtbar.
- Jede Änderung hat einen Nachweis: Kommando plus Ausgabe, Datei oder
  Prüfergebnis.
- „Läuft“ ist keine Aussage.
- Übergabe an die nächste Rolle als Datei, nicht über Erinnerung.
- Vorschlag: `.handoff/{{task-id}}.md` mit Ziel, Änderungen, Kommandos,
  Ergebnissen und Risiken. Höchstens 15 Zeilen, Details in verlinkten Dateien.
- Voten der Prüfrolle als **Kommentar im Task**:
  `backlog task edit <task-id> --comment "..." --comment-author <agent>`.
- Abnahmekriterien hakt der Prüfer mit `--check-ac <index>` ab.
- Der Status wird als Regel von der Rolle gesetzt, die die Arbeit beendet
  hat. Der Orchestrator darf den Status über `scripts/backlog.sh` setzen;
  er transkribiert kein Votum und kein Nachweis.
- Lange Nachweise liegen als Datei unter `docs/nachweise/<task-id>.md` und
  werden aus dem Task verlinkt. Ein Protokoll unter `tmp/` ist kein
  dauerhafter Verweis; siehe
  [Testkonzept](testing.md#evidence-must-be-under-version-control).

## 9. Regeln

- Aufgaben nach den Regeln des Skills anlegen: atomar, testbar, eine PR pro Task.
- Backlog-Änderungen laufen über die tägliche Branch-Ausnahme in Abschnitt 8,
  nicht über einen eigenen Worktree; `main` wird per Pull Request aus dem
  Backlog-Branch auf GitHub aktualisiert.
- **Fragen als Backlog-Task:** Jede Frage, Entscheidung oder Ausnahme an den
  Menschen wird zusätzlich zum Chat als Backlog-Task angelegt und dem
  Assignee `Mensch` zugeordnet, damit sie im Dashboard sichtbar ist. Die
  ID (`Q1`, `E1`, `A1` …) steht im Titel; der Typ folgt Abschnitt 4:
  `backlog task create "[Q1] {{frage-titel}}" --assignee Mensch --type {{typ}}`
  (Flag vgl. Abschnitt 5). Die Antwort wird im Task vermerkt, danach wird
  der Task geschlossen. Ab Projektstart; solange `backlog/` fehlt, gilt die
  Pre-Projekt-Ausnahme unten.
- **Pre-Projekt-Ausnahme:** Solange es kein initialisiertes Backlog gibt,
  entfallen Meilenstein und Task-ID. Der PR ist dann der Nachweis. Ab
  Projektstart gilt die Task-Pflicht ohne Ausnahme.
- Task-Gate-Nachweise:
  [project-start.md](project-start.md#6-task-abschluss-und-nachweise).
