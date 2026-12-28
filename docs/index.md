# Documentation — Index

[README](../README.md) → **docs/index.md** → [PROJECT.md](PROJECT.md)

Central entry point for the project documentation. All existing documents
under `docs/` are reachable from here. The README links to this index and to
`docs/PROJECT.md`.

## Documents

| Document | Path | Description |
|----------|------|-------------|
| README | [../README.md](../README.md) | Entry point, setup and usage |
| Guiding principles | [principles.md](principles.md) | Binding working principles |
| Project start | [project-start.md](project-start.md) | Walking skeleton, spikes, gates, metrics |
| Post-finish | [post-finish.md](post-finish.md) | Milestone completion and validation template |
| Workflow | [workflow.md](workflow.md) | Branches, commits, workflow commands |
| Agent overview | [agents.md](agents.md) | Roles, write authority, agent catalog and gates |
| Task management | [task-management.md](task-management.md) | Backlog and tasks |
| Quality | [quality.md](quality.md) | Hooks and language-neutral quality checks |
| Tests | [testing.md](testing.md) | Test strategy and test evidence |
| Security | [security.md](security.md) | Security rules |
| Acceptance | [abnahme.md](abnahme.md) | Acceptance catalog and report for the current state: parameters, AB1–AB7, FR matrix, reproducible evidence and pending votes (single source of truth) |
| Acceptance report (redirect) | [abnahme-bericht.md](abnahme-bericht.md) | Redirect to abnahme.md, without its own content |
| Acceptance evidence (M13) | [nachweise/TASK-86.1.2.md](nachweise/TASK-86.1.2.md) | Durable run evidence and ADR/PDR/FR/AB matrix for TASK-86.1.2 (historical for 5941cc4) |
| Review evidence (M13) | [nachweise/TASK-88.1.1.md](nachweise/TASK-88.1.1.md) | Review verdict history, findings F1–F9, residual risks R1–R3 and final run evidence on d462dc7 |
| Threat model | [threat-model.md](threat-model.md) | Threats per component (STRIDE) |
| Project documentation | [PROJECT.md](PROJECT.md) | Project overview (target picture, scope, architecture) |
| Architecture | [architecture.md](architecture.md) | Architecture skeleton (C4, interfaces) |
| Specification | [SPECS.md](SPECS.md) | Requirements and specification skeleton |
| Architecture decisions | [adr/README.md](adr/README.md) | ADR directory, template and process |
| Product decisions | [pdr/README.md](pdr/README.md) | PDR directory, template and process |
| Tools and sources | [tools.md](tools.md) | Sources and project-local acquisition of the tools |
| Language server | [lsp.md](lsp.md) | OpenCode configuration and language server |
| Observability | [observability.md](observability.md) | Logs, metrics and traces |
| Release notes | [release-notes.md](release-notes.md) | Version reconciliation and release notes |
| Test automation (ATDD) | [robotframework-atdd.md](robotframework-atdd.md) | Robot Framework example under `examples/atdd-pricing/` |
| Communication | [communication.md](communication.md) | Agent bus, context and handover |
| Suggested skills | [suggested_skills.md](suggested_skills.md) | Recommended agent skills and installation |
| Skill review | [skills-review.md](skills-review.md) | Review register of the installed agent skills with source, license and hash |
| Code documentation | [best-practices-code-dokumentation.md](best-practices-code-dokumentation.md) | Best practices for source-code documentation with ExDoc and `@doc` |
| Project rules | [../AGENTS.md](../AGENTS.md) | Agent rules and workflow |
| Judge skill | [../.agents/skills/judge/SKILL.md](../.agents/skills/judge/SKILL.md) | Check in the Judge gate |

## Templates

- [feature.md](templates/feature.md) — feature prompt template
- [bug.md](templates/bug.md) — bug prompt template
- [refactor.md](templates/refactor.md) — refactoring prompt template
- [review.md](templates/review.md) — review prompt template
- [votum.md](templates/votum.md) — template for a gate vote
- [adr.md](templates/adr.md) — ADR prompt template
- [spec-delta.md](templates/spec-delta.md) — specification change
- [spec.md](templates/spec.md) — template for a new specification
- [analyse.md](templates/analyse.md) — analysis task template
- [backlog-config.yml](templates/backlog-config.yml) — backlog status configuration template
- [decision.md](templates/decision.md) — decision task template
- [epic.md](templates/epic.md) — epic template
- [frage.md](templates/frage.md) — question-to-human task template
- [meilensteine.md](templates/meilensteine.md) — milestone structure overview
- [meilenstein.md](templates/meilenstein.md) — milestone template
- [pdr.md](templates/pdr.md) — Product Decision Record template
- [planung.md](templates/planung.md) — milestone planning example
- [release.md](templates/release.md) — release task template
- [spike.md](templates/spike.md) — spike task template
- [story.md](templates/story.md) — story template
- [task.md](templates/task.md) — task and subtask template

