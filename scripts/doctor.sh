#!/bin/bash
# Linting: shellcheck scripts/doctor.sh
# Testing: bash -n scripts/doctor.sh; manuell
# Frameworks: git, jq, uv, python3

set -uo pipefail

oks=0
failures=0
warnings=0
skipped=0

ok() {
  echo "[ok]   $1"
  oks=$((oks + 1))
}
na() {
  echo "[n/a]  $1"
  skipped=$((skipped + 1))
}
warn() {
  echo "[warn] $1"
  warnings=$((warnings + 1))
}
fail() {
  echo "[fail] $1"
  failures=$((failures + 1))
}

# Fuehrt ein beratendes Pruefskript aus und uebersetzt seine Zeilen
# "[prefix] WARN|OK|SKIP|INFO text" in die doctor-Zaehler. Der Exitcode des
# Skripts zaehlt nicht - diese Pruefungen sind Hinweise, keine Gates.
advisory() {
  local label="$1" script="$2" output line kind rest
  if [ ! -f "$script" ]; then
    na "$label: $script fehlt"
    return 0
  fi
  output="$(bash "$script" 2>&1 || true)"
  if [ -z "$output" ]; then
    na "$label: keine Ausgabe"
    return 0
  fi
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    if [[ "$line" =~ ^\[[^]]+\]\ (WARN|OK|SKIP|INFO)\ (.*)$ ]]; then
      kind="${BASH_REMATCH[1]}"
      rest="${BASH_REMATCH[2]}"
      case "$kind" in
        WARN) warn "$label: $rest" ;;
        OK) ok "$label: $rest" ;;
        SKIP | INFO) na "$label: $rest" ;;
      esac
    else
      warn "$label: $line"
    fi
  done <<< "$output"
}

# Immer vom Repository-Root aus arbeiten, damit die Ergebnisse nicht von
# dem Verzeichnis abhängen, aus dem das Skript aufgerufen wurde.
repo_root=""
if git rev-parse --git-dir >/dev/null 2>&1; then
  repo_root="$(git rev-parse --show-toplevel)"
  cd "$repo_root" || echo "[warn] Wechsel ins Repository-Root fehlgeschlagen"
fi

echo "== Startprobe =="

if [ -n "$repo_root" ]; then
  ok "Git-Repository ($repo_root)"
else
  fail "kein Git-Repository"
fi

# Tatsächlichen Hook-Pfad bestimmen: core.hooksPath hat Vorrang vor
# dem Standard .git/hooks.
hooks_path=""
if [ -n "$repo_root" ]; then
  configured_hooks="$(git config --get core.hooksPath 2>/dev/null || true)"
  if [ -n "$configured_hooks" ]; then
    case "$configured_hooks" in
    /*) hooks_path="$configured_hooks" ;;
    *) hooks_path="$repo_root/$configured_hooks" ;;
    esac
    ok "core.hooksPath gesetzt ($configured_hooks)"
  else
    hooks_path="$(git rev-parse --git-path hooks)"
    case "$hooks_path" in
    /*) ;;
    *) hooks_path="$repo_root/$hooks_path" ;;
    esac
  fi
fi

# Erwartete Hook-Typen aus den vorhandenen Verzeichnissen ableiten.
# Dadurch werden auch die post-Hooks (post-checkout, post-merge) geprüft.
expected_hooks=()
if [ -d .githooks/hooks ]; then
  for hook_dir in .githooks/hooks/*/; do
    [ -d "$hook_dir" ] || continue
    expected_hooks+=("$(basename "$hook_dir")")
  done
else
  warn ".githooks/hooks/ fehlt"
fi

echo "== Hooks =="

