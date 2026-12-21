#!/usr/bin/env bash
# Acceptance command for M1: both acceptance levels in one run.
#
#   Level 1 (ExUnit integration): MIX_HOME=.tools/mix mix test
#   Level 2 (Playwright e2e):      cd test/e2e && npm ci && npm run acceptance
#
# Usage:
#   scripts/acceptance.sh
#
# What it does:
#   - ExUnit needs PostgreSQL (5432) and Redis (6379) on localhost. If nothing
#     listens on the usual port, throwaway postgres:16-alpine / redis:7-alpine
#     containers are started, the test database is created and migrated, and
#     the containers are removed afterwards (KEEP=1 keeps them).
#   - The e2e level needs the compose stack. If the web UI port is closed, the
#     compose file is validated and the stack is built and started. The
#     one-shot `migrate` service applies the schema; its exit code is checked
#     explicitly because podman-compose does not fail on it. Then the script
#     waits for the UI.
#   - Prints one PASS/FAIL line per level and exits non-zero if any level
#     failed. The compose stack is left running (the e2e environment).
#
# Environment:
#   KEEP=1            keep the throwaway db/mq containers after the run
#   MIX_HOME          Mix home (default: .tools/mix of this checkout, or of
#                     the main checkout when run from a worktree)
#   WEBUI_PORT        published web UI port (default 8120)
#   DATABASE_HOST     PostgreSQL host (default localhost)
#   DATABASE_PORT     PostgreSQL port (default 5432)
#   DATABASE_USER     PostgreSQL user (default calculator)
#   DATABASE_PASSWORD PostgreSQL password (default replace-me)
#   DATABASE_NAME     PostgreSQL database (default calculator_dev)
#   REDIS_HOST        Redis host (default localhost)
#   REDIS_PORT        Redis port (default 6379)
#   E2E_BASE_URL      web UI under test (default http://localhost:$WEBUI_PORT)
#   CONTAINER_ENGINE  container engine (default podman)
#   COMPOSE           compose command (default podman-compose)
#
# Assumptions:
#   - If a database or queue already listens on its port, it is used as is and
#     must accept the connection settings above (throwaway local defaults).
#   - Dependencies are fetched (mix deps.get) or Hex is configured. The script
#     runs mix deps.get only when deps/ is missing.
#   - The Playwright browser is installed by the npm preacceptance script.
#   - The compose stack publishes the web UI on WEBUI_PORT and runs the
#     PostgreSQL container the e2e history assertion queries.
#
# No secrets: the compose stack's SECRET_KEY_BASE is a throwaway value,
# generated at runtime when the environment does not provide one.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

engine="${CONTAINER_ENGINE:-podman}"
compose="${COMPOSE:-podman-compose}"

webui_port="${WEBUI_PORT:-8120}"
database_port="${DATABASE_PORT:-5432}"
redis_port="${REDIS_PORT:-6379}"

db_container="vt-acceptance-db-$$"
mq_container="vt-acceptance-mq-$$"
started_db=0
started_mq=0

port_open() {
  (exec 3<>"/dev/tcp/localhost/$1") 2>/dev/null
}

# shellcheck disable=SC2329  # invoked by the EXIT trap
cleanup() {
  local status=$?
  trap - EXIT
  if [ "${KEEP:-0}" = "1" ]; then
    if [ "$started_db" = 1 ] || [ "$started_mq" = 1 ]; then
      echo "KEEP=1: leaving ${db_container} / ${mq_container} running." >&2
    fi
  else
    if [ "$started_db" = 1 ]; then
      "$engine" rm -f "$db_container" >/dev/null 2>&1 || true
    fi
    if [ "$started_mq" = 1 ]; then
      "$engine" rm -f "$mq_container" >/dev/null 2>&1 || true
    fi
  fi
  exit "$status"
}
trap cleanup EXIT

if [ -z "${MIX_HOME:-}" ]; then
  if [ -d .tools/mix ]; then
    mix_home="$PWD/.tools/mix"
  else
    # A worktree shares the repository tools of the main checkout.
    common_dir="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
    mix_home=""
    if [ -n "$common_dir" ] && [ -d "$(dirname "$common_dir")/.tools/mix" ]; then
      mix_home="$(dirname "$common_dir")/.tools/mix"
    fi
  fi
  if [ -n "$mix_home" ]; then
    export MIX_HOME="$mix_home"
    hex_home="$(dirname "$mix_home")/hex"
    if [ -d "$hex_home" ]; then
      export HEX_HOME="$hex_home"
    fi
  fi
fi

start_services() {
  if port_open "$database_port"; then
    echo "PostgreSQL already reachable on port ${database_port}; using it."
  else
    echo "Starting throwaway PostgreSQL on port ${database_port}..."
    "$engine" run -d --rm --name "$db_container" \
      -p "127.0.0.1:${database_port}:5432" \
      -e POSTGRES_USER="${DATABASE_USER:-calculator}" \
      -e POSTGRES_PASSWORD="${DATABASE_PASSWORD:-replace-me}" \
      -e POSTGRES_DB="${DATABASE_NAME:-calculator_dev}" \
      -e POSTGRES_HOST_AUTH_METHOD=scram-sha-256 \
      docker.io/library/postgres:16-alpine >/dev/null
    started_db=1
    local ready=0
    for _ in $(seq 1 60); do
      if "$engine" exec "$db_container" pg_isready \
        -U "${DATABASE_USER:-calculator}" \
        -d "${DATABASE_NAME:-calculator_dev}" >/dev/null 2>&1; then
        ready=1
        break
      fi
      sleep 1
    done
    if [ "$ready" != 1 ]; then
      echo "PostgreSQL did not become ready." >&2
      return 1
    fi
  fi

  if port_open "$redis_port"; then
    echo "Redis already reachable on port ${redis_port}; using it."
  else
    echo "Starting throwaway Redis on port ${redis_port}..."
    "$engine" run -d --rm --name "$mq_container" \
      -p "127.0.0.1:${redis_port}:6379" \
      docker.io/library/redis:7-alpine \
      redis-server --save "" --appendonly no >/dev/null
    started_mq=1
    local ready=0
    for _ in $(seq 1 30); do
      if "$engine" exec "$mq_container" redis-cli ping >/dev/null 2>&1; then
        ready=1
        break
      fi
      sleep 1
    done
    if [ "$ready" != 1 ]; then
      echo "Redis did not become ready." >&2
      return 1
    fi
  fi
}

