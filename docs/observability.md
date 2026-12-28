# Observability-Konzept

[README](../README.md) → [docs/index.md](index.md) → **observability.md**

## 1. Zweck und Geltungsbereich

Dieses Dokument legt verbindlich fest, wie ein Projekt Laufzeitverhalten
beobachtbar macht und Telemetrie für Betrieb, Fehlersuche und Tests nutzt.
Es ergänzt den [Dokumentations-Index](index.md). Die konkrete Auswahl von
Signalen, Exportweg, Backend und Verantwortlichen wird in der
[Architekturdokumentation](architecture.md) festgehalten.

## 2. Die drei Signale

### Traces

Traces beantworten, welche Schritte ein Ablauf durchlaufen hat, wie sie
zusammenhängen und wo Zeit oder Fehler angefallen sind. Traces sind Pflicht,
wenn ein relevanter Ablauf mehrere Komponenten oder externe Schnittstellen
durchquert und ohne Ablaufzusammenhang nicht zuverlässig untersucht werden
kann.

### Metriken

Metriken beantworten, wie sich Mengen, Raten und Laufzeiten über die Zeit
entwickeln. Beispiele sind Fehlerhäufigkeit und Antwortdauer.
Sie sind Pflicht, wenn ein Projekt Verfügbarkeit, Kapazität oder vereinbarte
Serviceziele beurteilen oder zeitnah auf relevante Abweichungen reagieren muss.

### Logs

Logs beantworten, welches konkrete Ereignis oder welcher Fehler aufgetreten
ist und welche zulässigen Kontextinformationen dafür relevant sind.
Strukturierte Logs sind Pflicht für Komponenten mit Laufzeitverhalten, das
Betrieb oder Fehlersuche nachvollziehen müssen.

Die Projektentscheidung kann Signale ergänzen oder begründet einschränken.
Pflichtsignale und Zuständigkeiten müssen nachvollziehbar festgehalten sein;
die Signalarten ersetzen einander nicht.

## 3. Instrumentierungspflicht

Neue Komponenten mit externer Schnittstelle werden ab Projektstart
instrumentiert. Die Instrumentierung muss die für den jeweiligen Ablauf
relevanten Signale und Fehlerzustände erkennbar machen, ohne vertrauliche
Inhalte offenzulegen.

Kein Signal bleibt ohne benannte verantwortliche Rolle oder Person. Die
Verantwortung für Erzeugung, Export, Pflege und Reaktion wird in der
Architekturdokumentation oder einer dort verlinkten Betriebsdokumentation
festgehalten.

## 4. Standard und Exportweg

OpenTelemetry ist der Standard für Erzeugung und Export von Telemetrie;
OTLP ist der vorgesehene Exportweg. Ein Collector dient als
Entkopplungspunkt zwischen instrumentierten Komponenten und nachgelagerten
Systemen. Er ermöglicht, Exportziele und Verarbeitung unabhängig von der
Anwendung zu konfigurieren.

Backends sind optional und werden pro Projekt entschieden. Beispiele sind
ein System zur Trace-Suche, eine Metrikplattform oder ein Logsuchdienst.
**Kein bestimmtes Backend ist Pflicht.** Gewählte Signale, Exportweg,
Backend und Verantwortliche werden in `docs/architecture.md` eingetragen.

## 5. Strukturierte Logs

Jeder strukturierte Logeintrag enthält mindestens:

- Zeitstempel,
- Level,
- Komponente,
- Korrelations-ID.

Secrets und personenbezogene Daten dürfen nicht in Logs geschrieben werden.
Fehlerkontext ist auf die für Diagnose und Betrieb erforderlichen,
freigegebenen Informationen zu begrenzen. Falls ein Wert vertraulich sein
könnte, wird er nicht protokolliert.

## 6. Korrelation