if [ -n "$hooks_path" ] && [ "${#expected_hooks[@]}" -gt 0 ]; then
  for hook in "${expected_hooks[@]}"; do
    hook_link="$hooks_path/$hook"
    if [ -e "$hook_link" ] || [ -L "$hook_link" ]; then
      ok "Hook ${hook} installiert"
    else
      fail "Hook ${hook} fehlt (bash .githooks/autohook.sh install)"
    fi
  done

  for hook in "${expected_hooks[@]}"; do
    hook_link="$hooks_path/$hook"
    if [ -L "$hook_link" ]; then
      hook_target="$(readlink "$hook_link")"
      if [ "$(basename "$hook_target")" = "autohook.sh" ]; then
        ok "Hook ${hook} verweist auf autohook.sh"
      else
        fail "Hook ${hook} verweist nicht auf autohook.sh (-> ${hook_target})"
      fi
    elif [ -e "$hook_link" ]; then
      fail "Hook ${hook} ist kein Symlink auf autohook.sh"
    fi
  done
elif [ "${#expected_hooks[@]}" -eq 0 ]; then
  warn "keine Hook-Typen unter .githooks/hooks/ gefunden"
fi

# Alle Hook-Skripte müssen ausführbar sein.
if [ -d .githooks/hooks ]; then
  not_executable=0
  while IFS= read -r -d '' hook_script; do
    if [ ! -x "$hook_script" ]; then
      fail "Hook-Skript nicht ausführbar: $hook_script"
      not_executable=1
    fi
  done < <(find .githooks/hooks -type f -print0)
  if [ "$not_executable" -eq 0 ]; then
    ok "alle Hook-Skripte ausführbar"
  fi
fi

echo "== Python (optional) =="

# uv/python3 nur prüfen, wenn das Projekt Python-Dateien enthält.
has_python=0
if [ -f pyproject.toml ] || [ -f uv.lock ]; then
  has_python=1
fi

if [ "$has_python" -eq 1 ]; then
  if command -v uv >/dev/null 2>&1; then
    ok "uv vorhanden"
    if [ -f uv.lock ]; then
      if uv lock --check >/dev/null 2>&1; then
        ok "uv.lock konsistent"
      else
        fail "uv.lock passt nicht zu pyproject.toml"
      fi
    else
      warn "uv.lock fehlt"
    fi
  else
    warn "uv nicht installiert (pyproject.toml/uv.lock vorhanden)"
  fi

  if command -v python3 >/dev/null 2>&1; then
    ok "python3 vorhanden"
  else
    warn "python3 nicht installiert (pyproject.toml/uv.lock vorhanden)"
  fi
else
  na "uv/python3: nicht anwendbar (kein pyproject.toml/uv.lock)"
fi

echo "== Versionsquelle =="

# Sprachneutral: die erste vorhandene Quelle gewinnt, analog zu
# .githooks/hooks/pre-push/020-tag-version-consistency.
version_source=""
if [ -f pyproject.toml ]; then
  version_source="pyproject.toml ([project].version)"
elif [ -f package.json ]; then
  version_source="package.json (.version)"
elif [ -f VERSION ]; then
  version_source="VERSION"
fi

if [ -n "$version_source" ]; then
  ok "Versionsquelle: $version_source"
else
  warn "keine Versionsquelle (pyproject.toml, package.json oder VERSION) – SemVer-Pflicht: eine Quelle anlegen"
fi

echo "== Werkzeuge =="

# GitHub-CLI: für Pull Requests nützlich, aber nicht zwingend (warn).
if command -v gh >/dev/null 2>&1; then
  ok "gh vorhanden"
  if gh auth status >/dev/null 2>&1; then
    ok "gh angemeldet"
  else
    warn "gh nicht angemeldet (gh auth login)"
  fi
else
  warn "gh fehlt (GitHub-CLI für Pull Requests)"
fi

# Der Backlog-Wrapper ist Teil des Repositories und muss ausführbar sein.
if [ -f scripts/backlog.sh ] && [ -x scripts/backlog.sh ]; then
  ok "scripts/backlog.sh vorhanden und ausführbar"
else
  fail "scripts/backlog.sh fehlt oder ist nicht ausführbar"
fi

# Container-Laufzeit: lokal für Datenbank, Queue und Compose-Stack (warn).
if command -v podman >/dev/null 2>&1; then
  ok "podman vorhanden"
