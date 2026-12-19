#!/usr/bin/env bash
# db-restore.sh - restore a pg_dump custom-format dump into the compose database.
#
# Counterpart of scripts/db-backup.sh. The dump is read from the host and fed
# to pg_restore inside the running database container.
#
# DESTRUCTIVE: with --clean --if-exists every object present in the dump is
# dropped and recreated in the target database. Data that is not part of the
# dump is lost. The script refuses to run on a non-interactive stdin without
# --yes, and asks for confirmation otherwise.
#
# Stop writers before restoring: backend and frontend hold connections that
# can block a DROP. `podman-compose stop backend frontend` first.
#
# Usage:
#   scripts/db-restore.sh .tmp/db-backups/calculator_dev-20261219T111730Z.dump
#   scripts/db-restore.sh --yes /srv/backups/calculator_dev-20261219T111730Z.dump
#
# The database container is detected through the compose service label
# (io.podman.compose.service=db), falling back to a container named *_db_1.
# --container overrides the detection.
#
# Exit codes: 0 success, 1 usage error, 2 runtime failure (no container,
# invalid dump, pg_restore failed).

set -euo pipefail

container=""
db_user="${DATABASE_USER:-calculator}"
db_name="${DATABASE_NAME:-calculator_dev}"
assume_yes=false
dump_file=""

die() {
  printf 'db-restore: error: %s\n' "$*" >&2
  exit 2
}

usage_error() {
  printf 'db-restore: error: %s\n' "$*" >&2
  printf 'Try: scripts/db-restore.sh --help\n' >&2
  exit 1
}

log() {
  printf 'db-restore: %s\n' "$*" >&2
}

usage() {
  cat <<'EOF'
Usage: scripts/db-restore.sh [OPTIONS] DUMP

Restore a pg_dump custom-format dump into the running PostgreSQL container.
DESTRUCTIVE: objects from the dump are dropped and recreated (--clean).

Arguments:
  DUMP               Dump file created by scripts/db-backup.sh

Options:
  --yes              Do not ask for confirmation (required on non-interactive stdin)
  --container NAME   Database container (default: auto-detect the compose db)
  --database NAME    Target database (default: $DATABASE_NAME or calculator_dev)
  --user NAME        Database user (default: $DATABASE_USER or calculator)
  -h, --help         Show this help and exit

Stop backend and frontend before restoring; open connections can block drops.
EOF
}

while (($# > 0)); do
  case "$1" in
  --yes)
    assume_yes=true; shift
    ;;
  --container)
    [[ $# -ge 2 ]] || usage_error "--container needs a value"
    container="$2"; shift 2
    ;;
  --database)
    [[ $# -ge 2 ]] || usage_error "--database needs a value"
    db_name="$2"; shift 2
    ;;
  --user)
    [[ $# -ge 2 ]] || usage_error "--user needs a value"
    db_user="$2"; shift 2
    ;;
  -h | --help)
    usage; exit 0
    ;;
  --)
    shift
    [[ $# -eq 1 ]] || usage_error "expected exactly one dump file after --"
    dump_file="$1"; shift
    ;;
  -*) usage_error "unknown option: $1" ;;
  *)
    [[ -z "${dump_file}" ]] || usage_error "only one dump file may be given"
    dump_file="$1"
    shift
    ;;
  esac
done

[[ -n "${dump_file}" ]] || usage_error "missing dump file (see --help)"
[[ -f "${dump_file}" ]] || die "dump file '${dump_file}' does not exist"
[[ -r "${dump_file}" ]] || die "dump file '${dump_file}' is not readable"
[[ -s "${dump_file}" ]] || die "dump file '${dump_file}' is empty"

command -v podman >/dev/null 2>&1 || die "podman is not installed"

resolve_container() {
  if [[ -n "${container}" ]]; then
    printf '%s\n' "${container}"
    return 0
  fi
  local name
  name="$(podman ps --filter label=io.podman.compose.service=db \
    --format '{{.Names}}' 2>/dev/null | head -n 1 || true)"
  if [[ -z "${name}" ]]; then
    name="$(podman ps --format '{{.Names}}' 2>/dev/null | grep -E '_db_1$' | head -n 1 || true)"
  fi
  [[ -n "${name}" ]] || die "no running database container found; start the stack (podman-compose up -d db) or pass --container"
  printf '%s\n' "${name}"
}

container="$(resolve_container)"
podman container exists "${container}" 2>/dev/null || die "container '${container}' does not exist"
[[ "$(podman inspect --format '{{.State.Running}}' "${container}")" == "true" ]] ||
  die "container '${container}' is not running"

# Fail before touching the database: a file that pg_restore cannot list is
# not a custom-format dump.
if ! podman exec -i "${container}" pg_restore --list <"${dump_file}" >/dev/null; then
  die "'${dump_file}' is not a valid pg_dump custom-format dump"
fi

if [[ "${assume_yes}" != true ]]; then
  [[ -t 0 ]] || die "refusing to restore without --yes on a non-interactive stdin"
  printf 'Restore %s into database %s in container %s? This overwrites data. [y/N] ' \
    "${dump_file}" "${db_name}" "${container}" >&2
  read -r answer
  [[ "${answer}" == [yY] || "${answer}" == [yY][eE][sS] ]] || die "aborted"
fi

log "restoring '${dump_file}' into '${db_name}' in container '${container}'"
if ! podman exec -i "${container}" pg_restore --clean --if-exists --no-owner \
  --no-privileges --exit-on-error -U "${db_user}" -d "${db_name}" <"${dump_file}"; then
  die "pg_restore failed in container '${container}'"
fi
log "restore complete"
