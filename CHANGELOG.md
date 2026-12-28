# Changelog

Alle nennenswerten Änderungen an diesem Projekt werden hier dokumentiert.
Das Format folgt [Keep a Changelog](https://keepachangelog.com/de/1.1.0/),
die Versionierung [Semantic Versioning](https://semver.org/lang/de/).
SemVer ist für jedes Projekt verbindlich. Versions-Tags verwenden das Format
`v` gefolgt von der Version, zum Beispiel `v0.0.0`.

## [Unreleased]

### M13 – Restart v2

#### Added

- Rebuilt Elixir umbrella under `apps/` with seven apps: `calc_proto`
  (shared `calculator.v1` gRPC contract and `CalcProto.Validation`),
  `calc_add`, `calc_sub`, `calc_mul`, `calc_div`, `backend` and `frontend`;
  all `mix.exs` files and `VERSION` carry version `0.2.0`.
- Runtime and operations artifacts: `config/config.exs`,
  `config/runtime.exs`, `config/test.exs`, `config/env-template`,
  `config/otel-collector.yaml`, `config/webui/nginx.conf`,
  `config/webui/entrypoint.sh`, `container/Containerfile`,
  `container/Containerfile.webui` and `podman-compose.yml` with `db`
  (`postgres:16.6-alpine`), `mq` (`redis:7.4.1-alpine`), `migrate`,
  `calc_*`, `backend`, `frontend`, `rauthy-init`/`rauthy:0.38.4`, `step-ca`
  (`smallstep/step-ca:0.28.1`), `webui` and `otel-collector`
  (`0.114.0`).
- Scripts `scripts/acceptance.sh`, `scripts/db-backup.sh`,
  `scripts/db-restore.sh`, `scripts/rauthy-bootstrap.sh` and
  `scripts/step-ca-init.sh`.
- Test suites on the rebuilt tree: 189 ExUnit tests (70 across `calc_proto`
  and the four `calc_*` apps, including 8 doctests; 39 in `backend`; 80 in
  `frontend`), 16 Playwright tests under `test/e2e` (`npm run acceptance`)
  and 4 Robot OIDC tests under `test/robot` (`uv run robot`, prerequisite
  `uv run rfbrowser init chromium`); `.github/workflows/ci.yml` runs
  PostgreSQL 16 and Redis 7 service containers, `mix deps.get`,
  `mix format --check-formatted`, `mix ecto.create`, `mix ecto.migrate` and
  `mix test`.
- `scripts/acceptance.sh` runs ExUnit and the Playwright suite (`test/e2e`)
  and prints one `PASS`/`FAIL` line per level.

#### Changed

- Documentation aligned with the rebuilt tree: README prerequisites, setup,
  start, test and script reference; `docs/index.md`, `docs/architecture.md`,
  `docs/testing.md`, `docs/observability.md`, `docs/quality.md`,
  `docs/security.md`, `docs/lsp.md`, `docs/task-management.md`,
  `docs/PROJECT.md`, `docs/SPECS.md` and `docs/abnahme.md` (historical note)
  reflect the actual apps, config, scripts, test layout, ports and current
  instrumentation.
- Frontend tests (`apps/frontend/test`), the Playwright suite in `test/e2e`
  and the Robot OIDC suite in `test/robot` are in the tree; `docs/testing.md`,
  `README.md`, `docs/PROJECT.md`, `docs/SPECS.md` and `docs/architecture.md`
  describe the current suites and runner commands instead of pending ones.
- Skill `project-manager-backlog` aligned with the Backlog-CLI 2.0.4 template
  of `_tpl_Project` (`ee06eb6`): it now covers records, drafts, search and
  task finalization, including the `scripts/backlog.sh` wrapper, the `--ac`
  comma rule, the project Definition of Done and the Git integration;
  `docs/skills-review.md` row updated (2026-12-28).

#### Fixed

- Review/hardening fixes from TASK-88.1.1 (initial review on `5941cc4`,
  final re-review on `d462dc7` with verdict pass):
  - owner check on `GetResult` and `Calculations.get/2` (F1);
  - runtime and compose fail closed on the `replace-me` placeholder and on
    `SECRET_KEY_BASE` shorter than 64 bytes or `LIVE_VIEW_SIGNING_SALT`
    shorter than 8 bytes (F2);
  - `step-ca` PKI created with `0700`/`0600` permissions and only the
    certificate and password file mounted into `webui` (F3);
  - all external images digest-pinned plus a root `.containerignore` (F4);
  - `Backend.Server` no longer reorders positional arguments by guessing
    operator positions (F5);
  - API errors are generic client messages while details are logged with the
    trace/correlation ID (F6);
  - non-string JSON and query values are rejected safely instead of causing
    HTTP 500 (F7);
  - regression tests for F1/F5/F6/F7 added; final run evidence in
    `docs/nachweise/TASK-88.1.1.md`.

### M2 – Concept and specifications

#### Added

- ADR-0003 (PostgreSQL as history store), ADR-0004 (Redis Streams as
  result channel) and ADR-0005 (OTel/OTLP export and rootless Podman
  compose topology), indexed in `docs/adr/README.md`.
- Host permission and model routing configuration for the Elixir project;
  `VERSION` added to `warden`'s write scope after Q1, together with the
  role hook, `docs/agents.md` and the host permissions.

#### Changed

- `docs/architecture.md` and `docs/SPECS.md` record the implemented M1
  modules and interfaces; the milestone table in `docs/PROJECT.md` matches
  the backlog, and the SPECS open questions are answered or re-scoped.
- `VERSION` and every `mix.exs` reconciled to 0.2.0 per the release plan
  (`docs/release-notes.md`); the `[0.2.0]` CHANGELOG heading added.
- The M1 handover note `docs/uebergabe.md` retired and archived.

### M3 – Repository infrastructure

#### Added

- GitHub repository settings: protected `main` (pull request required,
  force-push disabled), delete-branch-on-merge, description, topics and a
  disabled wiki.
- Pull request template, issue templates and `CODEOWNERS` under
  `.github/`, referenced from the README.
- `scripts/worktree.sh` (create/list/remove, idempotent) and extended
  `scripts/doctor.sh` checks for `gh`, the backlog wrapper, Podman and
  Mix; `gh` listed as a README prerequisite.
- Dependency and release policy: Dependabot for Hex dependencies,
  Renovate for container images, a clarified CodeQL scope,
  `scripts/release.sh` for the release flow and a tag check against the
  project version.

#### Changed

- `.github/` ownership assigned to `warden` in the role table and in the
  role-write-scope hook.
- The backlog configuration gains the `Cancelled` status, matching
  `docs/task-management.md` section 7.

### M4 – Calc core

#### Added

- `stream_data` as an umbrella test dependency and StreamData property
  tests for the four operations (Euclidean invariant, truncating division
  toward zero, operands up to 100 digits); doctests enabled.
- Validation tests for operands, limits and operators: 100-digit operands
  accepted and 101 rejected, zero operand rejected per operator, the
  division-by-zero error and signed or non-numeric input handling.
- Calculator dispatch tests: all four operators routed correctly, an
  unknown operator returns an error tuple.

#### Changed

- The four `calc_*` apps share one span and log structure
  (`calc.operator`, `calc.left`, `calc.right`, span and result log)
  without changing the arithmetic.

### M5 – Services

#### Added

- Asynchronous job lifecycle in PostgreSQL: `status`
  (`pending`/`completed`/`failed`) and `error` columns, a pending row
  inserted at acceptance with the correlation ID and status transitions
  on success and on publish failure.
- Dispatch over Erlang distribution: one node per operation, a
  configurable worker pool (default 16 workers and 128 pending jobs) and
  HTTP 503 when the queue is full.
- HTTP/JSON API: `POST /api/calculate` (202 with UUID),
  `GET /api/results/:id` (from PostgreSQL, 404 for unknown IDs),
  `GET /api/history` (last 10, newest first, `?id=` excluded) and
  `GET /api/health`, with 400/404/503 mapping.
- The four operation services deployed as named Erlang nodes
  (`calc_add`, `calc_sub`, `calc_mul`, `calc_div`) in the compose stack
  and Containerfile.
- ExUnit service acceptance tests for the API, the correlation flow, the
  503 limit and history, run against temporary PostgreSQL/Redis
  containers.

#### Changed

- `docs/architecture.md` and `docs/SPECS.md` describe the implemented API
  and status model; ADR-0006 records the status/error decision;
  `docs/PROJECT.md` shows M2-M4 complete and M5 active.
- `.formatter.exs` covers the umbrella apps, so the root formatter no
  longer skips them.

### M6 – Database, queue and collector

#### Added

- One-shot `migrate` compose service that applies all migrations before
  `backend` and `frontend` start (both wait for its successful exit); an
  empty database volume gets the full schema and a rerun is a no-op.
- History index on `(inserted_at DESC, id)` and a `status` CHECK
  constraint via a reversible migration.
- Redis stream retention: approximate `MAXLEN` of 10,000 entries, bounded
  under load; no `XREAD` consumer exists yet because the frontend reads
  PostgreSQL.
- PostgreSQL backup and restore scripts (`scripts/db-backup.sh`,
  `scripts/db-restore.sh`) with a documented restore procedure.
- Collector hardening: `memory_limiter` and `health_check` extension.
- Failure and restart acceptance tests: database or queue down returns a
  clear error without a crash, a backend restart keeps the history and
  migration idempotency is tested.

#### Changed

- Architecture, SPECS and ADR-0003/ADR-0004 updated for the migration
  lifecycle, stream retention, durability and backup; the Redis
  persistence-off and no-auth rationale is documented.

### M7 – Acceptance tests incl. E2E observability

#### Added

- FR matrix acceptance tests for FR-002 to FR-008, FR-013, FR-014 and
  FR-017 (ExUnit/StreamData with a documented seed), plus one Playwright
  run per operation.
- Trace ID exposed in the page (`<meta name="trace-id">`), forwarded by
  the client JS and readable by the E2E test.
- Backend OTel metrics: calculation counter, error counter and duration
  histogram, exported over OTLP; a test shows the counters increasing for
  a valid and an invalid request.
- Collector test sink and E2E assertions: exactly one trace carrying the
  correlation ID and log lines greppable by the UUID.
- English/German UI with Gettext and a language switch (English default,
  `?lang=de`), covered by an E2E test.

#### Changed

- The acceptance report `docs/abnahme.md` filled with the project
  parameters, AB1-AB7 status, FR matrix, execution evidence and the AB6
  vote table; the human acceptance (AB7) handed over.

#### Fixed

- The residual DBConnection checkout flake isolated and fixed (service
  readiness via `pg_isready`/`redis-cli ping` instead of port waiting);
  `scripts/acceptance.sh` trusts the `migrate` service; 10 consecutive
  green test runs documented.

### M8 – Documentation

#### Added

- ADR-0007 (the Redis result stream is consumed later), ADR-0008 (results and
  history are read from PostgreSQL through the backend) and PDR-0003 (the
  bilingual web UI), indexed in `docs/adr/README.md` and
  `docs/pdr/README.md`.

#### Changed

- `docs/abnahme.md` reconciled with the current code: the EN/DE language
  switch, the per-operation Playwright runs, and AB6 kept as pending the human
  vote.

### M11 – Authentication (Rauthy)

#### Added

- Rauthy OIDC identity provider in the compose stack
  (`ghcr.io/sebadob/rauthy:0.38.4`, PostgreSQL storage with
  `HIQLITE=false`) and a one-shot `rauthy-init` that creates its database
  role and database and renders the first-boot bootstrap JSON
  (`roles.json` with `admin`/`user`, `users.json` with the test user,
  `clients.json` with the frontend client) from the environment.
- OIDC authorization-code flow with PKCE (S256), state check and ID-token
  verification: `/auth/login`, `/auth/callback` and `/auth/logout`, with
  `subject`, `roles` and the ID token in the session (`Frontend.AuthController`,
  `Frontend.Oidc`).
- Session-cookie protection of `/api/*` and the LiveView with 401/403 guards
  (`Frontend.AuthGuard`), CSRF protection, and `SameSite=Lax`/`HttpOnly`
  cookies (`Frontend.Endpoint`).
- Per-user history: `user_id` column (the verified OIDC `sub`) with an index;
  pre-M11 anonymous rows are counted, backed up and deleted in the migration
  (E7).
- ADR-0010 and PDR-0004 for the Rauthy integration, the roles model and the
  data policy.

#### Changed

- `docs/security.md`, `docs/architecture.md`, `docs/threat-model.md` and
  `README.md` document the authentication, the auth data flow and the
  Rauthy/OIDC threats and mitigations.
- `docs/abnahme.md`: AB7.3 now references the recorded AB6 vote instead of a
  pending one.
- `config/env-template` and `podman-compose.yml` carry the Rauthy
  configuration (placeholders only, no secrets).

### M12 – gRPC instead of Erlang distribution

#### Added

- ADR-0011: gRPC replaces the Erlang distribution for internal service
  communication, indexed in `docs/adr/README.md`.
- Hook `pre-commit/090-main-commit-guard` rejects direct commits on `main`
  (message prefix `[main-commit-guard]`); merge commits from `git merge` stay
  allowed, also in a linked worktree (`MERGE_HEAD` resolved via
  `git rev-parse --git-path MERGE_HEAD`), and the `pre-push` guard is
  unchanged. A six-case bats test (`tests/unit/pre-commit-main-guard.bats`)
  covers the hook, and `docs/quality.md` lists it in the pre-commit table.
- Template alignment with `_tpl_Project`: new scripts
  `scripts/backlog-hygiene.sh`, `scripts/check-docs.sh` and
  `scripts/skills-review-check.sh`, wired as advisory checks into
  `scripts/doctor.sh`; `commit-msg/010` enforces the `Task:` trailer once
  `backlog/` exists (except `Role: backlog`), `pre-commit/050` excludes
  `.agents/`, `pre-commit/060` adds a per-role deny list (`smith` denied test
  paths) and `.cursorrules` for `warden`, `pre-push/010` accepts multi-level
  task IDs and binds branches to the active milestone; `.github/` gains
  `PULL_REQUEST_TEMPLATE.md` (renamed from `pull_request_template.md`) and
  `copilot-instructions.md`, plus the root `.cursorrules`. `docs/quality.md`,
  `docs/workflow.md`, `docs/agents.md` and `README.md` document the changes.
- Skill alignment with `_tpl_Project` (TASK-81): 27 template skills added
  (78 skills installed in total), `skills-lock.json` merged with 74 entries
  (70 template plus four project-specific: `elixir`, `elixir-antipatterns`,
  `pytest-coverage`, `rf-platynui`), the review register
  `docs/skills-review.md` created with all 78 rows, the skill-to-agent mapping
  added to `docs/agents.md`, and `scripts/skills-review-check.sh` added to
  compare the register with the lockfile.
- Documentation templates aligned with `_tpl_Project` (TASK-79):
  `docs/best-practices-code-dokumentation.md` (adapted to Elixir, ExDoc and
  `@doc`) and 13 templates under `docs/templates/` (analyse, backlog-config,
  decision, epic, frage, meilensteine, meilenstein, pdr, planung, release,
  spike, story, task), adapted to this project with `scripts/backlog.sh`
  examples and linked in `docs/index.md`.
- Template rules aligned with `_tpl_Project` (TASK-82): role and permission
  extensions require human or majority Council approval before implementation
  (`docs/workflow.md` section 7, `docs/quality.md` section 7); `docs/security.md`
  adds the skill-review rule and the `X-Forwarded-For` proxy and client-address
  rule (section 9); `docs/project-start.md` section 1 adds the GitHub
  repository settings (branch protection, delete branch on merge, Wiki off,
  description and topics).

#### Changed

- Internal service communication moved from Erlang distribution to gRPC
  (ADR-0011): `calc_proto` defines the shared `calculator.v1.Calculator` and
  `calculator.v1.Backend` services. The frontend calls the backend on port
  50051, the backend calls the calc services on 50052-50055, and the releases
  start no BEAM distribution. The correlation ID and the W3C trace context
  travel in the gRPC metadata (`x-correlation-id`, `traceparent`).
- ADR-0001 marks its Erlang-distribution transport as superseded by
  ADR-0011; the REST/JSON decision at the browser boundary stays valid.
- Sync rule for `main` (E2-2026-12-28-SYNC-REGEL): the local `main` is
  synchronized with `origin/main` regularly, at the latest at the end of an
  epic or milestone. Before a new milestone starts, `git fetch origin` and
  `git rev-list --left-right --count origin/main...main` must print `0` and
  `0` (`0<TAB>0`); otherwise pending commits go through a branch and pull
  request to `origin/main` first, then `git pull --ff-only origin main`.
  Pushing is part of the normal workflow and needs no separate human
  approval; direct pushes to `main` stay blocked by GitHub branch protection
  and `pre-push/010-prevent-main-push`. Documented in `AGENTS.md` and
  `docs/workflow.md`.
- CI workflow action references pinned to full commit SHAs (CodeQL
  `actions/unpinned-tag` alert #1): `erlef/setup-beam` and `actions/cache`
  in `.github/workflows/ci.yml`; `scripts/check-action-pins.sh` plus a new
  `lint.yml` job `Action pins` reject unpinned `uses:` references.

## [0.2.0] - 2026-12-19

### Added

- Projektkontext in `README.md`, `docs/PROJECT.md`, `SECURITY.md` sowie den
  Werkzeug- und LSP-Dokumenten eingetragen (Verteilter Taschenrechner,
  Elixir-Stack, projektlokales ElixirLS).
- Abnahme-Katalog `docs/abnahme.md` (generisch, mit Projektparametern) und
  Threat-Model-Grundgerüst `docs/threat-model.md` (STRIDE je Komponente)
  angelegt und verlinkt.
- Jede Frage, Entscheidung oder Ausnahme an den Menschen wird zusätzlich zum
  Chat als Backlog-Task mit Assignee `Mensch` angelegt (ID im Titel,
  Antwort im Task, danach geschlossen); Details in
  `docs/task-management.md` Abschnitt 9.
- Klärungspflicht vor dem Projektstart: Fragen zu Werkzeugen und Versionen
  werden gestellt statt angenommen; fehlende Werkzeuge werden gemeldet statt
  ersetzt, und offene Fragen blockieren den Start.
- ATDD-Testautomatisierung mit Robot Framework als eigenständiges Beispiel
  unter `examples/atdd-pricing/`: fachliche `.robot`-Szenarien, Keywords und
  Glue-Library, Demo-Testobjekt `pricing_demo`, eigene `pyproject.toml` und
  `uv.lock`; Doku unter `docs/robotframework-atdd.md`.
- Projektstart-Hook `.githooks/hooks/pre-commit/070-project-start` mit
  gemeinsamer Prüflogik in `scripts/lib/project-start-checks.sh`: direkte
  Prüfpunkte (Git-Repository, `backlog/`, Milestone `M1`, `gh`-Anbindung,
  LSP- und MCP-Konfiguration in `opencode.jsonc`) und Marker-Pflicht für
  nicht prüfbare Punkte unter `docs/projekt-start/`; `scripts/doctor.sh`
  meldet denselben Stand im Abschnitt `== Projektstart ==`; Doku in
  `docs/project-start.md` Abschnitt 1.
- Wrapper `scripts/backlog.sh`, der `backlog` stets im Haupt-Checkout ausführt,
  und Hook `pre-commit/080-backlog-worktree`, der Commits ablehnt, die
  `backlog/` aus einem verknüpften Worktree stagen; Doctor-Hinweis dazu.
- `SECURITY.md` mit Meldeweg für Sicherheitslücken angelegt; die Rollen
  `documenter` und `chronicler` (Rolle `governance`) pflegen sie.
- Votum-Vorlage `docs/templates/votum.md` ergänzt, auf die der Judge-Skill
  verweist; im Index und in der Anker-Kette verlinkt.
- Eingeschränkte Shell für `documenter` und `chronicler` (nur `git add` und
  `git commit`) in `docs/agents.md` Abschnitt 3 dokumentiert.
- Meilenstein-Abschluss als eigenes Verfahren dokumentiert:
  `docs/post-finish.md` beschreibt den automatischen Abschlusslauf ab M2
  mit eigenem Agenten-Preset, acht gleichrangigen Epics und der Behandlung
  von Befunden (Blocker als Nachtrag-Task, jede Entscheidung als ADR plus
  Backlog-Task).
- M1 Walking Skeleton als Elixir-Umbrella: `frontend` (Phoenix-LiveView-Web-UI
  und HTTP-Endpoint), `backend` (Job-Annahme, Validierung, begrenzter
  Worker-Pool, PostgreSQL-Persistenz, Redis-Stream) sowie die Rechendienste
  `calc_add`, `calc_sub`, `calc_mul` und `calc_div`.
- Ende-zu-Ende-Pfad von der Web-UI über Erlang-Distribution
  (`Frontend.BackendClient` → `Backend.Server`) zu den `calc_*`-Diensten,
  Persistenz in der Tabelle `calculations` und Veröffentlichung in Redis; die
  UUIDv4-Korrelations-ID ist der Idempotenzschlüssel.
- Laufzeitkonfiguration `config/runtime.exs` aus Umgebungsvariablen
  (`config/env-template`): Datenbank, Redis, Web-Port `PORT` (Default 8090),
  Erlang-Distribution und OTLP-Endpunkt.
- Ecto-Migration `calculations` unter `apps/backend/priv/repo/migrations/`.
- **Deploy:** Compose-Stack `podman-compose.yml` mit PostgreSQL 16, Redis 7
  und dem OpenTelemetry-Collector (gepinnte Images, read-only RootFS, tmpfs,
  `no-new-privileges`, `cap_drop` wo möglich); als Host-Port wird nur die
  Web-UI auf Loopback veröffentlicht.
- **Observability:** OpenTelemetry-Instrumentierung für Frontend, Backend und
  `calc_*` mit OTLP/gRPC-Export, W3C-Trace-Propagation (`traceparent`) über
  die Erlang-Distribution und Korrelations- beziehungsweise Trace-ID in den
  Logzeilen (`Logger.metadata`); Collector-Konfiguration
  `config/otel-collector.yaml` (OTLP-Empfang, Debug-Exporter).

### Changed

- Kontext-Disziplin des Orchestrators in `AGENTS.md` §0 verankert
  (kleine Ausgaben, Delegation, externes Gedächtnis, knapper Bus) und
  in `docs/communication.md` Abschnitt 1 beschrieben.
- Council in `AGENTS.md` verankert und in `docs/communication.md`,
  `.agents/skills/agent-bus/SKILL.md` und `docs/agents.md` beschrieben.
- Council-Votum auf Mehrheit umgestellt: ein Mehrheits-Votum gilt als
  Antwort des Menschen; bei Gleichstand oder 0 Voten entscheidet der
  Mensch (`AGENTS.md` Abschnitt 4, `docs/agents.md`).
- Hooks gehärtet: Bash-4.4-Gate für `020-hygiene` und `060-role-write-scope`,
  temporäre Dateien unter `.tmp/`, Sicherung fremder Hooks vor dem Ersetzen,
  Ableitung der Hook-Typen aus vorhandenen Verzeichnissen und Prüfung der
  installierten Einträge.
- Schreibpfade von `smith` und `warden` erweitert und das Schreiben von
  Manifesten unter `tests/` durch `prover` gesperrt; `pre-push/010` lässt
  zusätzlich `backlog/<JJJJ-MM-TT>` als Branch-Muster zu.
- Hook-Dokumentation korrigiert und den Backlog-Ablauf über den täglichen
  Branch in Workflow- und Task-Management-Dokumentation ergänzt.
- Doku präzisiert: `backlog`-CLI löst das Projekt per Aufwärtssuche vom
  cwd auf; Worktree-Falle und Verweis auf `scripts/backlog.sh` in
  `docs/workflow.md` und `docs/task-management.md`.
- AGENTS.md: Orchestrator darf ausschließlich Git-Befehle ausführen;
  `.bus/**` als Schreibbereich (Laufzeitzustand); Terminologie
  Votum/Subagent/Meilenstein; Bus-Details verweisen auf
  `docs/communication.md`.
- Doku: Gate-Kette mit Dokumentations-Gate angeglichen; Terminologie
  vereinheitlicht; `docs/communication.md` neu; README-Hook-Texte gestrafft;
  SemVer nur noch in `docs/workflow.md` normativ.
- `warden` darf `.github/workflows/` schreiben (Berechtigung und
  Rollen-Hook); die Tabelle in `docs/workflow.md` Abschnitt 7 ergänzt das.
- `governance` darf `CLAUDE.md` schreiben.
- `orchestrator` darf zusätzlich die Codemap-Dateien `.slim/codemap.json`,
  `codemap.md` und `*/codemap.md` schreiben (Host-Berechtigungen und
  Rollen-Hook); die Tabelle in `docs/workflow.md` Abschnitt 7 ergänzt das.
- `orchestrator` darf in der Shell neben Git-Befehlen das Codemap-Skript
  (`codemap.mjs`) ausführen, damit die Codemap autonomer aktualisiert werden
  kann; die Schreibhoheit für die Codemap-Dateien bleibt unverändert.
- Agenten-Übersicht `docs/agents.md` angelegt, Rollen-Tabelle aus
  `docs/workflow.md` §7 dorthin migriert, Verweise nachgezogen.
- Threat-Model-Grundgerüst `docs/threat-model.md` um Zieltyp/Ziel,
  Triage und Begründung in der STRIDE-Tabelle, eine Tabelle
  „Gegenmaßnahmen“ mit stabilen `C`-IDs, Restbewertung, Entscheidung und
  Review-Datum bei den Restrisiken sowie einen Abschnitt „Annahmen“
  ergänzt (Anlehnung an precogly).
- Agenten-Katalog in `docs/agents.md` um die Beschreibungen von `fixer`,
  `explorer`, `oracle`, `observer` und `designer` aus der
  Host-Agentenkonfiguration ergänzt.
- Task-Status-Vokabular um `Cancelled` ergänzt (`docs/task-management.md`
  Abschnitt 7): gilt für abgebrochene Spikes, überholte Fragen und ersetzte
  Tasks, verlangt einen Begründungskommentar und zählt nicht als erledigt;
  die Statusliste wird nach `backlog init` in `backlog/config.yml` gepflegt.
- Spikes werden immer geschlossen: `Done` mit beantworteter Ausgangsfrage und
  festgehaltener Decision oder `Cancelled` bei fehlender brauchbarer Antwort,
  überschrittener Zeitbox oder überholter Frage.
- GitHub ist Pflicht: `main` liegt auf GitHub, jeder Pull Request gegen `main`
  läuft über GitHub (`gh pr create` / `gh pr merge`); die
  Repository-Sichtbarkeit (öffentlich oder privat) wird beim Projektstart
  erfragt.
- PR-Ablauf in `docs/workflow.md` vervollständigt: `gh pr checks --watch`
  wartet die Checks vor dem Merge ab, und das Nachziehen von `main` nutzt
  `git pull --ff-only`.
- Troubleshooting-Hinweis in `docs/quality.md`: Bei einem MegaLinter-
  Cache-Fehler den Commit genau einmal wiederholen; wiederholtes Scheitern
  ist ein echter Befund.
- `git add` und `git commit` für `smith`, `prover` und `warden` freigegeben;
  alle übrigen Git-Schreibbefehle (`push`, `merge`, `rebase`, `reset`,
  `restore`, `stash`, `checkout`, `apply`, `worktree`, `branch`) bleiben
  gesperrt (`docs/agents.md` Abschnitt 3).
- README um den Abschnitt „Running locally" (Startbefehl, Datenbank-Migration,
  Web-Port) und einen Abschnitt „Observability" (OTLP-Endpunkt,
  Collector-Service, Korrelations-ID in Logs) ergänzt.

### Fixed

- Der Modellkonfigurations-Validator berücksichtigt jetzt auch Marketplace-
  und benutzerdefinierte Agents. Agents ohne Modell werden als Warnung
  ausgegeben; `--strict` beendet den Validator nur dann mit Status 1, wenn
  ein Agent kein Modell hat. Andere Warnungen blockieren nicht; ohne
  `--strict` bleibt der Status 0.
- `pyproject.toml` der Wurzel trägt als Paketnamen einen gültigen Platzhalter
  (`projektname`) statt eines ungültigen Template-Platzhalters. Der bisherige
  Wert war kein gültiger Paketname nach PEP 508, sodass `uv` bei jedem projektlesenden
  Aufruf abbrach — auch in Unterprojekten wie `examples/atdd-pricing`, weil es
  die Wurzel-`pyproject.toml` mitliest.

*Hinweis: M1 ist ein Minor-Release (M0: 0.1.0). Die Versionsquelle `VERSION`
und alle `mix.exs` tragen 0.2.0; die Herleitung der Version beschreibt
`docs/release-notes.md`. Der Tag `v0.2.0` wird im Release-Schritt nach dem
Merge gesetzt.*

<!-- Das Projekt ergänzt hier seine Vergleichslinks, sobald es ein Remote gibt:
    [Unreleased]: https://example.com/compare/v1.0.0...HEAD -->