else
  warn "podman fehlt (rootless Podman)"
fi
if command -v podman-compose >/dev/null 2>&1; then
  ok "podman-compose vorhanden"
else
  warn "podman-compose fehlt"
fi

# Elixir/Mix: Kernwerkzeug dieses Projekts; MIX_HOME kommt aus .tools/mix
# des Checkouts oder - in einem Worktree - aus dem Haupt-Checkout.
if command -v mix >/dev/null 2>&1; then
  ok "mix vorhanden"
  mix_home=""
  if [ -d .tools/mix ]; then
    mix_home="$PWD/.tools/mix"
  else
    common_dir="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
    if [ -n "$common_dir" ] && [ -d "$(dirname "$common_dir")/.tools/mix" ]; then
      mix_home="$(dirname "$common_dir")/.tools/mix"
    fi
  fi
  if [ -n "$mix_home" ]; then
    ok "MIX_HOME verfügbar ($mix_home)"
  else
    warn "MIX_HOME nicht gefunden (.tools/mix fehlt, siehe README Setup)"
  fi
else
  fail "mix fehlt (Elixir installieren)"
fi

echo "== Branch-Muster =="

if [ ! -d backlog ]; then
  na "Branch-Muster: backlog/ fehlt (Pre-Projekt)"
elif [ "${BRANCH_CHECK:-}" = "off" ]; then
  ok "Branch-Muster: BRANCH_CHECK=off"
else
  # Default in einer eigenen Zuweisung: In "${VAR:-...{4}...}" würde das
  # "}" nach "{4}" die Parameter-Expansion vorzeitig schließen.
  branch_pattern="${BRANCH_PATTERN:-}"
  if [ -z "$branch_pattern" ]; then
    branch_pattern='^(M[0-9]+(\.[0-9]+)?/task-[0-9]+(\.[0-9]+)?(-[a-z0-9-]+)?|backlog/[0-9]{4}-[0-9]{2}-[0-9]{2})$'
  fi
  current_branch=""
  if [ -n "$repo_root" ]; then
    current_branch="$(git symbolic-ref --short HEAD 2>/dev/null || true)"
  fi
  if [ -z "$current_branch" ]; then
    warn "Branch-Muster: aktueller Branch nicht ermittelbar (Detached HEAD?)"
  elif [ "$current_branch" = "main" ]; then
    na "Branch-Muster: '$current_branch' ist geschützt und wird nicht geprüft"
  elif [[ "$current_branch" =~ $branch_pattern ]]; then
    ok "Branch-Muster: '$current_branch' entspricht dem Muster"
  else
    warn "Branch-Muster: '$current_branch' entspricht nicht '$branch_pattern' (Overrides: BRANCH_PATTERN, BRANCH_CHECK=off)"
  fi
fi

echo "== Dateien =="

if [ ! -f skills-lock.json ]; then
  warn "skills-lock.json fehlt"
elif command -v jq >/dev/null 2>&1; then
  if jq empty skills-lock.json >/dev/null 2>&1; then
    ok "skills-lock.json gültig"
  else
    fail "skills-lock.json ungültig"
  fi
elif command -v python3 >/dev/null 2>&1; then
  if python3 -m json.tool skills-lock.json >/dev/null 2>&1; then
    ok "skills-lock.json gültig"
  else
    fail "skills-lock.json ungültig"
  fi
else
  warn "skills-lock.json nicht prüfbar (jq und python3 fehlen)"
fi

