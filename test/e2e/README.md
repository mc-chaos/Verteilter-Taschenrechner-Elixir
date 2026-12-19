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
- Node.js (LTS) is available.

## Setup (project-local, one time)

```bash
cd test/e2e
npm install
PLAYWRIGHT_BROWSERS_PATH="$PWD/.browsers" npx playwright install chromium
```

`node_modules/` and `.browsers/` are ignored by Git; nothing is installed
globally.

## Run

```bash
cd test/e2e
npm test
```

or directly:

```bash
cd test/e2e
PLAYWRIGHT_BROWSERS_PATH="$PWD/.browsers" npx playwright test
```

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