Trace-ID und Korrelations-ID verbinden Ereignisse über Komponenten hinweg.
Logs enthalten die zugehörige Trace-ID, sofern ein Trace existiert. Metriken
werden ebenfalls mit dem Ablauf korrelierbar gemacht, etwa über einen
Trace-Kontext oder Metrik-Exemplare. Trace-IDs sollen dafür nicht als
hoch-kardinale Metrikdimension verwendet werden.

Die Korrelation muss ermöglichen, einen Fehler in Logs und Metriken einem
Ablauf zuzuordnen, ohne unnötige oder personenbezogene Daten zu übertragen.

## 7. Observability-Driven-Testing

Observability-Driven-Testing behandelt erzeugte Telemetrie als Prüfgröße.
Solche Tests sind erst sinnvoll, wenn die zu prüfende Instrumentierung und
der Collector eingerichtet sind.

### Metriken und Logs als Testausgabe

Ein Test führt einen festgelegten Ablauf aus, liest die dafür exportierten
Metriken und Logs aus und prüft fachlich relevante Erwartungen. Beispiel:
Ein Test löst eine ungültige Anfrage aus und prüft, dass die erwartete
Fehlermetrik erhöht wurde und ein strukturierter Logeintrag mit passender
Komponente und Korrelations-ID vorliegt.

### Trace-Based-Testing

Ein Test führt einen Ablauf aus und prüft den erzeugten Trace auf erwartete
Abschnitte, Status und Zusammenhang. Beispiel: Ein Test durchläuft eine
Anfrage über zwei Komponenten und prüft, dass der Trace beide Abschnitte
enthält, sie derselben Ablauf-ID zugeordnet sind und ein absichtlich
ausgelöster Fehler als Fehlerstatus sichtbar ist.

### End-to-End-Tests über OTel

Ein E2E-Test kann zusätzlich zur Testausgabe die erzeugte Telemetrie prüfen.
Der Ablauf: Ein Playwright-Skript wird per Bash aufgerufen, steuert die WebUI
(nginx) und erzeugt dabei Telemetrie, die über den otel-MCP abgefragt und
ausgewertet wird. So lässt sich der Weg vom Aufruf über Playwright und die
WebUI bis zur Instrumentierung nachvollziehen.

Hilfreiche Werkzeuge:

