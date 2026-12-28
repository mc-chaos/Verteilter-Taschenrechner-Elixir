#!/usr/bin/env bash
# Linting: shellcheck -x scripts/acceptance.sh
# Testing: bash -n scripts/acceptance.sh; --help; run against the compose stack
# Frameworks: bash, mix/ExUnit, npm/Playwright (test/e2e)
#
# Runs both acceptance levels: the ExUnit suite and the Playwright e2e suite.
# Prints one PASS/FAIL line per level and "Overall : PASS" only when both
# levels pass. Exit status is non-zero if any level fails.
set -euo pipefail

readonly PROG="${0##*/}"

usage() {
  cat <<EOF
Usage: $PROG

Run the ExUnit suite and the Playwright e2e suite (test/e2e) against the
running stack. Prints one PASS/FAIL line per level and an overall result.
Uses the project-local Mix installation (.tools/mix, .tools/hex) when present
and falls back to MIX_HOME/HEX_HOME from the environment or the system Mix.
EOF
}

die() {
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit 1
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    *)
      die "unknown argument: $1 (see --help)"
      ;;
  esac
done

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd -- "$script_dir/.." && pwd -P)"

if [ -z "${MIX_HOME:-}" ] && [ -d "$repo_root/.tools/mix" ]; then
  export MIX_HOME="$repo_root/.tools/mix"
fi
if [ -z "${HEX_HOME:-}" ] && [ -d "$repo_root/.tools/hex" ]; then
  export HEX_HOME="$repo_root/.tools/hex"
fi
export MIX_ENV=test

exunit_rc=0
(
  cd "$repo_root"
  mix test
) || exunit_rc=$?

if [ "$exunit_rc" -eq 0 ]; then
  printf 'ExUnit : PASS\n'
else
  printf 'ExUnit : FAIL (exit %s)\n' "$exunit_rc"
fi

e2e_dir="$repo_root/test/e2e"
playwright_rc=0

if [ ! -d "$e2e_dir" ] || [ ! -f "$e2e_dir/package.json" ]; then
  printf 'Playwright : FAIL (test/e2e not present)\n'
  playwright_rc=1
else
  (
    cd "$e2e_dir"
    npm run acceptance
  ) || playwright_rc=$?

  if [ "$playwright_rc" -eq 0 ]; then
    printf 'Playwright : PASS\n'
  else
    printf 'Playwright : FAIL (exit %s)\n' "$playwright_rc"
  fi
fi

if [ "$exunit_rc" -eq 0 ] && [ "$playwright_rc" -eq 0 ]; then
  printf 'Overall : PASS\n'
  exit 0
fi

printf 'Overall : FAIL\n'
exit 1
