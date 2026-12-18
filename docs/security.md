# Sicherheit

[README](../README.md) → [docs/index.md](index.md) → **security.md**

Sicherheitsregeln für alle Agenten und Mitwirkenden.
Rückverweis: [AGENTS.md](../AGENTS.md)

## 1. Secrets

- **Keine Secrets** (Passwörter, Tokens, API-Keys, IP-Adressen) im Repository.
- Sensible Werte ausschließlich in der lokalen Konfigurationsdatei, die in der
  `.gitignore` steht — niemals in Markdown, Code oder Commit-Historie.
- Platzhalter verwenden (z. B. `{{api-key}}`).

## 2. Befehle

- Keine destruktiven Befehle (rekursives Löschen, globale Rechteänderungen,
  `sudo` ohne Not) ohne ausdrückliche Rückfrage.

## 3. Fremdcode und Skills

- Neue Skills vor Verwendung einem Security-Review unterziehen.
- `.agents/` ist von den Projekt-Lintern ausgeschlossen (vendorte Fremd-Skills
  werden nicht mit unserer Konfiguration geprüft).

## 4. Lokale LLM-Konfiguration

- `.claude/` und `.opencode/` sind rechnergebunden und stehen in `.gitignore`.
  Sie werden nicht versioniert, damit keine LLM-spezifischen Pfade ins
  Repository wandern.
- **Ausnahme:** `.opencode/plugins/` und `.opencode/commands/` sind portabel
  und werden versioniert. Die `.gitignore` nutzt dafür das Inhaltsmuster
  `.opencode/*` mit Negationen; ein ignoriertes Verzeichnis selbst würde die
  Ausnahmen unwirksam machen.
- **Dritte Ausnahme:** `.opencode/omoslim-free-model-config/` wird ebenfalls
  versioniert. Der Skill pflegt das Free-Preset von oh-my-opencode-slim und
  liest und schreibt die Modell-Konfiguration des jeweiligen Rechners. Er
  enthält keine Zugangsdaten; ein Projekt ohne dieses Setup entfernt ihn.
  Die mitgelieferte Kopie liegt unter
  `.agents/skills/omoslim-free-model-config/`; der Pfad unter `.opencode/` ist
  für Projekte reserviert, die den Skill dort installieren.
- Folge: Schutzregeln in der ignorierten Konfiguration (z. B. Deny-Regeln für
  Umgebungsdateien oder das `block-env`-Plugin) existieren nach einem frischen
  Klon nicht automatisch.
- Beim Einrichten lokal neu anlegen. Die Regeln selbst gehören in diese Datei,
  nicht nur in die lokale Konfiguration.
- `.agents/` bleibt der Ort für portables Agentenwissen; `.opencode/plugins/`,
  `.opencode/commands/` und `.opencode/omoslim-free-model-config/` sind die
  versionierten Ausnahmen unter `.opencode/`.

## 5. Meldewege

Wie Schwachstellen gemeldet werden (privat, nicht öffentlich) und welche
Angaben eine Meldung enthalten soll, steht in [SECURITY.md](../SECURITY.md).

## 6. Bedrohungsmodell

Das Threat-Model mit STRIDE-Betrachtung je Komponente steht in
[threat-model.md](threat-model.md).
