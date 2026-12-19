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

- **Im Modell:** frontend, backend, calc_add, calc_sub, calc_mul, calc_div,
  PostgreSQL, Redis Streams, der OTel-Collector, Rauthy als OIDC-IdP (M11),
  der Browser-Client und die Erlang-Distribution zwischen den BEAM-Knoten
  (alle Komponenten, Datenflüsse und Vertrauensgrenzen aus
  [architecture.md](architecture.md)).
- **Nicht im Modell:** die internen Details von Rauthy jenseits der
  OIDC-Schnittstelle, GitHub (Repository, Actions-Runner), das Backend der
  OTel-Auswertung und der Entwickler-Arbeitsplatz außerhalb der lokalen
  Konfiguration (ausdrücklich ausgegrenzte Bereiche).

Die Systemgrenze folgt der Architektur in
[architecture.md](architecture.md); ändert sich diese, wird dieses Modell
mitgeändert (siehe Abschnitt 9).

## 2. Assets

Zu schützende Werte des Projekts Verteilter Taschenrechner (Distributed
Calculator), zum Beispiel:

- Secrets und Zugangsdaten: Erlang-Distribution-Cookie, PostgreSQL- und
  Redis-Zugangsdaten, OTLP-Endpunkt; Ablage in `config/local-secrets.conf`
  (gitignored).
- Daten in der Datenbank: Berechnungszeilen mit Korrelations-ID, Operanden,
  Operator, Ergebnis oder Fehler und Zeitstempel; ab M11 zusätzlich der
  Nutzerbezug.
- Nachrichten in der Message Queue: Redis-Stream-Einträge mit dem Ergebnis je
  Korrelations-ID.
- Agenten- und Berechtigungskonfiguration: nicht Teil des Produkts; die
  Entwicklungsumgebung (`.opencode/`, `.agents/`) liegt außerhalb des Modells.
- Build- und CI-Umgebung: GitHub-Actions-Workflows (M9) und die
  Repository-Werkzeuge.
- Nutzerdaten: ab M11 die Identitätsdaten in Rauthy (E-Mail, Rollen) und die
  verifizierten OIDC-Claims (`sub`, `roles`) in der signierten Session.

Je Asset werden Schutzbedarf und die Stelle dokumentiert, an der es verarbeitet
wird: Zugangsdaten und Cookie sind vertraulich und bleiben in der lokalen
Konfiguration; Berechnungsdaten liegen in PostgreSQL und laufen über den
Stream. Vor M11 werden keine personenbezogenen Daten verarbeitet.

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
Browser-Nutzer (vor M11 unauthentifiziert, kann beliebige API-Eingaben senden),
Betreiber (Host-Zugriff, als vertrauenswürdig angenommen), Supply Chain
(Hex-Pakete und Container-Images, nicht je Release geprüft), lokaler Angreifer
(gleicher Host). Über Loopback hinaus wird keine Netzerreichbarkeit angenommen.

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

Projektspezifische Grenzen ergänzen: Browser ↔ Frontend, Frontend ↔ Backend
(Erlang-Distribution mit gemeinsamem Cookie), Backend ↔ PostgreSQL, Backend ↔
Redis, Dienste ↔ OTel-Collector, Host ↔ Compose-Netz. Für jeden
Datenfluss über eine Grenze werden Richtung, Datenart und Schutzmaßnahme
an der Grenze dokumentiert: Browser → Frontend über HTTP auf Loopback;
Frontend → Backend über Erlang-Distribution mit geheimem Cookie; Backend →
PostgreSQL über SQL mit Zugangsdaten; Backend → Redis über RESP; Dienste →
Collector über OTLP. Jede Grenze hält die Dienste im Compose-Netz; nur die
Weboberfläche ist auf Loopback veröffentlicht.

## 5. Komponentenliste

Jede Komponente aus [architecture.md](architecture.md) muss hier
erscheinen; ein Fehlen ist ein Befund nach AB4.3 in
[abnahme.md](abnahme.md).

| Komponente | Verantwortung | In [architecture.md](architecture.md) |
| --- | --- | --- |
| `frontend` | Web-UI, REST-API, Browser-Polling, XREAD aus dem Stream | Abschnitt 4 |
| `backend` | Jobs annehmen, validieren, verteilen, Backpressure, persistieren | Abschnitt 4 |
| `calc_add` | Zwei ganze Zahlen addieren | Abschnitt 4 |
| `calc_sub` | Zwei ganze Zahlen subtrahieren | Abschnitt 4 |
| `calc_mul` | Zwei ganze Zahlen multiplizieren | Abschnitt 4 |
| `calc_div` | Ganzzahlige Division (abschneidend) | Abschnitt 4 |
| `PostgreSQL` | Dauerhafter Speicher der Berechnungen | Abschnitt 4 |
| `Redis` | Ergebnis-Stream zwischen Backend und Frontend | Abschnitt 4 |
| `otel-collector` | Telemetrie sammeln und exportieren | Abschnitt 4 |
| `migrate` | Datenbankmigrationen einmalig beim Start anwenden | Abschnitt 4 |
| `rauthy` | OIDC-Identitätsanbieter: Login, Rollen, Clients | Abschnitt 4 |
| `rauthy-init` | Einmalig: Rauthy-Datenbank anlegen, Bootstrap-JSON rendern | Abschnitt 4 |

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
konkreten Namen, zum Beispiel `Datenfluss: Browser → frontend`. Die
Referenz verweist auf den Backlog-Task oder das Finding, das die
Bedrohung behandelt; die Spalte `Gegenmaßnahme` verweist auf die
IDs der folgenden Tabelle „Gegenmaßnahmen“.