- [playwright-opentelemetry](https://github.com/endformdev/playwright-opentelemetry)
- [opentelemetry-shell](https://github.com/krzko/opentelemetry-shell)

Beide Beispiele sind werkzeugneutral. Ein Projekt legt fest, wie Testläufe
Telemetrie isolieren, abrufen und nach dem Test bereinigen.

## 8. Lokaler Debug- und Teststack

Für lokale Fehlersuche oder Telemetrietests kann ein Projekt einen lokalen
Collector und optional ein Backend betreiben. Der Collector erhält die
Telemetrie über den vorgesehenen Exportweg und leitet sie an ein lokales
Backend oder einen kontrollierten Testempfänger weiter. Das Backend bleibt
optional.

Das Projekt dokumentiert den Start, die Konfiguration, den Zugriff und das
Beenden dieses Stacks mit seinen gewählten Werkzeugen. Podman oder Docker
können als Laufzeit dienen, sind aber keine Voraussetzung. Die Anleitung
verwendet Platzhalter wie `{{collector-start}}` und
`{{backend-start-optional}}`, bis das Projekt konkrete Befehle festlegt.

## 9. SLOs und Alerts

Ein Projekt sollte Serviceziele (SLOs) definieren, sobald Verfügbarkeit,
Latenz oder Zuverlässigkeit für Nutzer oder Betrieb verbindlich beurteilt
werden muss. Ein SLO benennt Messgröße, Ziel, Betrachtungszeitraum und
Verantwortung.

Jeder Alert benennt eine zuständige Reaktion und den nächsten
Handlungsschritt. Ein Alert ohne benannte Reaktion ist wertlos und soll nicht
als betriebliche Absicherung gelten.

## 10. Nachweis in den Gates

Vor einem Merge wird nachgewiesen, dass:

- neue Komponenten mit externer Schnittstelle gemäß Abschnitt 3
  instrumentiert sind,
- Logs keine Secrets oder personenbezogenen Daten enthalten,
- Telemetrie in Tests ausgewertet wird, wenn der Task dies verlangt,
- die für den Task geforderten Prüfungen erfolgreich waren.

Der Nachweis enthält die ausgeführten Befehle, Exit-Codes und relevante
Ausgabe beziehungsweise einen dauerhaften Verweis auf das Ergebnis. Die
allgemeinen Gate-Nachweise stehen in
[Projektstart](project-start.md#6-task-abschluss-und-nachweise);
Testkonventionen und Testnachweise beschreibt das
[Testkonzept](testing.md).

## 11. Database backup and restore

The PostgreSQL data of the compose stack is backed up and restored with two
scripts:

- `scripts/db-backup.sh` runs
  `pg_dump --format=custom` inside the running `db` container and writes a
  timestamped `<database>-<UTC timestamp>.dump` file on the host. The
  absolute path of the written file is printed on stdout, progress goes to
  stderr.
- `scripts/db-restore.sh` feeds such a dump to
  `pg_restore --clean --if-exists` inside the same container. It is
  destructive (objects from the dump are dropped and recreated), refuses to
  run on a non-interactive stdin without `--yes`, and asks for confirmation
  otherwise. Stop `backend` and `frontend` first so open connections cannot
  block the drops.

The default backup directory is `<repo>/.tmp/db-backups/`, which is
git-ignored (`.gitignore`); `--dir` overrides it. Both scripts find the
database container through the compose service label
`io.podman.compose.service=db`, falling back to a container named `*_db_1`,
and accept `--container`, `--database` and `--user` overrides.

## 12. Current project state (M13 Restart v2)

What the rebuilt tree actually implements:

- **Configuration:** `config/runtime.exs` sets `:opentelemetry` with
  `traces_exporter`, `metrics_exporter` and `logs_exporter` all to `:otlp`,
  `otlp_protocol: :grpc`, endpoint from `OTEL_EXPORTER_OTLP_ENDPOINT` (default
  `http://localhost:4317`; compose uses `http://otel-collector:4317`) and
  `span_processor: :batch`. `OTEL_SERVICE_NAME` sets the per-app name; compose
  sets it to `frontend`, `backend`, `calc_add`, `calc_sub`, `calc_mul`,
  `calc_div` or `migrate`.
- **Instrumented today:** only the frontend has the OpenTelemetry dependencies
  (`opentelemetry`, `opentelemetry_api`, `opentelemetry_exporter`,
  `opentelemetry_phoenix`). `Frontend.Telemetry.setup/0` copies the exporter
  settings and installs Phoenix instrumentation; `Frontend.Trace` starts the
  `frontend.request` span per request and exposes the W3C `traceparent`;
  `Frontend.BackendClient` wraps each gRPC call in a `frontend.backend_call`
  span and sends `x-correlation-id` and `traceparent` in the gRPC metadata.
- **Logs:** `config/config.exs` formats console logs as
  `$time [$level] $metadata$message` with metadata `component`,
  `correlation_id`, `trace_id` and `request_id`. `Backend.Telemetry`
  puts the correlation ID and trace ID into Logger metadata for the worker;
  the backend and `calc_*` apps have no OTel exporter dependency and emit no
  OTel log records. Logs are not JSON.
- **Backend and calc services:** they forward `traceparent` and the
  correlation ID (`Backend.Telemetry`, `Backend.Calculator`), but have no OTel
  spans or metric instrumentation in this rebuild yet.
- **Collector and commands:** `config/otel-collector.yaml` receives OTLP gRPC
  on 4317 and HTTP on 4318, applies `memory_limiter` (256 MiB limit, 64 MiB
  spike) and `batch`, exports via `debug`, and exposes `health_check` on
  13133. The compose service publishes no host port. Start it with
  `podman-compose up -d otel-collector`, follow its output with
  `podman-compose logs -f otel-collector`, and stop it with
  `podman-compose stop otel-collector`.