# Lokale Lockfile-Eintraege (skillPathScope "project") muessen auf eine
# existierende Datei zeigen. Eintraege mit Scope "upstream" verweisen auf das
# Upstream-Repository und werden hier nicht geprueft.
if [ -f skills-lock.json ] && command -v jq >/dev/null 2>&1; then
  local_paths=$(jq -r '.skills // {} | to_entries[] | select(.value.skillPathScope == "project") | .value.skillPath' skills-lock.json 2>/dev/null || true)
  if [ -z "$local_paths" ]; then
    na "skills-lock.json: keine lokalen Einträge"
  else
    missing_paths=""
    while IFS= read -r skill_path; do
      [ -n "$skill_path" ] || continue
      [ -f "$skill_path" ] || missing_paths="${missing_paths}${missing_paths:+, }${skill_path}"
    done <<<"$local_paths"
    if [ -n "$missing_paths" ]; then
      warn "skills-lock.json: lokale Einträge ohne Datei: $missing_paths"
    else
      ok "skills-lock.json: lokale Einträge vorhanden"
    fi
  fi
fi

# Die Projektkonfiguration muss die nativen Berechtigungen fuer den Orchestrator
# unter agents.orchestrator.permissions enthalten. Ohne sie faellt das Projekt
# auf die Grundregel zurueck, die jede nicht abgedeckte Aktion erlaubt.
# opencode.jsonc ist JSONC und wird deshalb vor dem Parsen von Kommentaren
# befreit - stringbewusst, denn ein Muster wie ".bus/**" enthaelt die
# Zeichenfolge "/*", die ein naiver Regex sonst mit einem spaeteren "*/"
# verkettet. Fehlt python3, greift eine grobe Textpruefung als Ersatz.
if [ ! -f opencode.jsonc ]; then
  fail "opencode.jsonc fehlt"
elif command -v python3 >/dev/null 2>&1; then
  if python3 -c 'import json,sys
src = open("opencode.jsonc", encoding="utf-8").read()
out = []
i = 0
n = len(src)
in_str = False
while i < n:
    c = src[i]
    if in_str:
        out.append(c)
        if c == "\\" and i + 1 < n:
            out.append(src[i + 1])
            i += 2
            continue
        if c == "\"":
            in_str = False
        i += 1
        continue
    if c == "\"":
        in_str = True
        out.append(c)
        i += 1
        continue
    if c == "/" and i + 1 < n and src[i + 1] == "/":
        j = src.find("\n", i)
        if j < 0:
            break
        i = j
        continue
    if c == "/" and i + 1 < n and src[i + 1] == "*":
        j = src.find("*/", i + 2)
        if j < 0:
            break
        i = j + 2
        continue
    out.append(c)
    i += 1
perm = json.loads("".join(out)).get("agents", {}).get("orchestrator", {}).get("permissions")
sys.exit(0 if isinstance(perm, list) and len(perm) > 0 else 1)' >/dev/null 2>&1; then
    ok "opencode.jsonc: agents.orchestrator.permissions vorhanden"
  else
    fail "opencode.jsonc: agents.orchestrator.permissions fehlt oder ist keine nicht-leere Liste"
  fi
elif grep -q '"orchestrator"' opencode.jsonc && grep -q '"permissions"' opencode.jsonc; then
  ok "opencode.jsonc: agents.orchestrator.permissions vorhanden (Textprüfung)"
else
  fail "opencode.jsonc: agents.orchestrator.permissions fehlt"
fi

if [ -n "$repo_root" ]; then
  worktree_count=$(git worktree list | wc -l)
  if [ "$worktree_count" -gt 1 ]; then
    ok "Worktrees: $((worktree_count - 1)) zusätzlich"
  else
    ok "keine zusätzlichen Worktrees"
  fi
fi

if [ -d backlog ]; then
  ok "Backlog initialisiert"
else
  warn "Backlog nicht initialisiert (backlog init ausführen)"
fi

echo "== Skill-Review =="

advisory "Skill-Review" scripts/skills-review-check.sh

echo "== Dokumentations-Links =="

advisory "Dokumentation" scripts/check-docs.sh

echo "== Backlog in Worktrees =="

