# Pull Request

## Summary

<!-- What changes and why, in one or two sentences. -->

## Task

- Task ID: <!-- e.g. TASK-23; "none" only before project start -->
- Milestone: <!-- e.g. M3 -->

## Changes

<!-- Bullet points, affected files/modules. -->

## How tested

<!-- Commands, exit status, evidence (docs/nachweise/<task-id>.md). -->

## Checks

- [ ] Task acceptance criteria fulfilled
- [ ] `MIX_HOME=$PWD/.tools/mix mix test`
- [ ] `MIX_HOME=$PWD/.tools/mix mix format --check-formatted`
- [ ] Tests red before the change, green after
- [ ] Git hooks installed (`bash .githooks/autohook.sh install`) and passing
- [ ] Markdown links checked (`pre-commit/050-markdown-links`)
- [ ] Documentation, CHANGELOG and index updated
- [ ] Gates green (Test, Judge, Devil, Review, Documentation)
- [ ] No changes outside the task scope

## Commit trailers

Every commit carries `Role: <role>` and, after project start,
`Task: <task-id>`; merge commits use `Role: <role>` and `Task: <task-id>` as
well. Format: [workflow.md](../docs/workflow.md).

## Links

- [ ] [AGENTS.md](../AGENTS.md) rules followed
- [ ] Documentation updated where relevant:
      [README.md](../README.md), [CHANGELOG.md](../CHANGELOG.md),
      [docs/](../docs/index.md)
- [ ] Gate votes and task status recorded in the backlog task