| ID | Komponente | Zieltyp/Ziel | STRIDE | Bedrohung | Auswirkung | Gegenmaßnahme | Triage | Begründung | Status | Referenz |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `T1` | `rauthy` | `Datenfluss: Browser → Rauthy (authorization endpoint)` | Spoofing | Open redirect: a manipulated `redirect_uri` delivers the authorization code to an attacker. | Code theft and account takeover. | `C1` | mindern | – | behandelt | [ADR-0010](adr/ADR-0010-rauthy-integration-for-m11.md) |
| `T2` | `frontend` | `Datenfluss: Browser → frontend (/api/*)` | Tampering | CSRF: a foreign site triggers state-changing requests with the victim's cookie. | Unwanted calculations and changes under the victim's identity. | `C2` | mindern | – | behandelt | `Frontend.Router`, `Frontend.Endpoint` |
| `T3` | `frontend` | `Datenfluss: Rauthy → frontend (tokens)` | Information Disclosure | Token leakage: tokens readable by JavaScript or written to logs. | Session hijacking. | `C3` | mindern | – | behandelt | `Frontend.AuthController` |
| `T4` | `frontend` | `Datenfluss: Browser → frontend (session)` | Spoofing | Session fixation: an attacker pre-sets a session that the victim uses after login. | Account takeover. | `C4` | mindern | – | behandelt | `Frontend.AuthController` |
| `T5` | `frontend` | `Datenfluss: Rauthy → frontend (authorization code)` | Spoofing | Code interception or replay without PKCE. | Login as the victim. | `C5` | mindern | – | behandelt | `Frontend.Oidc`, `Frontend.AuthController` |
| `T6` | `PostgreSQL` | `Datenfluss: backend → PostgreSQL (calculations)` | Information Disclosure | Orphaned anonymous rows without an owner once login is introduced. | Cross-user history leakage. | `C6` | mindern | – | behandelt | [PDR-0004](pdr/PDR-0004-m11-data-policy-and-test-user.md), migration |
| `T7` | `rauthy` | `Gesamtsystem: bootstrap` | Elevation of Privilege | Bootstrap secrets (admin, client secret, API key) leak from the repository. | Full IdP takeover. | `C7` | mindern | – | behandelt | [security.md](security.md) §7.6 |

### Gegenmaßnahmen

Die IDs `C1`, `C2`, … sind stabil und werden nie wiederverwendet; sie
sind in Findings und Tasks referenzierbar. Eine Maßnahme darf mehrere
Bedrohungen nennen, und eine Bedrohung darf mehrere Maßnahmen haben.
Die `Art` ist `präventiv` (verhindert die Bedrohung), `detektiv`
(erkennt sie) oder `korrigierend` (behebt sie). Der `Status` ist
`geplant`, `umgesetzt`, `verifiziert` oder `verzichtet`.

| ID | Bedrohung (Tx) | Maßnahme | Art | Status | Owner | Nachweis |
| --- | --- | --- | --- | --- | --- | --- |
| `C1` | `T1` | Exact-match redirect URI including the port, derived from `WEBUI_PORT`; a single registered URI. | präventiv | umgesetzt | governance | [security.md](security.md) §7.7; [ADR-0010](adr/ADR-0010-rauthy-integration-for-m11.md) |
| `C2` | `T2` | `SameSite=Lax` cookie, CSRF token (`protect_from_forgery`), authentication before CSRF. | präventiv | umgesetzt | governance | `apps/frontend/lib/frontend/router.ex`, `endpoint.ex` |
| `C3` | `T3` | HttpOnly/Secure session cookie; no access or refresh token in the session or in JavaScript. | präventiv | umgesetzt | governance | `apps/frontend/lib/frontend/auth_controller.ex`, `endpoint.ex` |
| `C4` | `T4` | Session renewal after the callback; state and verifier deleted; signed cookie. | präventiv | umgesetzt | governance | `apps/frontend/lib/frontend/auth_controller.ex` |
| `C5` | `T5` | Authorization code with PKCE S256, constant-time state check, 60 s code lifetime. | präventiv | umgesetzt | governance | `apps/frontend/lib/frontend/oidc.ex`, `auth_controller.ex` |
| `C6` | `T6` | Count and back up ownerless rows, delete them, require an owner, filter history by subject. | korrigierend | umgesetzt | governance | `apps/backend/priv/repo/migrations/20261219030000_add_user_id_to_calculations.exs`; [PDR-0004](pdr/PDR-0004-m11-data-policy-and-test-user.md) |
| `C7` | `T7` | Bootstrap secrets from the environment only, gitignored and rotatable; the template holds placeholders. | präventiv | umgesetzt | governance | [security.md](security.md) §7.6; `config/env-template` |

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
