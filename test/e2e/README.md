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

  The stack publishes only the web UI (`127.0.0.1:${WEBUI_PORT:-8090}`).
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
| `E2E_BASE_URL` | `http://localhost:8090` | Web UI under test |
| `E2E_DB_CONTAINER` | `verteilter-taschenrechner-elixir_db_1` | PostgreSQL container of the stack |
| `E2E_DB_USER` | `calculator` | Database user |
| `E2E_DB_NAME` | `calculator_dev` | Database name |

## Note on the history

The web UI renders the form, the result and the error, but no history list.
"History" is the persisted `calculations` table in PostgreSQL, exactly as the
ExUnit acceptance test defines it. The spec therefore truncates the table
before the run (deterministic precondition, see `docs/testing.md` section 7)
and asserts afterwards that exactly one row with `2 + 3 = 5` exists.