## Anchor chain

The documents reference each other in a fixed order:

```text
README.md  ->  docs/index.md  ->  docs/PROJECT.md
README.md  ->  docs/index.md  ->  docs/principles.md
README.md  ->  docs/index.md  ->  docs/project-start.md
README.md  ->  docs/index.md  ->  docs/post-finish.md
README.md  ->  docs/index.md  ->  docs/architecture.md
README.md  ->  docs/index.md  ->  docs/adr/README.md
README.md  ->  docs/index.md  ->  docs/pdr/README.md
README.md  ->  docs/index.md  ->  docs/SPECS.md
README.md  ->  docs/index.md  ->  docs/suggested_skills.md
README.md  ->  docs/index.md  ->  docs/skills-review.md
README.md  ->  docs/index.md  ->  docs/best-practices-code-dokumentation.md
README.md  ->  docs/index.md  ->  docs/workflow.md
README.md  ->  docs/index.md  ->  docs/agents.md
README.md  ->  docs/index.md  ->  docs/quality.md
README.md  ->  docs/index.md  ->  docs/security.md
README.md  ->  docs/index.md  ->  docs/task-management.md
README.md  ->  docs/index.md  ->  docs/templates/feature.md
README.md  ->  docs/index.md  ->  docs/templates/bug.md
README.md  ->  docs/index.md  ->  docs/templates/refactor.md
README.md  ->  docs/index.md  ->  docs/templates/review.md
README.md  ->  docs/index.md  ->  docs/templates/votum.md
README.md  ->  docs/index.md  ->  docs/templates/adr.md
README.md  ->  docs/index.md  ->  docs/templates/spec-delta.md
README.md  ->  docs/index.md  ->  docs/templates/spec.md
README.md  ->  docs/index.md  ->  docs/templates/analyse.md
README.md  ->  docs/index.md  ->  docs/templates/backlog-config.yml
README.md  ->  docs/index.md  ->  docs/templates/decision.md
README.md  ->  docs/index.md  ->  docs/templates/epic.md
README.md  ->  docs/index.md  ->  docs/templates/frage.md
README.md  ->  docs/index.md  ->  docs/templates/meilensteine.md
README.md  ->  docs/index.md  ->  docs/templates/meilenstein.md
README.md  ->  docs/index.md  ->  docs/templates/pdr.md
README.md  ->  docs/index.md  ->  docs/templates/planung.md
README.md  ->  docs/index.md  ->  docs/templates/release.md
README.md  ->  docs/index.md  ->  docs/templates/spike.md
README.md  ->  docs/index.md  ->  docs/templates/story.md
README.md  ->  docs/index.md  ->  docs/templates/task.md
README.md  ->  docs/index.md  ->  docs/testing.md
README.md  ->  docs/index.md  ->  docs/observability.md
README.md  ->  docs/index.md  ->  docs/lsp.md
README.md  ->  docs/index.md  ->  docs/tools.md
README.md  ->  docs/index.md  ->  docs/robotframework-atdd.md
README.md  ->  docs/index.md  ->  docs/abnahme.md
README.md  ->  docs/index.md  ->  docs/threat-model.md
```

- [README.md](../README.md) links to this index.
- This index links to every existing document under `docs/`.
- The detail docs (`workflow`, `quality`, `security`, `task-management`,
  `project-start`) link back to `AGENTS.md` and this index.

## Project state

- `backlog/` is set up in this repository; tasks live in
  `backlog/tasks/` (see [task management](task-management.md)).
- M13 (Restart v2) is active: the rebuilt Elixir umbrella lives under `apps/`
  with `config/`, `container/`, `podman-compose.yml` and the current scripts;
  the technical state and open items are in [PROJECT.md](PROJECT.md).

## Notes

- One topic per file (short, focused Markdown files).
- New documents are entered here in the index and added to the anchor chain.
