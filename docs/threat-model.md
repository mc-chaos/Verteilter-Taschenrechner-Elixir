# Threat-Model

[README](../README.md) → [docs/index.md](index.md) → **threat-model.md**

Grundgerüst für das Threat-Model eines Projekts aus dieser Vorlage.
Anleitungstext und Platzhalter `{{…}}` werden durch die projektspezifischen
Angaben ersetzt; die Abschnittsstruktur bleibt erhalten. Dieses Dokument
deckt jede Komponente aus [architecture.md](architecture.md) ab (Kriterium
AB4.3 in [abnahme.md](abnahme.md)).

## 1. Zweck und Systemgrenze

Dieses Dokument benennt die Bedrohungen der Architektur und ihre
Gegenmaßnahmen. Es legt fest, was im Modell liegt und was nicht:

- **Im Modell:** `{{im-modell}}` – alle Komponenten, Datenflüsse und
  Vertrauensgrenzen aus [architecture.md](architecture.md).
- **Nicht im Modell:** `{{nicht-im-modell}}` – ausdrücklich ausgegrenzte
  Bereiche mit Begründung.

Die Systemgrenze folgt der Architektur in
[architecture.md](architecture.md); ändert sich diese, wird dieses Modell
mitgeändert (siehe Abschnitt 9).

## 2. Assets

Zu schützende Werte des Projekts `{{projektname}}`, zum Beispiel:

- Secrets und Zugangsdaten: `{{secrets}}`
- Daten in der Datenbank: `{{db-daten}}`
- Nachrichten in der Message Queue: `{{mq-nachrichten}}`
- Agenten- und Berechtigungskonfiguration: `{{agenten-konfiguration}}`
- Build- und CI-Umgebung: `{{build-ci}}`
- Nutzerdaten: `{{nutzerdaten}}`

Je Asset werden Schutzbedarf und die Stelle dokumentiert, an der es
verarbeitet wird: `{{asset-schutzbedarf}}`.

## 3. Akteure und Angreifermodell

Berücksichtigte Akteure, zum Beispiel:

- unauthentifizierter Nutzer
- authentifizierter Nutzer
- böswilliger oder fehlgeleiteter Agent
- kompromittierter Fremd-Skill
- Insider
- Lieferkette (Abhängigkeiten, Werkzeuge, Artefakte)
- lokaler Angreifer

Je Akteur werden Zugriff, Fähigkeiten und Annahmen festgehalten:
`{{akteur-annahmen}}`.

## 4. Datenfluss-Diagramm mit Trust Boundaries

Das Datenfluss-Diagramm steht in [architecture.md](architecture.md) und
wird von hier aus referenziert; es wird nicht dupliziert.

Trust Boundaries, zum Beispiel:

- Browser
- Reverse Proxy
- App-Netz
- Datenbank (DB)
- Message Queue (MQ)
- OTel-Collector
- Agenten-Runtime
- Hooks/CI
- Agent-Bus

Projektspezifische Grenzen ergänzen: `{{trust-boundaries}}`. Für jeden
Datenfluss über eine Grenze werden Richtung, Datenart und Schutzmaßnahme
an der Grenze dokumentiert: `{{datenfluss-schutz}}`.

## 5. Komponentenliste

Jede Komponente aus [architecture.md](architecture.md) muss hier
erscheinen; ein Fehlen ist ein Befund nach AB4.3 in
[abnahme.md](abnahme.md).

| Komponente | Verantwortung | In [architecture.md](architecture.md) |
| --- | --- | --- |
| `{{komponente}}` | `{{verantwortung}}` | `{{referenz}}` |

## 6. Bedrohungen je Komponente (STRIDE)

STRIDE-Kategorien, ausgeschrieben:

- **S**poofing – Identitätsvortäuschung
- **T**ampering – Manipulation von Daten
- **R**epudiation – Abstreiten einer Handlung
- **I**nformation Disclosure – Offenlegung von Informationen
- **D**enial of Service – Verfügbarkeitsangriff
- **E**levation of Privilege – Rechteausweitung

Hinweis: Enthält das System personenbezogene Daten, ist LINDDUN
ergänzend zu STRIDE sinnvoll.

Die IDs `T1`, `T2`, … sind stabil und werden nie wiederverwendet; eine ID
bezeichnet genau eine Bedrohung und ist in Findings und Tasks
referenzierbar. Die Spalte `Zieltyp/Ziel` nennt einen der Typen
Komponente, Datenfluss, Zone/Boundary oder Gesamtsystem mit dem
konkreten Namen, zum Beispiel `Datenfluss: {{datenfluss}}`. Die
Referenz verweist auf den Backlog-Task oder das Finding, das die
Bedrohung behandelt; die Spalte `Gegenmaßnahme` verweist auf die
IDs der folgenden Tabelle „Gegenmaßnahmen“.

