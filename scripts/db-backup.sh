#!/usr/bin/env bash
# Linting: shellcheck -x scripts/db-backup.sh
# Testing: bash -n scripts/db-backup.sh; --help; manuell mit laufendem db-Container
# Frameworks: bash, podman, podman-compose
#
# Backs up the compose PostgreSQL database: runs `pg_dump --format=custom`
# inside the running db container and writes the dump to
# `<dir>/<database>-<UTC timestamp>.dump` (default dir: .tmp/db-backups/,
# git-ignored). Prints the absolute path of the written file on stdout;
# progress goes to stderr. The container is found through the compose service
# label io.podman.compose.service=db, falling back to a container named *_db_1.
set -euo pipefail

readonly PROG="${0##*/}"

usage() {
  cat <<EOF
Usage: $PROG [OPTIONS]

Dump the compose PostgreSQL database to a custom-format file.

Options:
  --dir DIR          Backup directory (default: <repo>/.tmp/db-backups)
  --container NAME   Database container (default: auto-detected db service)
  --database NAME    Database name (default: \${POSTGRES_DB:-calculator_dev})
  --user NAME        Database role (default: \${POSTGRES_USER:-calculator})
  -h, --help         Show this help.

Prints the absolute path of the written dump on stdout.
EOF
}

die() {
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit 1
}

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd -- "$script_dir/.." && pwd -P)"

dir="$repo_root/.tmp/db-backups"
container=""
database="${POSTGRES_DB:-calculator_dev}"
user="${POSTGRES_USER:-calculator}"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dir)
      [ "$#" -ge 2 ] || die "--dir needs a path"
      dir="$2"
      shift 2
      ;;
    --dir=*)
      dir="${1#*=}"
      shift
      ;;
    --container)
      [ "$#" -ge 2 ] || die "--container needs a name"
      container="$2"
      shift 2
      ;;
    --container=*)
      container="${1#*=}"
      shift
      ;;
    --database)
      [ "$#" -ge 2 ] || die "--database needs a name"
      database="$2"
      shift 2
      ;;
    --database=*)
      database="${1#*=}"
      shift
      ;;
    --user)
      [ "$#" -ge 2 ] || die "--user needs a name"
      user="$2"
      shift 2
      ;;
    --user=*)
      user="${1#*=}"
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      die "unknown option: $1 (see --help)"
      ;;
  esac
done

[[ "$database" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] ||
  die "invalid database name: $database"
[[ "$user" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] ||
  die "invalid role name: $user"

command -v podman > /dev/null 2>&1 || die "podman not found"

detect_container() {
  local -a names=()
  mapfile -t names < <(
    podman ps --filter 'label=io.podman.compose.service=db' \
      --format '{{.Names}}' 2> /dev/null || true
  )
  if [ "${#names[@]}" -gt 0 ] && [ -n "${names[0]}" ]; then
    printf '%s\n' "${names[0]}"
    return 0
  fi
  mapfile -t names < <(podman ps --format '{{.Names}}' 2> /dev/null || true)
  local name
  for name in "${names[@]}"; do
    case "$name" in
      *_db_1)
        printf '%s\n' "$name"
        return 0
        ;;
    esac
  done
  return 1
}

if [ -z "$container" ]; then
  container="$(detect_container)" ||
    die "no running db container found (use --container NAME)"
fi

if [ "$(podman container inspect --format '{{.State.Running}}' "$container" \
  2> /dev/null || true)" != "true" ]; then
  die "container is not running: $container"
fi

mkdir -p -- "$dir"
dir_abs="$(cd -- "$dir" && pwd -P)"
timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
target="${dir_abs}/${database}-${timestamp}.dump"
[ -e "$target" ] && die "backup file already exists: $target"
partial="${target}.partial.$$"

cleanup() {
  rm -f -- "$partial"
}
trap cleanup EXIT

printf 'Backing up database %s from container %s ...\n' "$database" "$container" >&2

if ! podman exec "$container" pg_dump \
  --format=custom \
  --no-password \
  --username "$user" \
  --dbname "$database" > "$partial"; then
  die "pg_dump failed in container $container"
fi

if [ ! -s "$partial" ]; then
  die "pg_dump produced an empty dump"
fi

mv -- "$partial" "$target"
trap - EXIT

printf '%s\n' "$target"
