# Grundprinzipien

[README](../README.md) → [docs/index.md](index.md) → **principles.md**

Verbindliche Arbeitsprinzipien für alle Agenten und Mitwirkenden.
Rückverweis: [AGENTS.md](../AGENTS.md)

## 1. Ein Kanal zum Menschen

Nur der Haupt-Agent spricht mit dem Menschen. Subagenten stellen keine Fragen
an den Menschen, auch nicht indirekt über Dateien.

**Konsequenz:** Subagenten melden `Blocked` mit präziser Fehlmeldung. Der
Haupt-Agent verdichtet offene Punkte zu einer Entscheidungsfrage.

## 2. Wissen lebt in Dateien

Jede Information, die eine späte Session braucht, steht in einer Datei im
Projektverzeichnis. Chat-Verlauf ist flüchtig und zählt nicht als Übergabe.

**Konsequenz:** Entscheidungen in ADRs, Aufgaben in `backlog/`, Stand im
`CHANGELOG.md`, Regeln in `AGENTS.md` und `docs/`. Keine Übergabe nur im Chat.

## 3. Kleinste prüfbare Einheit

Jede Aufgabe wird so weit zerlegt, bis ein einzelner Agent sie in einer Session
abschließen kann — mit eindeutig prüfbarem Ergebnis.

**Konsequenz:** Ein Task, ein Ziel, mindestens ein Akzeptanzkriterium, ein
Nachweis.

## 4. Nachvollziehbarkeit vor Tempo

Jede Entscheidung hat einen Datensatz, jede Änderung einen Task, jeder Task
einen Nachweis.

**Konsequenz:** Task-ID im Branch/PR, ADR bei Grundsatzentscheidungen,
Commit-Historie und Checks als Beleg. Task und Dokumentation verweisen in beide
Richtungen: Der Task nennt Dokumentation über `--doc` und Quellen über `--ref`;
ADRs, PDRs und `docs/SPECS.md` nennen die auslösende Task-ID. Für
`CHANGELOG.md` als Release-Dokumentation gilt diese Rückverlinkung nicht.

## 5. Trennung von Herstellen und Prüfen

Wer etwas baut, prüft es nicht allein. Wer prüft, hat es nicht gebaut.

**Konsequenz:** Review durch eine andere Person oder einen separaten Agenten.
Der Autor merged nicht allein auf Basis eigener Prüfung. Der Orchestrator darf
eigene Änderungen nicht selbst freigeben; für sie müssen Judge und Review
zwingend delegiert werden.

## 6. Spec vor Code

Erst Spezifikation, dann Vertrag, dann Test, dann Implementierung.

**Konsequenz:** Anforderungen in `docs/SPECS.md`, Schnittstellen in
`docs/architecture.md`, Test vor Implementierung (TDD).

## 7. Ein Zweig, eine Rolle

Schreibrechte sind räumlich begrenzt. Ein Zweig gehört genau einer Rolle.

**Konsequenz:** Schreibbereiche in [docs/agents.md](agents.md); niemand
ändert Dateien außerhalb seines Bereichs. Konflikte werden als Task übergeben,
nicht still mitgeändert.

## 8. Keine Annahmen über das Ziel

Fehlt eine Information, wird sie erfragt — nicht erfunden.

**Konsequenz:** Bei Unklarheit stoppen und fragen. Keine stillen Annahmen in
Code, Doku oder Task-Beschreibung.
Zum Projektstart gilt die
[Klärungspflicht](project-start.md#klärung-vor-dem-startschuss): Jede offene
Frage wird vor der ersten Architekturentscheidung gestellt.

## 9. Bewusste Kompromisse und Messwerte

Ein bewusster Kompromiss wird im Code mit einem Kommentar dieser Form markiert:

```text
shortcut: {{grenze}}, {{wann-hochstufen}}
```

Ein solcher Kommentar dokumentiert eine Entscheidung und ist für sich genommen
kein Mangel. Ebenso werden keine Ersparnis- oder Verbesserungszahlen behauptet,
wenn dafür keine gemessene Baseline vorliegt.

## 10. Begriffe

- **Orchestrator** (= Projekt-Leiter): verteilt und routet, schreibt nur
  `AGENTS.md`.
- **Rolle:** Verantwortungsbereich (z. B. `governance`, `smith`).
- **Subagent:** ausführende Instanz einer Rolle.
- **Votum:** Gate-Kommentar im Task, geschrieben vom prüfenden Agenten.
- **Meilenstein:** `M<Zahl>`, z. B. `M1`.

## Anti-Ziele

Das Vorhaben ist gescheitert, auch wenn der Code läuft, wenn:

- der Mensch mehrfach dieselbe Auskunft geben muss, weil sie nicht dokumentiert
  wurde,
- Tasks ohne Abnahmekriterien existieren,
- Tests nachträglich an die Implementierung angepasst wurden,
- Entscheidungen nur im Chat existieren,
- ein Agent außerhalb seiner Hoheit geschrieben hat,
- das Ergebnis ohne den Menschen nicht startbar ist,
- niemand belegen kann, warum eine Technologie gewählt wurde.

## Gate-Manipulation

Unzulässig und ein roter Vorfall:

- Tests lockern, überspringen oder mit geänderten Schwellenwerten ausführen,
- Coverage-Ausnahmen ohne dokumentierte Entscheidung hinzufügen,
- Nachweise aus einem anderen Lauf oder Stand verwenden,
- Hooks mit `--no-verify` umgehen (Ausnahme nur auf ausdrückliche Anweisung des
  Menschen, dokumentiert),
- ein Prüfvotum behaupten, ohne es als Datei abzulegen,
- den eigenen Task-Status selbst setzen,
- Skills oder Werkzeuge ohne Eintrag installieren.

**Konsequenz:** roter Vorfall. Arbeit stoppt, Eskalation an den Menschen.
