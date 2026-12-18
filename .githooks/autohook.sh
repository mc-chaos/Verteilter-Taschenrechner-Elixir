#!/usr/bin/env bash
# Linting: shellcheck -x .githooks/autohook.sh
# Testing: bash -n .githooks/autohook.sh; manuell
# Frameworks: git

# Autohook
# A very, very small Git hook manager with focus on automation
# Contributors:   https://github.com/Autohook/Autohook/graphs/contributors
# Version:        2.3.0
# Website:        https://github.com/Autohook/Autohook

set -euo pipefail

if [ "${AUTOHOOK_TRACE:-}" ]; then
	set -x
fi

debugging="${AUTOHOOK_DEBUG:-0}"
debug() {
	case "$debugging" in
		'' | 0 | false | False | FALSE | no | off) return 0 ;;
		*) builtin echo "[Autohook debug] $*" 1>&2 ;;
	esac
}

echo() {
	builtin echo "[Autohook] $*" 1>&2
}

# Resolve the directory containing this script, following symlinks
# portably (no GNU-specific `readlink -f`).
script_dir() {
	local target="$1" link dir
	while [ -L "$target" ]; do
		link="$(readlink "$target")"
		case "$link" in
			/*) target="$link" ;;
			*)
				dir="$(cd "$(dirname "$target")" && pwd -P)"
				target="$dir/$link"
				;;
		esac
	done
	cd "$(dirname "$target")" && pwd -P
}

# Temporary file for hooks that read stdin. Created with mktemp and
# removed on every exit path.
tmpfile=""
cleanup() {
	if [ -n "$tmpfile" ] && [ -f "$tmpfile" ]; then
		rm -f "$tmpfile"
	fi
}
trap cleanup EXIT INT TERM

# These hooks read stdin.
hook_types_stdin=(
	"pre-push"
	"pre-receive"
	"post-receive"
	"post-rewrite"
	"reference-transaction"
)

# Hook types are derived from the directories under `.githooks/hooks/` at
# install time; see install(). AUTOHOOK_HOOKS (comma-separated) overrides
# the directory scan.

# Install the hooks.

install() {
	local repo_root hooks_offset hooks_dir autohooksh_dir autohook_linktarget
	local hook_type hook_dir autohook_hooks hook_target_path is_autohook backup_path
	local -a install_hooks=()

	repo_root="$(git rev-parse --show-toplevel)"
	# `--git-path` liefert im Worktree das gemeinsame Hook-Verzeichnis; dort
	# ist `.git` eine Datei, sodass `$repo_root/.git/hooks` fehlschlaegt.
	# Relative Pfade werden gegen das Repository-Root aufgeloest.
	hooks_offset="$(git -C "$repo_root" rev-parse --git-path hooks)"
	case "$hooks_offset" in
		/*) hooks_dir="$hooks_offset" ;;
		*) hooks_dir="$repo_root/$hooks_offset" ;;
	esac
	autohooksh_dir="$(script_dir "$0")"
	if [[ "$autohooksh_dir" = "$hooks_dir" ]]; then
		echo "Do not install the $(basename "$0") script in the $hooks_offset"
		echo "directory of a Git repository."
		exit 1
	fi
	if [[ "$autohooksh_dir" = "$repo_root" || \
		"$autohooksh_dir" = "$repo_root"/* ]]; then
		# autohook.sh is in the same repo.  Symlinks contain relative paths
		# so that the user can mv the repo and hooks will continue to work.
		autohook_linktarget="../..${autohooksh_dir#"$repo_root"}/autohook.sh"
	else
		# autohook.sh is outside the repo.  Symlinks contain fullpaths to it.
		autohook_linktarget="${autohooksh_dir}/autohook.sh"
	fi

	# Hook types are derived from the directories present under
	# `.githooks/hooks/`. `post-index-change` and `reference-transaction`
	# intentionally have no directory: they would fire on every `git add`
	# and print a noisy message. AUTOHOOK_HOOKS (comma-separated) overrides
	# the directory scan.
	if [ -n "${AUTOHOOK_HOOKS:-}" ]; then
		autohook_hooks="$AUTOHOOK_HOOKS"
	else
		autohook_hooks=""
		for hook_dir in "$autohooksh_dir"/hooks/*/; do
			[ -d "$hook_dir" ] || continue
			autohook_hooks="${autohook_hooks}${autohook_hooks:+,}$(basename "$hook_dir")"
		done
	fi

	IFS=',' read -r -a install_hooks <<<"$autohook_hooks"
	for hook_type in "${install_hooks[@]}"; do
		hook_type="${hook_type//[[:space:]]/}"
		[ -n "$hook_type" ] || continue
		hook_target_path="$hooks_dir/$hook_type"
		is_autohook=0
		if [ -L "$hook_target_path" ] && [ "$(basename "$(readlink "$hook_target_path")")" = "autohook.sh" ]; then
			is_autohook=1
		fi
		if [ "$is_autohook" -eq 0 ] && { [ -e "$hook_target_path" ] || [ -L "$hook_target_path" ]; }; then
			backup_path="${hook_target_path}.pre-autohook.bak"
			if [ -e "$backup_path" ] || [ -L "$backup_path" ]; then
				echo "Backup-Datei existiert bereits: $backup_path"
				echo "Hook wird nicht ueberschrieben: $hook_target_path"
				exit 1
			fi
			mv "$hook_target_path" "$backup_path"
			echo "Fremden Hook gesichert: $hook_target_path -> $backup_path"
		fi
		ln -sf "$autohook_linktarget" "$hook_target_path"
	done

	# Erfolgspruefung: jeder angelegte Eintrag muss existieren und
	# ausfuehrbar sein.
	for hook_type in "${install_hooks[@]}"; do
		hook_type="${hook_type//[[:space:]]/}"
		[ -n "$hook_type" ] || continue
		hook_target_path="$hooks_dir/$hook_type"
		if [ ! -e "$hook_target_path" ] && [ ! -L "$hook_target_path" ]; then
			echo "Hook wurde nicht angelegt: $hook_target_path"
			exit 1
		fi
		if [ ! -x "$hook_target_path" ]; then
			echo "Hook ist nicht ausfuehrbar: $hook_target_path"
			exit 1
		fi
	done
}

