---
id: TASK-76
title: 'M12: migrate OMO per-agent permissions to native opencode.jsonc'
status: Done
assignee: []
created_date: '2026-12-27 11:25'
updated_date: '2026-12-27 21:05'
labels: []
milestone: m-12
dependencies: []
type: chore
ordinal: 101000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
oh-my-opencode-slim 3.0.11 rejects per-agent permission blocks in .opencode/oh-my-opencode-slim.json. Workroot task 2026-12-27 (human approval): 1:1 migration to native agents.<id>.permissions in opencode.jsonc without widening or loosening, remove the old agent object and the permission keys; adapt doctor.sh/docs/AGENTS.md; verify the effective permissions array in opencode debug agents is identical to the pre-change baseline.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Baseline of effective permissions arrays saved before the change; every agent with a permission block is covered in agents.<id>.permissions with the identical array
- [x] #2 .opencode/oh-my-opencode-slim.json has no per-agent permission key left; other fields unchanged
- [x] #3 opencode debug agents after the change yields the same permissions arrays as before; JSONC/JSON valid; doctor and project checks green
- [x] #4 rules, docs and scripts that reference the old permission location are updated; PR merged
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: orchestrator
created: 2026-12-27 21:05
---
Merged as PR #129 (3d0996f). 1:1 migration: agents.<id>.permissions in opencode.jsonc for the 7 agents with a permission block in .opencode/oh-my-opencode-slim.json (judge, orchestrator, smith, prover, warden, documenter, chronicler) using the pre-change baseline arrays; old agent.orchestrator.permission object removed; permission keys removed from the plugin config; scripts/doctor.sh checks agents.orchestrator.permissions; AGENTS.md updated. Validation: JSON/JSONC valid, validate_config.py 0 errors, bash -n/shellcheck 0, doctor [ok]. Isolated run (/tmp/iso-omo, --standalone) + omo-perm-check.py: 7/7 OK (baseline block contiguous, 0 decision diffs), exit 0. Post-merge run on main in the real project: omo-perm-check.py all 21 agents OK, 0 decision diffs, exit 0 (workroot confirmed the 14 non-migrated agents keep the workroot layer). Checks green: Analyze, CodeQL, Dependency Review, ExUnit, Markdown links, MegaLinter, ShellCheck; MegaLinter reported one non-blocking prettier hint on .opencode/oh-my-opencode-slim.json. Worktree/branch removed, main clean. No Secrets.
---
<!-- COMMENTS:END -->
