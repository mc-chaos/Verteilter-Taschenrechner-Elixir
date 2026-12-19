#!/usr/bin/env bash
# Linting: shellcheck scripts/worktree.sh
# Testing: bash -n scripts/worktree.sh; scripts/worktree.sh --help
# Frameworks: git
#
# Wrapper um `git worktree` nach der Projektkonvention: ein Worktree je Task
# unter worktrees/<branch>, angelegt vom Haupt-Checkout aus. Die Befehle sind
# idempotent - ein vorhandener Worktree wird beim Anlegen nicht neu erzeugt,
# ein fehlender beim Entfernen nicht als Fehler gemeldet.
#
# Usage:
#   scripts/worktree.sh create <branch> [base]
#   scripts/worktree.sh list
#   scripts/worktree.sh remove <branch>
#
# create legt worktrees/<branch> an. Existiert der Branch bereits, wird er
# ausgecheckt, sonst neu von <base> (Default: HEAD) erzeugt.
# remove entfernt nur den Worktree, nicht den Branch. Ein Worktree mit
# ungesicherten Änderungen wird bewusst nicht mit --force entfernt.

set -euo pipefail

worktree_dir="worktrees"

usage() {
  cat <<'EOF'
Usage: scripts/worktree.sh <command> [args]

Commands:
  create <branch> [base]  Create worktrees/<branch> on <branch> (from <base>).
                          No-op if the worktree already exists.
  list                    List all worktrees (git worktree list).
  remove <branch>         Remove worktrees/<branch>. No-op if it is absent.
                          Refuses to discard uncommitted changes.
  help, --help, -h        Show this help.
EOF
}

# Immer vom Haupt-Checkout aus arbeiten: In einem verknüpften Worktree zeigt
# git-common-dir auf das .git des Haupt-Checkouts, dort liegt worktrees/.
if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "worktree.sh: no git repository found." >&2
  exit 1
fi
common_dir="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
if [ -n "$common_dir" ]; then
  main_root="$(dirname "$common_dir")"
else
  main_root="$(git rev-parse --show-toplevel)"
fi
cd "$main_root"

validate_branch() {
  local branch="$1"
  if [ -z "$branch" ]; then
    echo "worktree.sh: branch name missing." >&2
    usage >&2
    exit 2
  fi
  # check-ref-format lehnt auch Pfadtraversal (..), fuehrende - und // ab.
  if ! git check-ref-format --branch "$branch" >/dev/null 2>&1; then
    echo "worktree.sh: invalid branch name: $branch" >&2
    exit 2
  fi
}

cmd_create() {
  local branch="$1"
  local base="${2:-}"
  local path="${worktree_dir}/${branch}"

  if [ -e "$path" ]; then
    if git -C "$path" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
      echo "Worktree already exists: $path (no-op)"
      return 0
    fi
    echo "worktree.sh: path exists but is not a git worktree: $path" >&2
    return 1
  fi

  if git show-ref --verify --quiet "refs/heads/${branch}"; then
    if [ -n "$base" ]; then
      echo "worktree.sh: branch ${branch} exists, ignoring base ${base}." >&2
    fi
    git worktree add "$path" "$branch"
  else
    if [ -n "$base" ] && ! git rev-parse --verify --quiet "${base}^{commit}" >/dev/null; then
      echo "worktree.sh: base not found: $base" >&2
      exit 2
    fi
    if [ -n "$base" ]; then
      git worktree add "$path" -b "$branch" "$base"
    else
      git worktree add "$path" -b "$branch"
    fi
  fi
  echo "Worktree created: $path (branch ${branch})"
}

cmd_list() {
  git worktree list
}

cmd_remove() {
  local branch="$1"
  local path="${worktree_dir}/${branch}"

  if [ ! -e "$path" ]; then
    echo "No worktree at $path (no-op)"
    return 0
  fi

  # Ohne --force: git worktree remove verweigert ungesicherte Aenderungen.
  git worktree remove "$path"
  git worktree prune
  echo "Worktree removed: $path"
  echo "Branch remains: git branch -d ${branch}"
}

command="${1:-}"
case "$command" in
  create)
    shift
    if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
      usage >&2
      exit 2
    fi
    validate_branch "$1"
    cmd_create "$@"
    ;;
  list)
    shift
    if [ "$#" -ne 0 ]; then
      echo "worktree.sh: list takes no arguments." >&2
      usage >&2
      exit 2
    fi
    cmd_list
    ;;
  remove)
    shift
    if [ "$#" -ne 1 ]; then
      usage >&2
      exit 2
    fi
    validate_branch "$1"
    cmd_remove "$1"
    ;;
  help | --help | -h)
    usage
    ;;
  "")
    usage >&2
    exit 2
    ;;
  *)
    echo "worktree.sh: unknown command: $command" >&2
    usage >&2
    exit 2
    ;;
esac
