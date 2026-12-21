# Playwright end-to-end acceptance (M1)

Browser acceptance test of the distributed calculator web UI. It starts
from the running compose stack, enters `2 + 3` in the LiveView form, waits
for the result `5` and checks that the calculation history contains exactly
one row.

## Prerequisites

- The compose stack is running and the web UI is published on loopback:

  ```bash
  podman-compose up -d
  ```

  The stack publishes only the web UI (`127.0.0.1:${WEBUI_PORT:-8120}`).
  The acceptance command needs the stack, the published UI port and the
  PostgreSQL container of the stack.
- Node.js (LTS) is available.

## Install dependencies (once)

```bash
cd test/e2e
npm ci
```

`node_modules/` and `.browsers/` are ignored by Git; nothing is installed
globally.

## Acceptance command

With the compose stack up, this single command installs the Chromium
browser into the project-local `.browsers/` directory and runs the suite:

```bash
cd test/e2e
npm run acceptance
```

The browser install is the `preacceptance` script; the run itself is
`playwright test` with `PLAYWRIGHT_BROWSERS_PATH=$PWD/.browsers`. It exits
non-zero on any failure.

## Configuration

| Variable | Default | Meaning |
| --- | --- | --- |
| `E2E_BASE_URL` | `http://localhost:8120` | Web UI under test |
| `RAUTHY_TEST_USER_EMAIL` | `test@example.com` | Bootstrapped test user |
| `RAUTHY_TEST_USER_PASSWORD` | — (required) | Password of the test user, from the environment; never in the source |
| `E2E_DB_CONTAINER` | `verteilter-taschenrechner-elixir_db_1` | PostgreSQL container of the stack |
| `E2E_DB_USER` | `calculator` | Database user |
| `E2E_DB_NAME` | `calculator_dev` | Database name |
| `OTEL_SINK_DIR` | `<repo>/.tmp/otel-sink` | Directory of the collector sink (`traces.jsonl`) |
| `E2E_OTEL_SINK` | — | Deprecated alias for `OTEL_SINK_DIR` |

`OTEL_SINK_DIR` must point at the sink of the checkout that started the
compose stack: the collector writes to `./.tmp/otel-sink` relative to the
directory `podman-compose up` ran in. A run inside a worktree therefore sets
it to the main checkout's sink, for example:

```bash
OTEL_SINK_DIR=/path/to/main-checkout/.tmp/otel-sink npm run acceptance
```

The spec reads `meta[name="trace-id"]` from the page, asserts it is a
32-char lowercase hex string, and asserts that this trace ID is exported to
the sink (its `frontend.request` span). The calculation spans
(`frontend.backend_call`, `backend.calculate`, `backend.redis.publish`) are
verified in the sink via the calculation's correlation ID.

## Authentication

Every route of the calculator requires a session, so each test logs in
through Rauthy as the bootstrapped test user (`tests/support/auth.js`) and
`tests/auth.spec.js` additionally covers logout and the per-user row
isolation. The role matrix (user vs. admin) is only covered by ExUnit:
`scripts/rauthy-bootstrap.sh` provisions one user with the `user` role and no
admin user, and the frontend tests exercise both roles with stubbed sessions
(`api_controller_acceptance_test.exs`, `route_protection_test.exs`).

## Note on the history

The web UI renders the form, the result and the error, but no history list.
"History" is the persisted `calculations` table in PostgreSQL, exactly as the
ExUnit acceptance test defines it. The spec therefore truncates the table
before the run (deterministic precondition, see `docs/testing.md` section 7)
and asserts afterwards that exactly one row with `2 + 3 = 5` exists.
