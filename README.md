# Verteilter Taschenrechner (Distributed Calculator)

[![CI](https://github.com/mc-chaos/Verteilter-Taschenrechner-Elixir/actions/workflows/ci.yml/badge.svg)](https://github.com/mc-chaos/Verteilter-Taschenrechner-Elixir/actions/workflows/ci.yml)

A distributed integer calculator on the BEAM: an Elixir umbrella with a
Phoenix LiveView frontend, one service per arithmetic operation, PostgreSQL
persistence and Redis Streams. It is a learning and reference project that
shows a small distributed system end to end.

## Purpose

The project demonstrates how a small distributed system is split into web,
queue, worker and persistence parts, and how it stays observable and testable
while doing so. It is aimed at developers learning Elixir, OTP and
distributed-system patterns. The behavior is specified in
[docs/SPECS.md](docs/SPECS.md); the architecture is described in
[docs/architecture.md](docs/architecture.md).

## Prerequisites

- Git
- GitHub CLI `gh`, authenticated (`gh auth login`) for pull requests
- Bash ≥ 4.0 (the hooks use `mapfile`; macOS ships 3.2 by default). The hooks
  `pre-commit/020-hygiene` and `pre-commit/060-role-write-scope` require
  Bash ≥ 4.4 (because of `mapfile -d`); the other hooks run from Bash 4.0.
- Node.js (only for the visual companion of the `brainstorming` skill)
- Python ≥ 3.9 (only for the `omoslim-free-model-config` skill)
- Elixir 1.20.5 with OTP 27 (the root `mix.exs` requires Elixir `~> 1.20`)
- PostgreSQL 16 and Redis 7 for the ExUnit suite (locally on `localhost:5432`
  and `localhost:6379`, or provided by the compose stack / CI services)
- rootless Podman with `podman-compose` (stack and helper scripts)

## Setup

Clone the repository and install the Git hooks (after a fresh clone they are
not installed):

```bash
git clone https://github.com/mc-chaos/Verteilter-Taschenrechner-Elixir.git
cd Verteilter-Taschenrechner-Elixir
bash .githooks/autohook.sh install
```

The repository ships placeholders only in `config/env-template`. Copy it to
your untracked local environment file and fill in real values there:
`.env` at the project root is read by `podman-compose`;
`config/local-secrets.conf` is ignored by Git and used for a Mix run. Never
commit secrets.

Mix commands use the project-local Mix installation:

```bash
MIX_HOME=$PWD/.tools/mix mix hex.info
```

The Elixir language server (ElixirLS) is installed project-locally under
`.tools/elixirls/` and started with:

```bash
.tools/elixirls/language_server.sh --stdio
```

See [docs/lsp.md](docs/lsp.md) and [docs/tools.md](docs/tools.md) for details.

## Running locally

The stack runs with rootless Podman and `podman-compose` under the compose
project `verteilter-taschenrechner-elixir`.

1. Initialize the internal certificate authority once and export its root
   certificate:

   ```bash
   bash scripts/step-ca-init.sh
   ```

   This creates the git-ignored PKI under `secrets/step-ca/` and copies the
   public root to `certs/root_ca.crt`. It is safe to re-run. Trust
   `certs/root_ca.crt` in the browser and with `curl --cacert`; never disable
   certificate verification.

2. Configure the environment. Copy `config/env-template` to `.env` at the
   project root for `podman-compose` (and optionally to
   `config/local-secrets.conf` for a Mix run). Fill in real local values only
   in the copy; never commit secrets. For a real session cookie,
   `SECRET_KEY_BASE` must be at least 64 bytes.

3. Start the stack:

   ```bash
   podman-compose up -d
   ```

   This starts `db` (`postgres:16.6-alpine`), `mq` (`redis:7.4.1-alpine`),
   `otel-collector`, `step-ca`, `rauthy-init`/`rauthy`, `webui`, the
   `migrate` one-shot service and the application releases `frontend`,
   `backend`, `calc_add`, `calc_sub`, `calc_mul` and `calc_div`
   (`podman-compose.yml`; roles in [docs/architecture.md](docs/architecture.md)).
   Validate the file without starting anything with `podman-compose config`.

   The one-shot `migrate` service applies all Ecto migrations before
   `backend` and `frontend` start; no manual migration is needed for the
   compose stack. Because podman-compose 1.6.0 maps the completion condition
   to `podman wait`, which exits 0 even for a failed container, check the
   migration log after startup:

   ```bash
   podman logs verteilter-taschenrechner-elixir_migrate_1
   ```

   For a Mix run outside compose, create and migrate the database explicitly:

   ```bash
   MIX_HOME=$PWD/.tools/mix mix ecto.create -r Backend.Repo
   MIX_HOME=$PWD/.tools/mix mix ecto.migrate -r Backend.Repo
   ```

   The web UI is the only host-published port and listens on loopback only:
   `127.0.0.1:8120` by default, taken from `WEBUI_PORT` in the environment
   file. It is served over TLS by the nginx `webui` sidecar, so open it as
   `https://localhost:8120` (or `https://localhost:${WEBUI_PORT}`). Phoenix
   itself listens on plain HTTP port 4000 on the internal `app_net`. The
   Elixir project owns the port block 8120-8129 with the WebUI on 8120
   (directive 2026-12-21); 8090 is no longer used.

The web UI is a Phoenix LiveView page at `/`: two operands, one operator and
the result or error. A submit travels from the frontend over gRPC to the
backend, which dispatches to `calc_add`, `calc_sub`, `calc_mul` or `calc_div`,
persists the row and publishes the result to Redis. The end-to-end path is
described in [docs/architecture.md](docs/architecture.md).

Tests run with:

```bash
MIX_HOME=$PWD/.tools/mix mix test
```

The backend integration tests expect PostgreSQL on `localhost:5432` (database
`calculator_dev`, user `calculator`, password `replace-me`) and Redis on
`localhost:6379`, matching `config/test.exs` and `.github/workflows/ci.yml`.
The current test suite has 182 ExUnit tests: 70 in `calc_proto` and the four
`calc_*` apps (including 8 doctests), 37 in `backend` and 75 in `frontend`.
The end-to-end suites live under `test/`: 16 Playwright tests in `test/e2e`
(`npm run acceptance`, prerequisites in `test/e2e/README.md`) and 4 Robot OIDC
tests in `test/robot` (`uv run robot`; run `uv run rfbrowser init chromium`
once, see [`test/README.md`](test/README.md) for prerequisites and the exact
runner command). `scripts/acceptance.sh` runs ExUnit and the Playwright suite
and prints one `PASS`/`FAIL` line per level. See
[docs/testing.md](docs/testing.md).

## Observability

- The frontend instruments Phoenix and its gRPC calls with OpenTelemetry
  (`opentelemetry_phoenix`; spans `frontend.request` and
  `frontend.backend_call`) and exports OTLP/gRPC. `config/runtime.exs` reads
  `OTEL_EXPORTER_OTLP_ENDPOINT` (default `http://localhost:4317`; compose uses
  `http://otel-collector:4317`) and sets the per-app `OTEL_SERVICE_NAME`.
- The `otel-collector` service (`config/otel-collector.yaml`) receives OTLP on
  gRPC port 4317 and HTTP port 4318, applies `memory_limiter` (256 MiB limit,
  64 MiB spike) and `batch`, and prints telemetry with the debug exporter; a
  real backend is added later. The collector has no published host port; its
  `health_check` extension on port 13133 is internal only.
- The backend and `calc_*` services forward the W3C `traceparent` metadata and
  the correlation ID. The backend worker logs carry the calculation's
  correlation ID (the UUIDv4 job ID) and trace ID as Logger metadata (format in
  `config/config.exs`). The current rebuild has no OTel exporter or metric
  instrumentation in the backend or `calc_*` apps yet.
- Trace context travels from the frontend to the backend in gRPC metadata
  (`x-correlation-id`, `traceparent`); the backend passes it to the selected
  `calc_*` service.

Details: [docs/observability.md](docs/observability.md) and
[docs/architecture.md](docs/architecture.md).

## Authentication

Rauthy (`ghcr.io/sebadob/rauthy:0.38.4`) is the OIDC identity provider, with
the one-shot `rauthy-init` that runs before it. `podman-compose up -d` starts
both; Rauthy is internal-only and only the `webui` TLS sidecar is published.

- Configure the `RAUTHY_*` values from `config/env-template` in your untracked
  environment file. The template contains placeholders only; never commit real
  values.
- `rauthy-init` creates Rauthy's database and renders the first-boot bootstrap
  (`scripts/rauthy-bootstrap.sh`): the `admin` and `user` roles, the frontend
  client and the test user (e-mail from `RAUTHY_TEST_USER_EMAIL`, password from
  `RAUTHY_TEST_USER_PASSWORD`). The bootstrap admin comes from
  `RAUTHY_ADMIN_EMAIL` and `RAUTHY_ADMIN_PASSWORD` on the first start of an
  empty database.
- The browser logs in at `/auth/login` and returns to `/`; roles are read from
  the `roles` claim and the API accepts the session cookie only.
- The OIDC issuer and redirect URI derive from `WEBUI_SCHEME`, `PHX_HOST` and
  `WEBUI_PORT` (`<scheme>://<host>:<port>/auth/v1` and `/auth/callback`).

### TLS sidecar and internal CA

The `webui` service (nginx, `config/webui/nginx.conf`) terminates TLS on port
8443 and is the only host-published service:
`127.0.0.1:${WEBUI_PORT:-8120}:8443`. It proxies to `frontend:4000` on the
internal `app_net` and renews its leaf certificate in the background
(`config/webui/entrypoint.sh`). Leaves come from the internal `step-ca`
(`docker.io/smallstep/step-ca:0.28.1`), initialized by
`scripts/step-ca-init.sh` (24 h leaf profile, 1 h minimum). `certs/root_ca.crt`
is the development trust anchor and is not shipped to production.

Details: [docs/security.md](docs/security.md) sections 7–9,
[ADR-0010](docs/adr/ADR-0010-rauthy-integration-for-m11.md) and
[PDR-0004](docs/pdr/PDR-0004-m11-data-policy-and-test-user.md).

## Project structure

| Path | Content |
| ------ | -------- |
| `apps/` | Elixir umbrella apps: `calc_proto`, `calc_add`, `calc_sub`, `calc_mul`, `calc_div`, `backend`, `frontend` |
| `config/` | `config.exs`, `runtime.exs`, `test.exs`, `env-template`, collector and `webui` configuration |
| `container/` | Multi-target `Containerfile` for the releases and `Containerfile.webui` for the TLS sidecar |
| `scripts/` | Helper scripts (see [Scripts](#scripts)) |
| `test/` | End-to-end suites: Playwright (`test/e2e/`) and Robot Framework OIDC (`test/robot/`), see [`test/README.md`](test/README.md) |
| `tests/` | Bats tests for the Git hooks (`tests/unit/`) |
| `docs/` | Documentation (entry point: `docs/index.md`) |
| `backlog/` | Task management with backlog.md |
| `.githooks/` | Git hooks and the autohook dispatcher |
| `.agents/` | Portable agent skills |
| `podman-compose.yml` | Local compose stack |
| `worktrees/` | Git worktrees for feature branches (ignored by Git) |
| `AGENTS.md` | Rules for agents and contributors |

Elixir source follows the umbrella conventions: `apps/<app>/lib/` and
`apps/<app>/test/{unit,integration}/`, snake_case files with PascalCase
modules. Compose images are built from `container/Containerfile` with the
`APP` build argument; `mix.exs` and every app `mix.exs` carry version `0.2.0`.

## Scripts

| Script | Purpose |
| --- | --- |
| `scripts/acceptance.sh` | Runs ExUnit and the Playwright suite (`test/e2e`), one `PASS`/`FAIL` line per level |
| `scripts/backlog.sh` | Runs the `backlog` CLI in the git root (main checkout), also from a worktree |
| `scripts/backlog-hygiene.sh` | Reports stale tasks, open PRs without matching task status and milestone anomalies |
| `scripts/check-action-pins.sh` | Rejects unpinned `uses:` references in `.github/workflows/` |
| `scripts/check-docs.sh` | Checks index links, relative links and anchors in `docs/` and `README.md` (`--strict` exits 1 on findings) |
| `scripts/clean-tmp.sh` | Dry-run by default; `--apply` deletes old scratch entries in the configured temp directories |
| `scripts/db-backup.sh` | `pg_dump --format=custom` of the compose database into `.tmp/db-backups/` |
| `scripts/db-restore.sh` | Destructive `pg_restore --clean --if-exists` of a dump; needs `--yes` without a TTY |
| `scripts/doctor.sh` | Start check: hooks, tools, version source, plus advisory doc/skill/backlog checks |
| `scripts/normalize-markdown.sh` | Normalizes Markdown indentation to `.editorconfig` |
| `scripts/rauthy-bootstrap.sh` | One-shot Rauthy DB role/database creation and bootstrap JSON rendering (runs in `rauthy-init`) |
| `scripts/release.sh` | Release preview (`--dry-run`) and version-source update (`--apply`); never commits, tags or pushes |
| `scripts/skills-review-check.sh` | Compares `skills-lock.json` with `docs/skills-review.md` |
| `scripts/step-ca-init.sh` | Initializes the internal step-ca PKI in `secrets/step-ca/` and exports `certs/root_ca.crt` |
| `scripts/worktree.sh` | Idempotent `create`/`list`/`remove` wrapper for task worktrees |

## Roadmap

| ID | Milestone |
| --- | --- |
| M0 | Skeleton |
| M1 | Walking Skeleton |
| M2 | Concept and specifications |
| M3 | Repository infrastructure |
| M4 | Calc core |
| M5 | Services |
| M6 | Database, queue and collector |
| M7 | Acceptance tests including E2E observability |
| M8 | Documentation |
| M9 | GitHub CI |
| M10 | Human acceptance |
| M11 | Authentication (Rauthy IdP) |
| M12 | Directive 2026-12-21 |
| M13 | Restart v2 (active) |

Milestone details are tracked in `backlog/` (see
[docs/task-management.md](docs/task-management.md)) and in
[docs/PROJECT.md](docs/PROJECT.md).

## Documentation

Documentation entry point: **[docs/index.md](docs/index.md)**

Anchor chain: [README.md](README.md) → [docs/index.md](docs/index.md) →
[docs/PROJECT.md](docs/PROJECT.md)

Changelog: **[CHANGELOG.md](CHANGELOG.md)**

Report security vulnerabilities: **[SECURITY.md](SECURITY.md)**

Further topics:
[Tests](docs/testing.md) · [Acceptance catalog](docs/abnahme.md) ·
[Observability](docs/observability.md) ·
[Product Decision Records](docs/pdr/README.md) ·
[Language server](docs/lsp.md) ·
[Tools and sources](docs/tools.md) ·
[Test automation with Robot Framework](docs/robotframework-atdd.md)

## Contributing

All changes go through a feature branch and a pull request against `main`.
The binding rules are in **[AGENTS.md](AGENTS.md)**.

Pull requests follow
[.github/PULL_REQUEST_TEMPLATE.md](.github/PULL_REQUEST_TEMPLATE.md), issues use
the templates in [.github/ISSUE_TEMPLATE/](.github/ISSUE_TEMPLATE/), and
[.github/CODEOWNERS](.github/CODEOWNERS) routes reviews to the responsible
owners. [.github/copilot-instructions.md](.github/copilot-instructions.md) and
the root `.cursorrules` point coding assistants to `AGENTS.md`.

## Task hierarchy

Tasks are organized hierarchically as Epic → Story → Task → Subtask.
Details: [docs/task-management.md](docs/task-management.md).

## Versioning

Semantic Versioning (SemVer) applies to the project. Details on the version
source, tag rule and release flow are in
[docs/workflow.md](docs/workflow.md#5-semver--und-release-regeln). Version tags
have the format `v` followed by the version, for example `v0.2.0` (the current
version).

## Task management (backlog.md)

The repository uses **[backlog.md](https://github.com/MrLesk/Backlog.md)**
(CLI `backlog`) for task management. Tasks live under `backlog/tasks/`.

```bash
# List tasks
backlog task list --plain

# Create a task
backlog task create "Title" -d "Why" --ac "Criterion 1" --ac "Criterion 2"
```

The CLI is always called through the wrapper `scripts/backlog.sh`, which runs it
in the main checkout even when the caller stands in a worktree.

## Git workflow and hooks

Autohook runs every script that belongs to a hook type and returns the first
failing exit code. The hook types to install can be configured with
`AUTOHOOK_HOOKS`. `post-index-change` and `reference-transaction` are not
installed.

New hook scripts live in `.githooks/hooks/<type>/`, where `<type>` is one of
`pre-commit`, `pre-push`, `commit-msg`, `post-merge` or `post-checkout`. The
three-digit number in the file name sets the order; scripts must be executable.

### Hook checks

Overview (details in [docs/quality.md](docs/quality.md)):

- `pre-commit/010` — linting and formatting (Python, YAML, JSON, Markdown,
  MegaLinter).
- `pre-commit/020-hygiene` — conflict markers, case duplicates, large files.
- `pre-commit/030-secret-scan` — secret scan of the staged diff.
- `pre-commit/040-typos` — typo check.
- `pre-commit/050-markdown-links` — Markdown links (staged `*.md`, excluding
  `.agents/`).
- `pre-commit/060-role-write-scope` — staged paths against the committing
  role's write scope (`Role:` trailer); `smith` is denied test paths.
- `pre-commit/070-project-start` — project-start prerequisites and marker
  files (inactive while `backlog/` is missing).
- `pre-commit/080-backlog-worktree` — `backlog/` changed only in the main
  checkout, never from a linked worktree.
- `pre-commit/090-main-commit-guard` — rejects direct commits on `main`
  (message prefix `[main-commit-guard]`); merge commits from `git merge`
  stay allowed, also in a linked worktree.
- `pre-push/010` — protected branches, branch-to-task binding (multi-level
  task IDs) and binding to the active milestone.
- `pre-push/020` — tags against the project version.
- `pre-push/030` — `uv lock --check`.
- `pre-push/040` — conventional commits over the pushed range against
  `origin/<default-branch>`.
- `commit-msg/010` — Conventional Commit format and, once `backlog/` exists,
  the `Task:` trailer (except `Role: backlog`).
- `post-merge/010`, `post-checkout/010` — `uv sync --frozen`.

Branch patterns and optional check tools are described in
[docs/workflow.md](docs/workflow.md) and [docs/quality.md](docs/quality.md).

## Start check

```bash
scripts/doctor.sh
```

The start check verifies the hooks including `core.hooksPath` and the symlink
target, the executability of the hook scripts, `skills-lock.json` with `jq` and
the presence of `backlog/`. It checks `uv` and a lockfile only if they exist in
the project. A missing `jq` or `backlog/` is reported as a warning. It exits 1
only on real errors; a missing Python or `uv` alone does not make it fail.
It also runs three advisory checks: `scripts/skills-review-check.sh` compares
`skills-lock.json` with `docs/skills-review.md` (if present),
`scripts/check-docs.sh` checks index links, relative links and anchors, and
`scripts/backlog-hygiene.sh` reports stale tasks, open pull requests without a
matching task status and milestone anomalies. Each script can be run on its
own; `--strict` turns warnings into exit 1.

## Python and code quality

Some hooks use Python-based tooling. If the project contains a
`pyproject.toml` and a `uv.lock`, `uv sync --frozen` aligns the environment with
the lockfile:

```bash
uv sync --frozen
```

The Python check in the `pre-commit` hook runs only if `pyproject.toml` exists
and `ruff` is installed. Without those prerequisites it prints a hint and exits
successfully. `pre-push` checks an existing lockfile with `uv lock --check`;
lifecycle hooks run `uv sync --frozen` only if a lockfile and `uv` are present.

## Configuration and secrets

The template for local configuration is `config/env-template`. Copy it to
`.env` (read by `podman-compose`) or `config/local-secrets.conf` (used for a
Mix run) and enter local values only in the copy. Both files are excluded in
`.gitignore` and are never committed. Secrets (passwords, tokens, API keys)
belong exclusively there, never in Markdown files or in Git. The template
contains only placeholders and comments.

## Test automation (ATDD)

`examples/atdd-pricing/` is a standalone, optional Robot Framework example
(scenarios, keywords, glue library and a minimal demo object, with its own
`pyproject.toml` and `uv.lock`). It is not part of the calculator's test
strategy; end-to-end tests for the calculator use Playwright.
Documentation: **[docs/robotframework-atdd.md](docs/robotframework-atdd.md)**

## Repository components

| Component | Path | Purpose |
| --- | --- | --- |
| Autohook dispatcher | `.githooks/autohook.sh` | Installs hook entries and runs the scripts per hook type |
| Hook scripts | `.githooks/hooks/<type>/` | Contains the checks and flows of each hook type |
| Editor configuration | `.editorconfig` | Unifies editor settings |
| MegaLinter configuration | `.megalinter.yaml` | Configures MegaLinter if the project uses it |
| OpenCode configuration | `opencode.jsonc` | Enables the language servers; see [docs/lsp.md](docs/lsp.md) |
| Skill lockfile | `skills-lock.json` | Pins skill metadata if used |
| Agent skills | `.agents/skills/` | Location of portable agent skills |
| Judge skill | `.agents/skills/judge/SKILL.md` | Checks task acceptance criteria and evidence, not code quality |
| Specification delta template | `docs/templates/spec-delta.md` | Template for documented specification changes |
| Specification template | `docs/templates/spec.md` | Template for specifications |

---

*Update this README on relevant code or configuration changes.*
