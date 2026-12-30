# Architecture Decision Records (ADR)

[README](../../README.md) → [docs/index.md](../index.md) →
[architecture.md](../architecture.md) → **adr/README.md**

Dieses Verzeichnis enthält die Architecture Decision Records (ADRs) des Projekts.

## Zweck

ADRs dokumentieren wichtige Architektur- und Technologieentscheidungen
nachvollziehbar: Kontext, Entscheidung, Konsequenzen und Alternativen.

## Task-Pflicht

Ein ADR entsteht nie ohne Task. Sobald `backlog/` initialisiert ist, braucht
jeder ADR einen **eigenen Task vom Typ `decision`**, der den Record über
`--doc` verlinkt; der Record nennt die Task-ID zurück. Solange es kein
initialisiertes Backlog gibt (Pre-Projekt), entfällt die Task-ID, und der Pull
Request ist der Nachweis. Ab Projektstart gilt die Task-Pflicht ohne Ausnahme.
Siehe [Task-Management](../task-management.md) und
[Grundprinzipien](../principles.md).

## Namenskonvention

```text
ADR-NNNN-{{kurztitel}}.md
```

- `NNNN` vierstellig und fortlaufend (ADR-0001, ADR-0002, ...).
- `{{kurztitel}}` in kebab-case.
- Nur Buchstaben, Ziffern und `-`.

## Status-Werte

| Status | Bedeutung |
|--------|-----------|
| `proposed` | Vorschlag, noch nicht entschieden |
| `accepted` | angenommen und gültig |
| `rejected` | abgelehnt |
| `deprecated` | veraltet, aber noch referenziert |
| `superseded` | durch eine neuere ADR ersetzt (Verweis angeben) |

## Vorlage

Neue ADR-Datei anhand dieser Vorlage anlegen:

````markdown
# ADR-NNNN: {{titel}}

## Datum und Autor

- **Datum:** {{YYYY-MM-DD}}
- **Autor:** {{Name oder Rolle}}

## Task-ID

`{{task-id}}`

## Status

`proposed`

## Kontext

{{warum-ist-eine-entscheidung-noetig}}

## Entscheidung

{{entscheidung}}

## Konsequenzen

- Positiv: {{positive-konsequenzen}}
- Negativ: {{negative-konsequenzen}}
- Risiken: {{risiken}}

## Alternativen

- {{alternative}} — verworfen, weil {{grund}}

## Referenzen

- {{referenzen}}
````

## Index

| ADR | Titel | Status |
|-----|-------|--------|
| [ADR-0001](ADR-0001-rest-frontend-erlang-distribution.md) | REST/JSON at the edge, Erlang distribution inside | `accepted` |
| [ADR-0002](ADR-0002-auth-at-m11-rauthy.md) | Authentication at M11 with Rauthy | `accepted` |
| [ADR-0003](ADR-0003-postgresql-history-store.md) | PostgreSQL as history store | `accepted` |
| [ADR-0004](ADR-0004-redis-streams-result-channel.md) | Redis Streams as the result channel | `accepted` |
| [ADR-0005](ADR-0005-otel-otlp-and-compose-topology.md) | OTel/OTLP export and the rootless Podman compose topology | `accepted` |
| [ADR-0006](ADR-0006-calculation-status-and-errors.md) | Calculation status and errors on the row | `accepted` |
| [ADR-0007](ADR-0007-consume-redis-stream-later.md) | Consume the Redis result stream later | `accepted` |
| [ADR-0008](ADR-0008-frontend-reads-postgresql-via-backend.md) | Results and history are read from PostgreSQL through the backend | `accepted` |
| [ADR-0009](ADR-0009-keep-synchronous-rpc-result-delivery.md) | Keep the synchronous RPC result delivery | `accepted` |
| [ADR-0010](ADR-0010-rauthy-integration-for-m11.md) | Rauthy integration for M11 authentication | `accepted` |
| [ADR-0011](ADR-0011-grpc-replaces-erlang-distribution.md) | gRPC replaces the Erlang distribution for internal service communication | `accepted` |
| [ADR-0021](ADR-0021-task-92.1.4-evidence-bound-rerun.md) | One-time evidence-bound restart-test rerun | `accepted` |

## Prozess

1. Feature-Branch erstellen (siehe [AGENTS.md](../../AGENTS.md)).
2. Neue ADR-Datei aus der Vorlage anlegen.
3. Die Task-ID des auslösenden Tasks in der Record-Datei nennen. Der Task hat
    den Typ `decision` und verlinkt die Datei über `--doc`.
4. Hier im Index eintragen und ggf. in
    [architecture.md](../architecture.md) verlinken.
5. Pull Request öffnen und mergen.