prepare_exunit() {
  start_services
  if [ ! -d deps ]; then
    mix deps.get
  fi
  # This level talks to the throwaway/local PostgreSQL from start_services,
  # not to the compose `db` service, so the compose `migrate` service cannot
  # reach it. Its schema is still prepared here.
  env MIX_ENV=test mix ecto.create -r Backend.Repo
  env MIX_ENV=test mix ecto.migrate -r Backend.Repo
}

run_exunit() {
  prepare_exunit
  mix test
}

wait_for_ui() {
  local url="http://localhost:${webui_port}/"
  for _ in $(seq 1 180); do
    if command -v curl >/dev/null 2>&1; then
      if curl -fsS -o /dev/null "$url" 2>/dev/null; then
        return 0
      fi
    elif port_open "$webui_port"; then
      return 0
    fi
    sleep 1
  done
  echo "Web UI did not answer on ${url}." >&2
  return 1
}

stack_container() {
  local args=(-q)
  # "all" also matches finished one-shot containers (e.g. migrate).
  if [ "${2:-}" = "all" ]; then
    args+=(-a)
  fi
  "$engine" ps "${args[@]}" \
    --filter "label=io.podman.compose.service=$1" \
    --filter "label=io.podman.compose.project=verteilter-taschenrechner-elixir" |
    head -n 1
}

# The compose `migrate` service applies the schema before backend and
# frontend start (`depends_on` with `service_completed_successfully`). No
# second migration is run here: that would duplicate the service. But
# podman-compose maps the condition to `podman wait`, which exits 0 even for
# a failed container (see the podman-compose.yml header), so the migrate
# container's exit code is checked explicitly.
verify_migrate() {
  local migrate_id status exit_code tries=0
  migrate_id="$(stack_container migrate all)"
  if [ -z "$migrate_id" ]; then
    echo "No migrate container of the compose stack found." >&2
    return 1
  fi
  status="$("$engine" inspect -f '{{.State.Status}}' "$migrate_id")"
  while [ "$status" != "exited" ] && [ "$tries" -lt 120 ]; do
    sleep 1
    tries=$((tries + 1))
    status="$("$engine" inspect -f '{{.State.Status}}' "$migrate_id")"
  done
  if [ "$status" != "exited" ]; then
    echo "migrate service did not finish (status: ${status})." >&2
    return 1
  fi
  exit_code="$("$engine" inspect -f '{{.State.ExitCode}}' "$migrate_id")"
  if [ "$exit_code" != "0" ]; then
    echo "migrate service failed (exit ${exit_code}); last log lines:" >&2
    "$engine" logs "$migrate_id" 2>&1 | tail -n 40 >&2 || true
    return 1
  fi
}

prepare_e2e_stack() {
  if port_open "$webui_port"; then
    echo "Web UI already reachable on port ${webui_port}; reusing the stack."
  else
    if [ -z "${SECRET_KEY_BASE:-}" ]; then
      SECRET_KEY_BASE="$(head -c 48 /dev/urandom | od -An -tx1 | tr -d ' \n')"
      export SECRET_KEY_BASE
    fi
    "$compose" config >/dev/null
    "$compose" up -d --build
    verify_migrate
  fi
  wait_for_ui

  local db_id
  db_id="$(stack_container db)"
  if [ -n "$db_id" ]; then
    export E2E_DB_CONTAINER="$db_id"
  fi
}

run_e2e() {
  prepare_e2e_stack
  export E2E_BASE_URL="${E2E_BASE_URL:-http://localhost:${webui_port}}"
  cd test/e2e
  if [ ! -d node_modules ]; then
    npm ci
  fi
  npm run acceptance
}

exunit_result=0
echo "=== Level 1: ExUnit integration ==="
if ! run_exunit; then
  exunit_result=1
fi

e2e_result=0
echo "=== Level 2: Playwright e2e ==="
if ! run_e2e; then
  e2e_result=1
fi

if [ "$exunit_result" -eq 0 ]; then
  exunit_label="PASS"
else
  exunit_label="FAIL"
fi
if [ "$e2e_result" -eq 0 ]; then
  e2e_label="PASS"
else
  e2e_label="FAIL"
fi

echo
echo "================ Acceptance summary ================"
printf 'ExUnit integration : %s\n' "$exunit_label"
printf 'Playwright e2e     : %s\n' "$e2e_label"

if [ "$exunit_result" -eq 0 ] && [ "$e2e_result" -eq 0 ]; then
  echo "Overall            : PASS"
  exit 0
fi
echo "Overall            : FAIL"
exit 1
