#!/usr/bin/env bash
# check-action-pins.sh — GitHub Actions must be pinned to full commit SHAs.
#
# Scans .github/workflows/*.yml and *.yaml for every "uses:" reference.
# Local actions ("uses: ./...") and Docker actions ("uses: docker://...")
# are skipped; every other reference must use owner/repo@<40 lowercase hex>.
# Mutable tags and short SHAs are rejected.
#
# Usage: scripts/check-action-pins.sh [workflow-dir]
# Default workflow dir: .github/workflows
set -euo pipefail

workflow_dir="${1:-.github/workflows}"

if [[ ! -d "$workflow_dir" ]]; then
  printf 'check-action-pins: workflow directory not found: %s\n' "$workflow_dir" >&2
  exit 2
fi

shopt -s nullglob
files=("$workflow_dir"/*.yml "$workflow_dir"/*.yaml)
shopt -u nullglob

if [[ ${#files[@]} -eq 0 ]]; then
  printf 'check-action-pins: no workflow files found in %s\n' "$workflow_dir" >&2
  exit 2
fi

awk '
BEGIN {
  checked = 0
  violations = 0
}
{
  line = $0
  sub(/#.*/, "", line)
  if (line !~ /^[[:space:]]*(-[[:space:]]+)?uses:[[:space:]]+/) {
    next
  }
  ref = line
  sub(/^[[:space:]]*(-[[:space:]]+)?uses:[[:space:]]+/, "", ref)
  sub(/[[:space:]]+$/, "", ref)

  if (ref ~ /^\.\// || ref ~ /^docker:\/\//) {
    next
  }

  checked++
  ok = 0
  at = index(ref, "@")
  if (at > 0) {
    name = substr(ref, 1, at - 1)
    rev = substr(ref, at + 1)
    if (name ~ "^[^/[:space:]]+/[^/[:space:]]+(/[^/[:space:]]+)*$" &&
        rev ~ /^[0-9a-f]+$/ && length(rev) == 40) {
      ok = 1
    }
  }
  if (!ok) {
    printf "%s:%d: unpinned action reference: %s\n", FILENAME, FNR, $0
    violations++
  }
}
END {
  if (violations > 0) {
    printf "check-action-pins: %d violation(s) in %d checked action reference(s)\n", violations, checked > "/dev/stderr"
    exit 1
  }
  printf "check-action-pins: %d action reference(s) checked, all pinned to full commit SHAs\n", checked
}
' "${files[@]}"
