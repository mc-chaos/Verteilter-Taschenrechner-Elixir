#!/usr/bin/env bash
# db-backup.sh - logical PostgreSQL backup of the compose database.
#
# Runs pg_dump inside the running database container (custom format, so the
# dump can be restored selectively with pg_restore) and writes it to a
# timestamped file on the host.
#
# Default output directory: <repo>/.tmp/db-backups/ (git-ignored). Override
# with --dir. The absolute path of the written file is printed on stdout;
# progress messages go to stderr, so the output stays machine-readable.
#
# Usage:
#   scripts/db-backup.sh
#   scripts/db-backup.sh --dir /srv/backups
#   scripts/db-backup.sh --container myproject_db_1
#
# Restore with: scripts/db-restore.sh <file>
#
# The database container is detected through the compose service label
# (io.podman.compose.service=db), falling back to a container named *_db_1.
# --container overrides the detection.
#
# Exit codes: 0 success, 1 usage error, 2 runtime failure (no container,
# pg_dump failed, ...).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
readonly SCRIPT_DIR ROOT_DIR
readonly DEFAULT_BACKUP_DIR="${ROOT_DIR}/.tmp/db-backups"

backup_dir="${DEFAULT_BACKUP_DIR}"
container=""
db_user="${DATABASE_USER:-calculator}"
db_name="${DATABASE_NAME:-calculator_dev}"

die() {
  printf 'db-backup: error: %s\n' "$*" >&2
  exit 2
}

usage_error() {
  printf 'db-backup: error: %s\n' "$*" >&2
  printf 'Try: scripts/db-backup.sh --help\n' >&2
  exit 1
}

log() {
  printf 'db-backup: %s\n' "$*" >&2
}

usage() {
  cat <<'EOF'
Usage: scripts/db-backup.sh [OPTIONS]

Dump the running PostgreSQL container to a timestamped file.

Options:
  --dir DIR          Output directory (default: <repo>/.tmp/db-backups)
  --container NAME   Database container (default: auto-detect the compose db)
  --database NAME    Database to dump (default: $DATABASE_NAME or calculator_dev)
  --user NAME        Database user (default: $DATABASE_USER or calculator)
  -h, --help         Show this help and exit

The file is named <database>-<UTC timestamp>.dump (pg_dump custom format).
EOF
}

while (($# > 0)); do
  case "$1" in
  --dir)
    [[ $# -ge 2 ]] || usage_error "--dir needs a value"
    backup_dir="$2"; shift 2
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
  *) usage_error "unknown argument: $1" ;;
  esac
done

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

mkdir -p -- "${backup_dir}"
[[ -w "${backup_dir}" ]] || die "backup directory '${backup_dir}' is not writable"

timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
target="${backup_dir}/${db_name}-${timestamp}.dump"
partial="${target}.partial"
trap 'rm -f -- "${partial}"' EXIT

log "dumping '${db_name}' from container '${container}' to '${target}'"
# pg_dump writes the dump to stdout; the redirection keeps it on the host.
# The local socket in the official image uses trust auth, so no password is
# passed on the command line or through the environment.
if ! podman exec "${container}" pg_dump --format=custom --no-owner --no-privileges \
  -U "${db_user}" -d "${db_name}" >"${partial}"; then
  die "pg_dump failed in container '${container}'"
fi

[[ -s "${partial}" ]] || die "pg_dump produced an empty file"
mv -- "${partial}" "${target}"
trap - EXIT
log "backup complete"
printf '%s\n' "${target}"
