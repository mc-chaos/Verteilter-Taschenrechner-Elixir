## Lane-Start

- **Nie denselben Subagent-Prompt erneut starten, solange eine Lane dazu
  läuft.** Laufende SessionIDs sammeln und Folgeaufträge an dieselbe Session
  senden (`sessionID`), statt eine neue Lane mit gleichem Text zu öffnen.

## Lane-Ergebnisse

- **Nie auf ein Lane-Ergebnis reagieren, ohne vorher `git log` und
  `git worktree list` geprüft zu haben.** Eine Zusammenfassung ist eine
  Behauptung, kein Nachweis; der echte Repo-Zustand entscheidet.

## Schreibzugriffe

- **Dateiänderungen gehen an Lanes.** Der Orchestrator schreibt nur
  `AGENTS.md`, die Codemap-Dateien und die Bus-Ablage `.bus/**`; jede andere
  Datei ändert die zuständige Rolle.
- Bei „Permission denied" nicht erneut versuchen, sondern den Auftrag an
  eine Lane geben.
