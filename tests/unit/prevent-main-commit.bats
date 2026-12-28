#!/usr/bin/env bats
# Tests for the pre-commit hook
# .githooks/hooks/pre-commit/090-prevent-main-commit.
#
# The hook is run through the real dispatcher: the scratch repository gets a
# copy of .githooks/autohook.sh and the hook itself, and .git/hooks/pre-commit
# is a symlink to ../../.githooks/autohook.sh, exactly as Git calls it.
#
# Required behaviour: a direct commit on main is rejected; commits on other
# branches succeed; merge commits on main (MERGE_HEAD exists) are allowed.
#
# All temporary paths live under <worktree>/tmp/ (gitignored). Cleanup uses
# `find -depth -delete` because rm is unavailable in this lane.

setup() {
  WT_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd -P)"
  AUTOHOOK_SRC="$WT_ROOT/.githooks/autohook.sh"
  HOOK_SRC="$WT_ROOT/.githooks/hooks/pre-commit/090-prevent-main-commit"

  if [ ! -f "$AUTOHOOK_SRC" ]; then
    fail "autohook.sh not found: $AUTOHOOK_SRC"
  fi
  if [ ! -f "$HOOK_SRC" ]; then
    fail "hook not found: $HOOK_SRC"
  fi

  SCRATCH="$WT_ROOT/tmp/prevent-main-commit-bats.$BATS_TEST_NUMBER"
  if [ -d "$SCRATCH" ]; then
    find "$SCRATCH" -depth -delete
  fi
  TEST_REPO="$SCRATCH/repo"
  mkdir -p "$SCRATCH/tmpdir"
  export TMPDIR="$SCRATCH/tmpdir"

  # --template= suppresses global hook templates.
  git init -q --template= "$TEST_REPO"
  # Force the branch name regardless of the user's init.defaultBranch.
  git -C "$TEST_REPO" symbolic-ref HEAD refs/heads/main

  mkdir -p "$TEST_REPO/.git/hooks"
  mkdir -p "$TEST_REPO/.githooks/hooks/pre-commit"
  cat "$AUTOHOOK_SRC" >"$TEST_REPO/.githooks/autohook.sh"
  chmod +x "$TEST_REPO/.githooks/autohook.sh"
  cat "$HOOK_SRC" >"$TEST_REPO/.githooks/hooks/pre-commit/090-prevent-main-commit"
  chmod +x "$TEST_REPO/.githooks/hooks/pre-commit/090-prevent-main-commit"
  ln -s ../../.githooks/autohook.sh "$TEST_REPO/.git/hooks/pre-commit"

  git -C "$TEST_REPO" config --local user.name "Test User"
  git -C "$TEST_REPO" config --local user.email "test@example.invalid"
  git -C "$TEST_REPO" config --local commit.gpgsign false
  git -C "$TEST_REPO" config --local core.hooksPath .git/hooks

  # Initial commit on main: bypass the hook so the fixture can be created.
  printf 'init\n' >"$TEST_REPO/README.md"
  git -C "$TEST_REPO" add README.md
  git -C "$TEST_REPO" commit -q --no-verify -m "init"
}

teardown() {
  if [ -n "${SCRATCH:-}" ] && [ -d "$SCRATCH" ]; then
    find "$SCRATCH" -depth -delete
  fi
}

@test "direct commit on main is rejected and no commit is created" {
  cd "$TEST_REPO"
  printf 'change\n' >file.txt
  git add file.txt
  before="$(git rev-list --count HEAD)"

  run git commit -m "direct commit on main"

  [ "$status" -ne 0 ]
  # The error must mention main and come from the hook, not from an unrelated
  # Git failure.
  [[ "$output" == *main* ]]
  [ "$(git rev-list --count HEAD)" -eq "$before" ]
  [ "$(git log -1 --pretty=%s)" = "init" ]
}

@test "commit on a feature branch succeeds" {
  cd "$TEST_REPO"
  git checkout -q -b feature
  printf 'feature\n' >feature.txt
  git add feature.txt
  before="$(git rev-list --count HEAD)"

  run git commit -m "feature commit"

  [ "$status" -eq 0 ]
  [ "$(git rev-list --count HEAD)" -eq "$((before + 1))" ]
  [ "$(git log -1 --pretty=%s)" = "feature commit" ]
}

@test "merge commit on main is allowed" {
  cd "$TEST_REPO"
  git checkout -q -b feature
  printf 'merge\n' >merge.txt
  git add merge.txt
  git commit -q -m "feature work"
  git checkout -q main

  GIT_EDITOR=true run git merge --no-ff -m "Merge feature" feature

  [ "$status" -eq 0 ]
  [ "$(git log -1 --pretty=%s)" = "Merge feature" ]
  # A true merge commit has two parents: HEAD + first parent + second parent.
  [ "$(git rev-list --parents -n 1 HEAD | wc -w)" -eq 3 ]
}