# Verknuepfte Worktrees mit nicht-leerem backlog/-Status melden (nur warn).
if [ -n "$repo_root" ]; then
  worktree_paths=()
  while IFS= read -r line; do
    case "$line" in
    "worktree "*)
      worktree_paths+=("${line#worktree }")
      ;;
    esac
  done < <(git worktree list --porcelain)

  found_dirty=0
  for wt in "${worktree_paths[@]}"; do
    [ -d "$wt" ] || continue
    # Haupt-Checkout ueberspringen
    wt_git_dir="$(git -C "$wt" rev-parse --path-format=absolute --git-dir 2>/dev/null || true)"
    wt_common_dir="$(git -C "$wt" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
    if [ -n "$wt_git_dir" ] && [ -n "$wt_common_dir" ]; then
      wt_git_abs="$(cd "$wt_git_dir" && pwd -P)"
      wt_common_abs="$(cd "$wt_common_dir" && pwd -P)"
      if [ "$wt_git_abs" = "$wt_common_abs" ]; then
        continue
      fi
    fi
    dirty="$(git -C "$wt" status --porcelain -- backlog 2>/dev/null || true)"
    if [ -n "$dirty" ]; then
      warn "Backlog-Aenderungen im Worktree: $wt (nutze scripts/backlog.sh)"
      found_dirty=1
    fi
  done
  if [ "$found_dirty" -eq 0 ]; then
    na "keine Backlog-Aenderungen in verknuepften Worktrees"
  fi
else
  na "Backlog in Worktrees: kein Git-Repository"
fi

echo "== Backlog-Hygiene =="

# Hygiene-Check einbinden, sofern vorhanden. Seine Warnungen zaehlen als
# Warnungen, nicht als harte Fehler - der Check ist ein Hinweis, kein Gate.
hygiene_script="scripts/backlog-hygiene.sh"
if [ ! -f "$hygiene_script" ]; then
  na "Backlog-Hygiene: $hygiene_script fehlt"
else
  hygiene_output="$(bash "$hygiene_script" 2>&1 || true)"
  if [ -z "$hygiene_output" ]; then
    na "Backlog-Hygiene: keine Ausgabe"
  else
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      case "$line" in
        "[backlog-hygiene] WARN "*)
          warn "Backlog-Hygiene: ${line#"[backlog-hygiene] WARN "}"
          ;;
        "[backlog-hygiene] OK "*)
          ok "Backlog-Hygiene: ${line#"[backlog-hygiene] OK "}"
          ;;
        "[backlog-hygiene] SKIP "*)
          na "Backlog-Hygiene: ${line#"[backlog-hygiene] SKIP "}"
          ;;
        "[backlog-hygiene] INFO "*)
          na "Backlog-Hygiene: ${line#"[backlog-hygiene] INFO "}"
          ;;
        *)
          warn "Backlog-Hygiene: $line"
          ;;
      esac
    done <<< "$hygiene_output"
  fi
fi

echo "== Projektstart =="

lib_path="scripts/lib/project-start-checks.sh"
if [ -f "$lib_path" ]; then
  # shellcheck source=/dev/null
  . "$lib_path"
  if [ ! -d backlog ]; then
    na "Projektstart noch nicht begonnen (backlog/ fehlt)"
  else
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      case "$line" in
      "OK "*"(entfaellt:"*)
        na "Projektstart: $line"
        ;;
      "OK "*)
        ok "Projektstart: ${line#OK }"
        ;;
      "FEHLT "*)
        fail "Projektstart: ${line#FEHLT } (siehe docs/project-start.md)"
        ;;
      *)
        warn "Projektstart: $line"
        ;;
      esac
    done < <(project_start_direct_checks "$repo_root")
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      case "$line" in
      "OK "*)
        ok "Projektstart: ${line#OK }"
        ;;
      "FEHLT "*)
        fail "Projektstart: ${line#FEHLT } (siehe docs/project-start.md)"
        ;;
      *)
        warn "Projektstart: $line"
        ;;
      esac
    done < <(project_start_marker_checks "$repo_root")
  fi
else
  warn "scripts/lib/project-start-checks.sh fehlt"
fi

echo "== Ergebnis: ${oks} ok, ${warnings} Warnungen, ${failures} Fehler, ${skipped} nicht anwendbar =="
if [ "$failures" -ne 0 ]; then
  exit 1
fi
exit 0