| ID | Komponente | Zieltyp/Ziel | STRIDE | Bedrohung | Auswirkung | Gegenmaßnahme | Triage | Begründung | Status | Referenz |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `T1` | `{{komponente}}` | `{{zieltyp}}: {{ziel}}` | `{{stride-kategorie}}` | `{{bedrohung}}` | `{{auswirkung}}` | `{{C-ID}}` | `{{triage}}` | `{{begruendung}}` | `{{status}}` | `{{finding-oder-task}}` |

### Gegenmaßnahmen

Die IDs `C1`, `C2`, … sind stabil und werden nie wiederverwendet; sie
sind in Findings und Tasks referenzierbar. Eine Maßnahme darf mehrere
Bedrohungen nennen, und eine Bedrohung darf mehrere Maßnahmen haben.
Die `Art` ist `präventiv` (verhindert die Bedrohung), `detektiv`
(erkennt sie) oder `korrigierend` (behebt sie). Der `Status` ist
`geplant`, `umgesetzt`, `verifiziert` oder `verzichtet`.

| ID | Bedrohung (Tx) | Maßnahme | Art | Status | Owner | Nachweis |
| --- | --- | --- | --- | --- | --- | --- |
| `C1` | `T1` | `{{massnahme}}` | `{{art}}` | `{{status}}` | `{{owner}}` | `{{nachweis}}` |

Statuswerte:

- `behandelt` – Gegenmaßnahme umgesetzt und nachgewiesen
- `akzeptiert` – Risiko bewusst akzeptiert (siehe Abschnitt 7)
- `offen` – noch keine Gegenmaßnahme umgesetzt

Triagewerte:

- `offen` – Entscheidung steht noch aus
- `akzeptieren` – Risiko bewusst akzeptiert
- `mindern` – durch eine Gegenmaßnahme reduzieren
- `delegieren` – Verantwortung an einen anderen Bereich übertragen
- `eliminieren` – Bedrohung durch Entfernen der Angriffsfläche beseitigen

Die `Begründung` ist Pflicht, sobald die Triage `akzeptieren`,
`delegieren` oder `eliminieren` ist.

## 7. Restrisiken und akzeptierte Risiken

Für jedes akzeptierte Risiko werden Begründung, Auswirkungen und
Verantwortlicher dokumentiert. Die `Restbewertung` ist `niedrig`,
`mittel` oder `hoch`; die `Entscheidung` ist `akzeptieren`,
`übertragen`, `vermeiden` oder `mindern`. Das `Review-Datum` legt fest,
bis wann die Entscheidung erneut geprüft wird.

| Risiko | Restbewertung | Entscheidung | Begründung | Verantwortlicher | Review-Datum | Referenz |
| --- | --- | --- | --- | --- | --- | --- |
| `{{restrisiko}}` | `{{restbewertung}}` | `{{entscheidung}}` | `{{begruendung}}` | `{{verantwortlicher}}` | `{{review-datum}}` | `{{referenz}}` |

## 8. Annahmen

Akzeptierte Risiken beruhen oft auf Annahmen; diese Tabelle macht die
Annahmen sichtbar, damit ihr Wegfall erkannt und neu bewertet werden
kann.

| Annahme | Gültigkeit | Auswirkung bei Wegfall | Owner |
| --- | --- | --- | --- |
| `{{annahme}}` | `{{gueltigkeit}}` | `{{auswirkung-bei-wegfall}}` | `{{owner}}` |

## 9. Pflege

Dieses Dokument wird bei jeder Architektur- oder Datenflussänderung
aktualisiert, spätestens wenn sich Komponenten, Trust Boundaries oder
Assets in [architecture.md](architecture.md) ändern. Bei jeder Änderung
wird geprüft:

- Erscheint jede Komponente aus [architecture.md](architecture.md) in
  Abschnitt 5?
- Sind neue Bedrohungen in Abschnitt 6 aufgenommen und bewertet?
- Sind Restrisiken in Abschnitt 7 begründet, verantwortet und mit
  Review-Datum versehen?
- Sind die Annahmen in Abschnitt 8 weiterhin gültig und ist ihre
  Auswirkung bei Wegfall dokumentiert?
