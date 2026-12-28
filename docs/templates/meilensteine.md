# Meilenstein-Struktur

[README](../../README.md) → [docs/index.md](../index.md) →
**templates/meilensteine.md**

## Zweck und Verbindlichkeit

Diese Vorlage ist eine **orientierende Baseline** für die Meilenstein-Struktur
dieses Projekts. Sie sorgt dafür, dass jeder Meilenstein ein Backlog-Datensatz
ist und jede Arbeit genau einem Meilenstein hängt.

Der Mensch kann Meilensteine streichen oder umbenennen, aber **nur
ausdrücklich**. Stilles Weglassen ist nicht erlaubt; es gilt die vereinbarte
Struktur. Die Regeln zum Anlegen und Abschließen stehen in
[Task-Management](../task-management.md#6-meilensteine). Die aktuelle
Meilenstein-Tabelle mit Status und Zieltermin steht in
[docs/PROJECT.md](../PROJECT.md).

Eine ausfüllbare Vorlage für Ziel, Gate-Nachweise und Abschluss bietet
[meilenstein.md](meilenstein.md); Einzelvorlagen für die Backlog-Kinder stehen
in [epic.md](epic.md), [story.md](story.md),
[task.md](task.md) und [decision.md](decision.md).

## Meilenstein-Folge

| Kennung | Name | Ziel |
| --- | --- | --- |
| M-1 | Pre-Start (Phase) | Interview, Skills, Repo-Setup |
| M0 | Skeleton | Repo, Hooks, Backlog, LSP |
| M1 | Walking Skeleton | eine Funktion end-to-end |
| M2 | Concept and specifications | ADRs, Anforderungen, Projektüberblick |
| M3 | Repository infrastructure | Repository-Regeln und Werkzeuge |
| M4 | Calc core | Rechenkern und Validierung |
| M5 | Services | Services, Schnittstellen, Persistenz |
| M6 | Database, queue and collector | Migrationen, Queue, Collector |
| M7 | Acceptance tests including E2E observability | Abnahme-Matrix und E2E-Tests |
| M8 | Documentation | Projekt-Doku vollständig und aktuell |
| M9 | GitHub CI | Pipeline, Branch Protection, Release |
| M10 | Human acceptance | Abnahme durch den Menschen |
| M11 | Authentication (Rauthy IdP) | Anmeldung und Rollen |
| Mx | Direktive | ein Meilenstein je Direktive, am Ende |

## M-1 Pre-Start

M-1 ist eine **Phase und kein Backlog-Meilenstein**: Vor dem Startschuss
existiert kein Backlog, es gilt die Pre-Projekt-Ausnahme. Inhalte:

- Pre-Start-Interview mit dem Menschen (Fragen zu Runtime, Werkzeugen,
  Testpfaden, Skills, Repository-Sichtbarkeit; siehe
  [Projektstart](../project-start.md)).
- Installation der programmier-, framework- und technologiespezifischen
  Skills für die Rollen des Projekts.
- Repo-Setup (GitHub-Repository, Branch Protection, Topics).

Ergebnisse der Phase:

- ADR/PDR aus dem Interview.
- `docs/PROJECT.md` mit der Technologietabelle.
- `docs/SPECS.md` mit den Anforderungen und Annahmen.

## M0 Skeleton

- Repo-Grundgerüst, Hooks installiert, Backlog initialisiert
  (`scripts/backlog.sh init`), LSP projektlokal eingerichtet.
- Die **ADR/PDR aus dem Pre-Start-Interview** werden angelegt, indiziert und
  aus den betroffenen Dokumenten verlinkt.
- Exit-Kriterium: `scripts/doctor.sh` ist grün.

## M1 Walking Skeleton

- Eine Funktion end-to-end durch alle geplanten Komponenten.
- Compose-Stack für lokale Abhängigkeiten.
- Erster E2E-Test, der den Durchstich abnimmt.
- Erst danach Breite und Tiefe ausbauen.

## M2 bis M11 und Mx

- **M2 Concept and specifications:** ADRs, Anforderungen, Annahmen.
- **M3 Repository infrastructure:** Repository-Regeln, Werkzeuge, Backlog.
- **M4 Calc core:** fachliches Modell, Regeln, Validierung.
- **M5 Services:** Anwendungsdienste, Schnittstellen, Persistenz.
- **M6 Database, queue and collector:** Betrieb, Logs, Metriken, Traces.
- **M7 Acceptance tests including E2E observability:** Abnahme-Matrix und
  E2E-Tests (Regel unten).
- **M8 Documentation:** Projekt-Doku vollständig, aktuell und vernetzt.
- **M9 GitHub CI:** Pipeline, Branch Protection, Versionierung (SemVer),
  Release.
- **M10 Human acceptance:** Abnahme durch den Menschen, danach Abschluss.
- **M11 Authentication (Rauthy IdP):** nur wenn das Projekt Authentifizierung
  hat; sonst ausdrücklich streichen.
- **Mx Direktive:** ein eigener Meilenstein je Direktive, immer am Ende.

### M7-Regel

- Für jeden ADR/PDR existiert mindestens ein E2E-Test.
- Die E2E-Matrix deckt jede oberflächenrelevante Funktion **positiv**,
  **negativ** und **funktionsübergreifend** ab.

## Pflicht-Epics je Meilenstein

Jeder Meilenstein enthält mindestens diese Epics:

- **Umsetzung** der geplanten Funktion.
- **Tests:** E2E, Observability und Doku-Tests.
- **Dokumentation:** betroffene `docs/*.md`, `README.md`, `CHANGELOG.md`.
- **Review/Härtung:** Review-Befunde, Security, Robustheit.
- **Projektspezifische Komponenten-Epics:** je Komponente ein Epic, wenn das
  Projekt mehrere hat.

## Harte Regeln

- **Jeder Meilenstein ist ein Backlog-Datensatz**, keine Konvention über
  Task-Titel. Ein Meilenstein-Name im Titel ersetzt keinen Datensatz.
- **Jede Arbeit hängt an genau einem Meilenstein.**
- **Jedes Epic ist ein `[epic]`-Task mit `--milestone`.**
- **Kinder hängen über `--parent`** an ihrem Epic, ihrer Story oder ihrem
  Task.
- **Planning-Gate vor `aktiv`:** Der Meilenstein wird erst aktiv, wenn das
  Planning-Gate nach
  [Task-Management, Abschnitt 6](../task-management.md#6-meilensteine)
  durchlaufen ist und der Marker `Planning-Gate: PASS` im Meilenstein-Task
  steht.
- **Task vor Start auf `In Progress`** mit Assignee und Plan.
- **Technisch geprüft:** Die Einzel-Aktiv-Regel und die Meilenstein-Zuordnung
  prüfen der Hook `pre-push/010` und `scripts/backlog-hygiene.sh`.

## Prüfstellen für Entscheidungen

- **Judge-Gate je `[decision]`-Task:** `--doc` zeigt auf den ADR/PDR, und der
  Record nennt die Task-ID.
- **Meilenstein-Abschluss:** alle `[decision]`-Tasks sind `Done` und alle
  Records `accepted`.
- **Dokumentations-Tests:** jeder Record existiert, ist im Index eingetragen
  und aktuell.

## Anti-Muster

- Meilenstein nur als Task-Titel statt als Backlog-Datensatz.
- Epics ohne Meilenstein.
- Tasks ohne Meilenstein-Zuordnung.
- Hierarchie je Meilenstein anders genutzt (mal Epic → Story → Task, mal
  flach).

## Kommando-Beispiel

Alle Backlog-Aufrufe laufen über `scripts/backlog.sh` (siehe
[Task-Management](../task-management.md)). Eltern zuerst, Kinder danach:
`--parent` braucht die ID des Parents. Den ersten Aufruf mit einem neuen
`--milestone` legt Backlog als Meilenstein-Datensatz an; die vergebenen IDs
zeigt `scripts/backlog.sh milestone list --plain`.

```bash
# 1. Epic im Meilenstein
scripts/backlog.sh task create "[epic] Umsetzung {{komponente}}" --type task \
  --milestone M1 --assignee {{rolle}} \
  --ref docs/SPECS.md --ac "{{epic-abnahmekriterium}}"

# 2. Story unter dem Epic
scripts/backlog.sh task create "[story] {{story-titel}}" --type task \
  --parent <epic-id> --milestone M1 --assignee {{rolle}} \
  --ac "{{story-abnahmekriterium}}"

# 3. Task unter der Story
scripts/backlog.sh task create "{{task-titel}}" --type feature \
  --parent <story-id> --milestone M1 --assignee {{rolle}} \
  --doc docs/architecture.md \
  --ac "{{abnahmekriterium-1}}" --ac "{{abnahmekriterium-2}}"
```
