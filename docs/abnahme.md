# Abnahme-Katalog

[README](../README.md) → [docs/index.md](index.md) → **abnahme.md**

Dieser Katalog ist der generische Abnahme-Katalog für Projekte aus dieser
Vorlage. Er benennt die Kriterien, an denen ein Projekt abgenommen wird.
Projektspezifische Werte stehen als Platzhalter `{{…}}` im Text und werden
in der [Parametertabelle](#projektparameter) am Ende dieses Dokuments mit
ihrer Bedeutung und einem Beispiel aus der Instanz „Verteilter
Taschenrechner“ aufgeführt. Die Beispiele sind nur eine Instanz; jedes
Projekt füllt die Platzhalter mit seinen eigenen Werten aus.

Ergänzend gelten das [Testkonzept](testing.md) für Auswahl, Ablauf und
Nachweise der Tests sowie das [Threat-Model](threat-model.md) für die
Sicherheitsbetrachtung aller Architektur-Bestandteile.

## AB1 – Funktionale End-to-End-Durchläufe

- **AB1.1** Je Funktion der fachlichen Domäne gibt es einen Durchlauf über
  Playwright (Beispiel „Verteilter Taschenrechner“: die vier
  Grundrechenarten). Die Eingaben werden zufällig aus `{{wertebereich}}`
  gezogen; der Seed wird dokumentiert.
- **AB1.2** Je Durchlauf: `{{einstiegspunkt}}` abrufen, Operation auslösen,
  Ergebnis anzeigen, Historie prüfen.
- **AB1.3** Das Soll-Ergebnis wird unabhängig berechnet und mit dem
  Ist-Ergebnis verglichen.
- **AB1.4** Nachweis je Durchlauf: Eingaben, Soll/Ist, TraceID.

## AB2 – Trace- und Kontext-Propagierung

- **AB2.1** Genau ein Trace je vollständigem Durchlauf über die Kette
  `{{komponentenkette}}`, inklusive `{{externe Systeme}}`.
- **AB2.2** Die TraceID wird am Einstiegspunkt in die HTML-Antwort
  eingebettet (Tag `{{html-tag}}`) und vom Browser-JS für alle Requests
  übernommen.
- **AB2.3** Jeder Request der `{{weboberfläche}}` läuft unter dieser
  TraceID.
- **AB2.4** Eine neue fachliche Transaktion löst eine neue TraceID aus –
  je Session/Tab; danach trägt kein Request mehr die alte ID.
- **AB2.5** Der Trace ist vollständig: alle Spans sind verbunden, es gibt
  keine Waisen und keinen Bruch zwischen den Komponenten.

## AB3 – Observability

- **AB3.1** Traces, Metriken und Logs werden per OTLP erfasst und
  übertragen.
- **AB3.2** Fachdaten-Metriken: Nutzung je Operation, Durchlaufzeiten
  inklusive p50/p95/p99.
- **AB3.3** Health-Metriken: `{{health-endpunkte}}` der Services sowie
  vergleichbare Endpunkte von DB und MQ.
- **AB3.4** Performance-Metriken der Infrastrukturkomponenten
  (`{{infrastruktur}}`).
- **AB3.5** Logs und Metriken sind über die TraceID mit dem Trace
  korreliert.

## AB4 – Dokumentation vollständig

- **AB4.1** Jede der folgenden Positionen existiert, ist aktuell und aus
  [docs/index.md](index.md) verlinkt: Ziel, Plan, Konzept, ADR + PDR,
  Architektur inklusive Zeichnungen (Infrastruktur + Services),
  Prozess-Beschreibung, Komponenten-Beschreibung, Datenfluss-Diagramm,
  Security-Architektur, Threat-Model für alle Architektur-Bestandteile.
- **AB4.2** Jede Position nennt `{{projekt-spezifische Ergänzungen}}`.
- **AB4.3** Das Threat-Model deckt jede Komponente aus
  [architecture.md](architecture.md) ab (siehe
  [threat-model.md](threat-model.md)).

## AB5 – Keine offenen Punkte

- **AB5.1** Es gibt keine offenen Befunde, Prüfpunkte oder Auflagen in
  Reviews und im Backlog.
- **AB5.2** Abgrenzung als Tabelle:

  | Zählung | Fälle |
  | --- | --- |
  | Zählt als offen | offener Befund (`F`) aus einem Review; offene Auflage (`A`) aus einem Votum; nicht abgehakte Abnahmekriterien eines Tasks; Task `Blocked` oder mit offener Rückfrage; `TODO`/`FIXME` im produktiven Code ohne verknüpften Task; fehlgeschlagener Check (rote Tests, Lint-Fehler) |
  | Zählt nicht als offen | nicht-blockierender Linter-Hinweis (Warnung/Stil), der dokumentiert ist; bewusst akzeptierte Ausnahme mit Begründung und Referenz; Idee/Nice-to-have ohne Befund-Status |

- **AB5.3** Ein Punkt ist geschlossen, wenn er behoben oder ausdrücklich
  als akzeptiert dokumentiert ist (wer, warum, Referenz). Stille
  Ausnahmen zählen nicht.

## AB6 – Council-Bewertung und Freigabe

- **AB6.1** Judge, Paladin, Skeptic und `governance` (documenter,
  chronicler) bewerten AB4; die Freigabe wird als Votum dokumentiert.

## AB7 – Menschlicher Abnahmetest

- **AB7.1** Ein Mensch führt `{{abnahmeszenario}}` selbst durch.
- **AB7.2** Er prüft `{{zu prüfende Vorgabe}}` in `{{werkzeug}}`
  (Beispiel: TraceID-Vorgabe in Otel-TUI).
- **AB7.3** Das Ergebnis (bestanden / Befunde) wird dokumentiert.

## Projektparameter

| Platzhalter | Bedeutung | Beispiel (Verteilter Taschenrechner) |
| --- | --- | --- |
| `{{anzahl}}` | Anzahl der Durchläufe je Funktion bzw. der Operationen | 4 |
| `{{operationsliste}}` | Liste der fachlichen Operationen | Addition, Subtraktion, Multiplikation, Division |
| `{{wertebereich}}` | Wertebereich der zufällig gezogenen Eingaben | ganze Zahlen 1–100 |
| `{{einstiegspunkt}}` | Einstiegspunkt, der je Durchlauf abgerufen wird | `{{einstiegspunkt}}` (projektbezogen auszufüllen) |
| `{{komponentenkette}}` | Kette der Komponenten je vollständigem Durchlauf | Playwright → Nginx → Browser-JS → Frontend → Backend → Micro-Services → DB/MQ |
| `{{externe Systeme}}` | In den Durchlauf einbezogene externe Systeme | `{{externe Systeme}}` (projektbezogen auszufüllen) |
| `{{weboberfläche}}` | Weboberfläche, deren Requests unter der TraceID laufen | WebUI |
| `{{html-tag}}` | HTML-Tag, in den die TraceID eingebettet wird | `{{html-tag}}` (projektbezogen auszufüllen) |
| `{{health-endpunkte}}` | Health-Endpunkte der Services | `{{health-endpunkte}}` (projektbezogen auszufüllen) |
| `{{infrastruktur}}` | Infrastrukturkomponenten mit Performance-Metriken | Nginx, DB, MQ, OTel-Collector |
| `{{abnahmeszenario}}` | Szenario des menschlichen Abnahmetests | `{{abnahmeszenario}}` (projektbezogen auszufüllen) |
| `{{zu prüfende Vorgabe}}` | Vorgabe, die der Mensch im Werkzeug prüft | TraceID-Vorgabe |
| `{{werkzeug}}` | Werkzeug für die menschliche Prüfung | Otel-TUI |
| `{{projekt-spezifische Ergänzungen}}` | Projektspezifische Ergänzungen je Dokumentationsposition | `{{projekt-spezifische Ergänzungen}}` (projektbezogen auszufüllen) |
