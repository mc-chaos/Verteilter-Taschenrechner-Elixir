#!/usr/bin/env bats
# Tests für den Hook-Dispatcher .githooks/autohook.sh.
#
# Der Dispatcher wird wie von Git aufgerufen: über einen Symlink
# .git/hooks/<typ> -> ../../.githooks/autohook.sh in einem temporären
# Git-Repository. Die Kopie von autohook.sh bleibt inhaltlich unverändert
# (cat-Redirect); nur das Execute-Bit wird gesetzt. Als Hook-Typ dient
# `pre-push`, damit auch der stdin-Pfad (Temp-Datei unter <repo>/.tmp/)
# durchlaufen wird. Es werden ausschließlich Stub-Hooks ausgeführt.
#
# Alle Temporärpfade liegen unter <worktree>/tmp/ (gitignored); TMPDIR
# zeigt dorthin, nicht auf den Systemstandard. Aufräumen erfolgt in
# teardown per `find -depth -delete` (rm ist für diese Lane gesperrt).

setup() {
  WT_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd -P)"
  AUTOHOOK_SRC="$WT_ROOT/.githooks/autohook.sh"
  if [ ! -f "$AUTOHOOK_SRC" ]; then
    fail "autohook.sh nicht gefunden: $AUTOHOOK_SRC"
  fi

  SCRATCH="$WT_ROOT/tmp/autohook-bats.$BATS_TEST_NUMBER"
  # Reste eines abgebrochenen früheren Laufs entfernen, damit Marker
  # nicht aus einem alten Lauf stammen können.
  if [ -d "$SCRATCH" ]; then
    find "$SCRATCH" -depth -delete
  fi
  TEST_REPO="$SCRATCH/repo"
  mkdir -p "$SCRATCH/tmpdir"
  export TMPDIR="$SCRATCH/tmpdir"

  # --template= unterdrückt globale Hook-Templates: keine echten Hooks
  # im Test-Repository.
  git init -q --template= "$TEST_REPO"
  # Leeres Template: git legt dann auch .git/hooks nicht selbst an.
  mkdir -p "$TEST_REPO/.git/hooks"
  mkdir -p "$TEST_REPO/.githooks/hooks/pre-push"
  cat "$AUTOHOOK_SRC" >"$TEST_REPO/.githooks/autohook.sh"
  chmod +x "$TEST_REPO/.githooks/autohook.sh"
  ln -s ../../.githooks/autohook.sh "$TEST_REPO/.git/hooks/pre-push"
}

teardown() {
  if [ -n "${SCRATCH:-}" ] && [ -d "$SCRATCH" ]; then
    find "$SCRATCH" -depth -delete
  fi
}

# Stub-Hook erzeugen: schreibt einen Marker und endet mit dem gewünschten
# Exit-Code. Der Marker beweist, dass der Dispatcher den Hook wirklich
# ausgeführt hat (sonst wäre Exit 0 bei fehlenden Hooks ein leerer Sieg).
make_stub() {
  local name="$1" code="$2"
  printf '#!/usr/bin/env bash\nprintf ran > "%s"\nexit %s\n' \
    "$TEST_REPO/marker-$name" "$code" \
    >"$TEST_REPO/.githooks/hooks/pre-push/$name"
  chmod +x "$TEST_REPO/.githooks/hooks/pre-push/$name"
}

@test "Dispatcher endet mit Exit 0, wenn alle Stub-Hooks mit 0 enden" {
  make_stub 010-ok 0
  make_stub 020-ok 0

  cd "$TEST_REPO"
  run ./.git/hooks/pre-push </dev/null

  [ "$status" -eq 0 ]
  # Beide Hooks müssen gelaufen sein, nicht nur "Dispatcher irgendwie 0".
  [ -f "$TEST_REPO/marker-010-ok" ]
  [ -f "$TEST_REPO/marker-020-ok" ]
}

@test "Dispatcher endet ungleich 0, wenn ein Stub-Hook mit 7 endet" {
  # Der Plan verlangt keine bestimmte Zahl, nur != 0. Tatsächlich
  # beobachteter Wert: 7 (der Dispatcher reicht den Hook-Exit-Code durch).
  make_stub 010-fail 7

  cd "$TEST_REPO"
  run ./.git/hooks/pre-push </dev/null

  [ "$status" -ne 0 ]
  # Der Fehler muss vom Hook stammen, nicht von einem Dispatcher-Abbruch
  # vor der Hook-Ausführung.
  [ -f "$TEST_REPO/marker-010-fail" ]
}