# Determine if the given hook reads stdin.  Return 0 if yes.

reads_stdin() {
	[[ " ${hook_types_stdin[*]} " = *" $1 "* ]]
	return $?
}

main() {
	local calling_file
	calling_file="$(basename "$0")"

	if [[ "$calling_file" == "autohook.sh" ]]; then
		local command="${1:-}"
		case "$command" in
			install)
				install
				;;
			"")
				echo "Aufruf: $calling_file install"
				echo "Installiert die konfigurierten Git-Hooks (AUTOHOOK_HOOKS)."
				;;
			*)
				echo "Unbekannter Befehl: $command"
				echo "Aufruf: $calling_file install"
				return 1
				;;
		esac
		return 0
	fi

	local repo_root hook_type
	repo_root="$(git rev-parse --show-toplevel)"
	hook_type="$calling_file"

	local -a hook_dirs
	local hpth
	if [[ -z "${AUTOHOOK_HOOKS_DIR:-}" ]]; then
		AUTOHOOK_HOOKS_DIR="$(script_dir "$0")/hooks/%"
		export AUTOHOOK_HOOKS_DIR
	fi
	debug "Hook directories identified by AUTOHOOK_HOOKS_DIR"
	debug ">$AUTOHOOK_HOOKS_DIR<"

	# Convert colon-separated search path in $AUTOHOOK_HOOKS_DIR to
	# an array of directories in ${hook_dirs[@]}, replacing empty entries
	# with the present working directory.
	# Work around the absence of the readarray command in some modern systems.
	# The 1st sed escapes spaces and tabs with backslashes!

	# shellcheck disable=SC2001 # escaping spaces for `read -a` is intentional
	hpth=$(sed -e 's/[ 	]/\\&/g' <<<"$AUTOHOOK_HOOKS_DIR" |
		sed -e 's/^:/.:/' -e 's/::/:.:/g' -e 's/:$/:./' -e 's/:/ /g')
	read -r -a hook_dirs <<<"$hpth"

	debug "$hook_type hook directories:"
	for hd in "${hook_dirs[@]}"; do
		debug "    $hd"
	done

	local -a files=()
	local pdir dir entry
	for pdir in "${hook_dirs[@]}"; do
		dir="${pdir//\%/$hook_type}"
		debug "Looking for $hook_type hooks in $dir"
		[[ -d "$dir" ]] || continue
		# An unmatched glob would otherwise yield the literal "$dir/*".
		for entry in "$dir"/*; do
			[ -e "$entry" ] || [ -L "$entry" ] || continue
			files+=("$entry")
		done
	done

	local number_of_hooks="${#files[@]}"
	echo "Suche nach $hook_type-Skripten... $number_of_hooks gefunden!"

	if [[ "$number_of_hooks" -gt 0 ]]; then
		local hook_exit_code=0
		local failed_hook=''
		local file scriptname script_exit_code

		if reads_stdin "$hook_type"; then
			mkdir -p "$repo_root/.tmp"
			tmpfile="$(mktemp "$repo_root/.tmp/autohook.XXXXXX")"
			cat - >"$tmpfile"
		fi

		for file in "${files[@]}"; do
			scriptname="$(basename "$file")"
			echo "BEGIN $scriptname"

			script_exit_code=0
			if reads_stdin "$hook_type"; then
				if "$file" "$@" <"$tmpfile"; then
					script_exit_code=0
				else
					script_exit_code=$?
				fi
			else
				if "$file" "$@"; then
					script_exit_code=0
				else
					script_exit_code=$?
				fi
			fi

			# Remember only the first failure, but keep running the rest.
			if [[ "$script_exit_code" -ne 0 && "$hook_exit_code" -eq 0 ]]; then
				hook_exit_code="$script_exit_code"
				failed_hook="$file"
			fi
			echo "FINISH $scriptname"
		done

		if [[ "$hook_exit_code" -ne 0 ]]; then
			echo "Das $hook_type-Skript '$(basename "$failed_hook")' wurde mit Exit-Code $hook_exit_code beendet."
			exit "$hook_exit_code"
		fi
	fi
	exit 0
}

main "$@"
