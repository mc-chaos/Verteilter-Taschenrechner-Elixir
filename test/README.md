# End-to-end test suites (M13 Restart v2)

The end-to-end levels live under `test/`:

| Path | Level | Runner |
| --- | --- | --- |
| `test/e2e/` | Playwright browser and API acceptance | `npm run acceptance` |
| `test/robot/` | Robot Framework OIDC authentication flows | `uv run robot` |
| `test/spki_pins.py` | CA SPKI pins for Chromium TLS verification | Python helper |

Both suites run against the running compose stack and trust the project root
CA `certs/root_ca.crt` exported by `scripts/step-ca-init.sh`; neither disables
certificate verification. Both require the synthetic bootstrap credentials
from `config/env-template` in the environment (`RAUTHY_TEST_USER_EMAIL`,
`RAUTHY_TEST_USER_PASSWORD`); no credential is committed.

## Playwright (`test/e2e/`)

```bash
cd test/e2e
npm ci
npm run acceptance
```

Details, environment variables and the observability proof are documented in
[`test/e2e/README.md`](e2e/README.md).

## Robot Framework (`test/robot/`)

The Robot suite covers the OIDC login through Rauthy: anonymous redirect,
positive login of the bootstrapped test user, rejection of a wrong password,
and the anonymous API 401 while `/api/health` stays public. It uses the
Browser library (Chromium) and RequestsLibrary.

Prerequisite for the Browser library binaries: after `uv sync` or in a fresh
venv run `uv run rfbrowser init chromium` once. It installs Chromium into the
venv's Browser wrapper (`Browser/wrapper/node_modules/playwright-core/.local-browsers`)
and needs no `PLAYWRIGHT_BROWSERS_PATH` and no system browser. Without this
step Suite Setup fails with `Executable doesn't exist ... chromium_headless_shell-1255`;
setting `PLAYWRIGHT_BROWSERS_PATH` still overrides the browser location when
required.

```bash
uv run robot \
  --variable CERT:$PWD/certs/root_ca.crt \
  --outputdir /tmp/opencode/robot-auth \
  test/robot
```

Variables:

| Variable | Environment default | Meaning |
| --- | --- | --- |
| `BASE_URL` | `E2E_BASE_URL`, fallback `https://localhost:8120` | Web UI under test |
| `CERT` | `E2E_CA_CERT` | Path to the project root CA (required) |
| `USER_EMAIL` | `RAUTHY_TEST_USER_EMAIL`, fallback `test@example.invalid` | Bootstrapped test user |
| `RAUTHY_TEST_USER_PASSWORD` | — (required in the environment) | Password of the test user |

Static checks and a dry run:

```bash
uv run robot --dryrun --variable CERT:$PWD/certs/root_ca.crt --outputdir /tmp/opencode/robot-dryrun test/robot
uv run robotcode analyze code test/robot/auth.robot test/robot/resources/common.resource
uv run robocop check --no-cache --target-version 7 -s "DEPR*" -s "ERR*" -s ORD02 -s "NAME*" -s VAR07 -s ARG03 test/robot
```

## Acceptance umbrella

`scripts/acceptance.sh` runs ExUnit and `npm run acceptance` in `test/e2e` and
prints one `PASS`/`FAIL` line per level. ExUnit needs PostgreSQL on
`localhost:5432` and Redis on `localhost:6379` with the credentials from
`config/test.exs`.
