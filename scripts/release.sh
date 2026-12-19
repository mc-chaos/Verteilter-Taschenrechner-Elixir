#!/usr/bin/env bash
# Linting: shellcheck scripts/release.sh
# Testing: bash -n scripts/release.sh; scripts/release.sh --help; scripts/release.sh --dry-run
# Frameworks: bash, git, commitizen (optional)
#
# Implementiert den Release-Ablauf aus docs/workflow.md Abschnitt 5:
#  1. naechste Version anzeigen (Dry-Run, Standard),
#  2. Version in jede Versionsquelle schreiben (--apply),
#  3. den Tag-Befehl ausgeben.
# Das Skript committet nicht, erstellt keinen Tag und pusht nichts.

set -euo pipefail

readonly PROG="${0##*/}"
readonly SEMVER_RE='^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$'
readonly CZ_SPEC='commitizen==4.20.1'

usage() {
  cat <<EOF
Usage: $PROG [OPTIONS]

Show the current version sources and the next version (dry-run, default),
or write the new version to every source.

Version sources:
  pyproject.toml   [project].version  (first source, docs/workflow.md 5)
  package.json     version            (if present)
  VERSION          first non-empty line
  mix.exs          root and apps/*/mix.exs (written, not the first source)

Options:
  --dry-run          Preview only; write nothing (default).
  --apply            Write the new version to every source.
  --version X.Y.Z    Use this version instead of deriving it with commitizen.
  -h, --help         Show this help.

Exit codes:
  0  success
  1  usage or validation error
  2  next version could not be determined

Notes:
  - Deriving the next version needs commitizen (\`cz\`) and a baseline tag.
  - CHANGELOG.md is maintained manually (Keep a Changelog).
  - The script prints the tag command but never runs it.
EOF
}

die() {
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit 1
}

warn() {
  printf '%s: %s\n' "$PROG" "$*" >&2
}

# --- argument parsing (before any repository access, so --help works) ------

mode=dry-run
mode_seen=""
opt_version=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run | --apply)
      if [ -n "$mode_seen" ] && [ "$mode_seen" != "$1" ]; then
        die "--dry-run und --apply schliessen sich aus"
      fi
      mode_seen="$1"
      if [ "$1" = "--apply" ]; then mode=apply; else mode=dry-run; fi
      ;;
    --version)
      [ "$#" -ge 2 ] || die "--version braucht einen Wert"
      opt_version="$2"
      shift
      ;;
    --version=*)
      opt_version="${1#*=}"
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      die "unbekannte Option: $1 (siehe --help)"
      ;;
  esac
  shift
done

if [ -n "$opt_version" ] && ! [[ "$opt_version" =~ $SEMVER_RE ]]; then
  die "ungueltige Version '$opt_version' (erwartet MAJOR.MINOR.PATCH)"
fi

# --- repository and version sources ---------------------------------------

root="$(git rev-parse --show-toplevel 2>/dev/null)" ||
  die "kein Git-Repository gefunden"

pyproject="$root/pyproject.toml"
version_file="$root/VERSION"
package_json="$root/package.json"

mix_files=()
while IFS= read -r file; do
  mix_files+=("$file")
done < <(
  find "$root" -name mix.exs \
    -not -path '*/.git/*' \
    -not -path '*/deps/*' \
    -not -path '*/_build/*' \
    -not -path '*/.agents/*' |
    sort
)

read_pyproject_version() {
  sed -n 's/^version[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | head -n 1
}

read_plain_version() {
  awk 'NF { print; exit }' "$1" | tr -d '[:space:]'
}

read_package_json_version() {
  sed -n 's/^[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | head -n 1
}

read_mix_version() {
  sed -n 's/.*version:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | head -n 1
}

# First existing source in the documented order: pyproject, package.json, VERSION.
first_source=""
first_version=""
if [ -f "$pyproject" ]; then
  first_source="pyproject.toml"
  first_version="$(read_pyproject_version "$pyproject")"
elif [ -f "$package_json" ]; then
  first_source="package.json"
  first_version="$(read_package_json_version "$package_json")"
elif [ -f "$version_file" ]; then
  first_source="VERSION"
  first_version="$(read_plain_version "$version_file")"
fi

show_sources() {
  printf 'Version sources in %s\n' "$root"
  printf '  %-28s %s\n' "pyproject.toml (first)" \
    "$([ -f "$pyproject" ] && read_pyproject_version "$pyproject" || echo '-')"
  if [ -f "$package_json" ]; then
    printf '  %-28s %s\n' "package.json" "$(read_package_json_version "$package_json")"
  fi
  printf '  %-28s %s\n' "VERSION" \
    "$([ -f "$version_file" ] && read_plain_version "$version_file" || echo '-')"
  local file
  for file in "${mix_files[@]}"; do
    printf '  %-28s %s\n' "${file#"$root"/}" "$(read_mix_version "$file")"
  done
}

next_version() {
  if [ -n "$opt_version" ]; then
    printf '%s\n' "$opt_version"
    return 0
  fi
  local -a cz_cmd
  if command -v cz >/dev/null 2>&1; then
    cz_cmd=(cz)
  elif command -v uvx >/dev/null 2>&1; then
    cz_cmd=(uvx --from "$CZ_SPEC" cz)
  else
    warn "commitizen (cz/uvx) fehlt"
    return 2
  fi
  (cd "$root" && "${cz_cmd[@]}" bump --get-next --yes 2>/dev/null) || return 2
}

show_sources

next="$(next_version)" || {
  if [ "$mode" = apply ]; then
    die "naechste Version nicht bestimmbar; --version X.Y.Z angeben"
  fi
  warn "naechste Version nicht bestimmbar (kein Baseline-Tag oder commitizen fehlt)"
  printf '\nDry-run: nothing written. Current first source (%s) = %s\n' \
    "${first_source:-none}" "${first_version:-unknown}"
  exit 0
}

printf '\nNext version: %s\n' "$next"

if [ "$mode" = dry-run ]; then
  printf 'Dry-run: nothing written.\n'
  exit 0
fi

# --- validate every target before writing ---------------------------------

[ -n "$first_source" ] || die "keine Versionsquelle gefunden"

if [ -f "$pyproject" ]; then
  count="$(grep -cE '^version[[:space:]]*=' "$pyproject" || true)"
  [ "$count" -eq 1 ] ||
    die "erwarte genau eine version-Zeile in pyproject.toml, gefunden: $count"
fi

if [ -f "$version_file" ]; then
  [ -s "$version_file" ] || die "VERSION ist leer"
fi

for file in "${mix_files[@]}"; do
  count="$(grep -cE 'version:[[:space:]]*"' "$file" || true)"
  [ "$count" -eq 1 ] ||
    die "erwarte genau eine version:-Zeile in ${file#"$root"/}, gefunden: $count"
done

# --- write every source ---------------------------------------------------

write_replacement() {
  local file="$1" pattern="$2"
  local tmp
  tmp="$(mktemp "${file}.XXXXXX")"
  # shellcheck disable=SC2064 # expand paths now, not at trap time
  trap "rm -f $(printf '%q' "$tmp")" RETURN
  sed -E "$pattern" "$file" >"$tmp"
  chmod --reference="$file" "$tmp"
  mv "$tmp" "$file"
  trap - RETURN
}

if [ -f "$pyproject" ]; then
  write_replacement "$pyproject" \
    "s/^(version[[:space:]]*=[[:space:]]*)\"[^\"]*\"/\\1\"$next\"/"
fi

if [ -f "$version_file" ]; then
  printf '%s\n' "$next" >"$version_file"
fi

for file in "${mix_files[@]}"; do
  write_replacement "$file" \
    "s/(version:[[:space:]]*)\"[^\"]*\"/\\1\"$next\"/"
done

printf '\nWrote %s to all sources.\n' "$next"
printf 'Next steps (not executed by this script):\n'
printf '  git commit -am "chore(release): bump version to %s"\n' "$next"
printf '  git tag "v%s"\n' "$next"
printf '  git push origin "v%s"\n' "$next"
