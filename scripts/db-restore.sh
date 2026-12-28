#!/usr/bin/env bash
# Linting: shellcheck -x scripts/db-restore.sh
# Testing: bash -n scripts/db-restore.sh; --help; manuell mit Dump und --yes
# Frameworks: bash, podman, podman-compose
#
# Restores a custom-format dump into the compose PostgreSQL database with
# `pg_restore --clean --if-exists` inside the running db container. This is
# destructive: objects from the dump are dropped and recreated. Stop backend
# and frontend first so open connections cannot block the drops. On a
# non-interactive stdin the script refuses to run without --yes; otherwise it
# asks for confirmation. The dump file defaults to the newest *.dump in
# --dir when no file argument is given.
set -euo pipefail

readonly PROG="${0##*/}"

usage() {
  cat <<EOF
Usage: $PROG [OPTIONS] [DUMP-FILE]

Restore a custom-format PostgreSQL dump into the compose database.
Destructive: drops and recreates objects from the dump.

Options:
  --yes              Do not ask for confirmation (required without a TTY)
  --dir DIR          Directory for the default dump (default:
                      <repo>/.tmp/db-backups)
  --container NAME   Database container (default: auto-detected db service)
  --database NAME    Database name (default: \${POSTGRES_DB:-calculator_dev})
  --user NAME        Database role (default: \${POSTGRES_USER:-calculator})
  -h, --help         Show this help.

Without DUMP-FILE the newest *.dump file in --dir is restored.
EOF
}

die() {
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit 1
}

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd -- "$script_dir/.." && pwd -P)"

assume_yes=0
dir="$repo_root/.tmp/db-backups"
container=""
database="${POSTGRES_DB:-calculator_dev}"
user="${POSTGRES_USER:-calculator}"
dump_file=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --yes)
      assume_yes=1
      shift
      ;;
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
    --)
      shift
      if [ "$#" -gt 1 ]; then
        die "only one dump file may be given"
      fi
      if [ "$#" -eq 1 ]; then
        dump_file="$1"
        shift
      fi
      ;;
    -*)
      die "unknown option: $1 (see --help)"
      ;;
    *)
      [ -z "$dump_file" ] || die "only one dump file may be given"
      dump_file="$1"
      shift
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

if [ -z "$dump_file" ]; then
  [ -d "$dir" ] || die "backup directory not found: $dir"
  dir_abs="$(cd -- "$dir" && pwd -P)"
  latest=""
  latest_mtime=-1
  shopt -s nullglob
  for candidate in "$dir_abs"/*.dump; do
    mtime="$(stat -c %Y -- "$candidate")"
    if [ "$mtime" -gt "$latest_mtime" ]; then
      latest_mtime="$mtime"
      latest="$candidate"
    fi
  done
  shopt -u nullglob
  [ -n "$latest" ] || die "no *.dump file found in $dir_abs"
  dump_file="$latest"
fi

[ -f "$dump_file" ] || die "dump file not found: $dump_file"
[ -s "$dump_file" ] || die "dump file is empty: $dump_file"

if [ -z "$container" ]; then
  container="$(detect_container)" ||
    die "no running db container found (use --container NAME)"
fi

if [ "$(podman container inspect --format '{{.State.Running}}' "$container" \
  2> /dev/null || true)" != "true" ]; then
  die "container is not running: $container"
fi

if [ "$assume_yes" -ne 1 ]; then
  if [ ! -t 0 ]; then
    die "refusing to restore on non-interactive stdin without --yes"
  fi
  printf '%s\n' \
    "WARNING: this drops and recreates objects from $dump_file" \
    "in database $database (container $container)." >&2
  printf 'Stop backend and frontend first. Type "yes" to continue: ' >&2
  IFS= read -r reply || reply=""
  case "$reply" in
    y | Y | yes | YES | Yes) ;;
    *) die "aborted" ;;
  esac
fi

printf 'Restoring %s into database %s (container %s) ...\n' \
  "$dump_file" "$database" "$container" >&2

rc=0
podman exec -i "$container" pg_restore \
  --clean \
  --if-exists \
  --no-password \
  --username "$user" \
  --dbname "$database" < "$dump_file" || rc=$?

if [ "$rc" -ne 0 ]; then
  die "pg_restore failed with exit code $rc"
fi

printf 'Restore finished: %s\n' "$database" >&2
