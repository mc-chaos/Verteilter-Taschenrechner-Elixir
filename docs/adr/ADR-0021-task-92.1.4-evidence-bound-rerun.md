# ADR-0021: One-time evidence-bound restart-test rerun

## Date and Author

- **Date:** 2026-12-30
- **Author:** governance

## Task ID

`TASK-92.23`

## Status

`accepted`

## Context

The focused test recorded in Q19 for `TASK-92.1.4` exited successfully with
`1 passed`, but the evidence did not prove the identity of the test artifact
at runtime. The human answered Q20 with the exact authorization
**“Einmalig autorisieren”** on 2026-12-30. A narrowly scoped rerun is
authorized to bind that missing artifact-identity evidence. This is an
exceptional, one-time authorization, not a standing service or test policy.

## Decision

Authorize exactly one Q20 run, subject to all of the following preconditions
and limits:

- Before starting services, capture the Git state and the output of
  `git hash-object tests/integration/fr017_restart_test.exs`. Compare that
  hash with the expected hash recorded alongside the Q19 evidence for
  `TASK-92.1.4`. Do not proceed if the hash differs or if the task-specific
  service names or either required port are occupied.
- Use only these digest-pinned images:
  - PostgreSQL:
    `docker.io/library/postgres:16.6-alpine@sha256:1d04b9ba1d4996401f2552b51beda8187f175c0645c091e4781134fc9c9a3eef`
  - Redis:
    `docker.io/library/redis:7.4.1-alpine@sha256:c1e88455c85225310bbea54816e9c3f4b5295815e6dbf80c34d40afc6df28275`
- Preflight both fresh container names, `vtc-q20-postgres` and
  `vtc-q20-redis`, and both ports, `55432` and `56379`. If any name or port
  conflicts, stop without side effects.
- Run only disposable services with `--rm`, no explicit volumes, and
  loopback-only port bindings: PostgreSQL as `vtc-q20-postgres` on port
  `55432`, and Redis as `vtc-q20-redis` on port `56379`. Start Redis with
  `--save "" --appendonly no`.
- In `apps/backend`, set these task-local Mix settings for each Mix command,
  where `WT` is the task worktree root:
  `MIX_HOME="$WT/.tools/mix"`, `HEX_HOME="$WT/.tools/hex"`,
  `MIX_ENV=test`, `DATABASE_NAME=calculator_test`,
  `DATABASE_USER=calculator`, `DATABASE_PORT=55432`, and
  `REDIS_PORT=56379`. Run only this sequence:
  `mix ecto.create -r Backend.Repo`, `mix ecto.migrate -r Backend.Repo`, then
  exactly one focused
  `mix test ../../tests/integration/fr017_restart_test.exs`. Do not fetch
  dependencies.
- Keep any required password process-only; do not record or disclose its
  value. Do not use `calculator_dev`, Compose, shared Redis, any other
  service, or any other test. Do not change source or configuration.
- After the run, capture the same test-file hash and Git state. Record the
  exact commands, exit codes, and output, together with the pre/post
  captures, as Q20 evidence. Remove both containers. Do not continue if a
  precondition fails.

The Q21 decision, recorded separately in `TASK-92.24`, also approves exactly
one fourth Validator review of the durable Q20 evidence, without rerunning
tests. No further Validator reviews or test rounds are authorized.

This record documents authorization only; Q20 has not yet been run.

## Consequences

- Positive: the missing evidence can be collected once under a bounded,
  reproducible scope, with the test input and repository state captured.
- Negative: the run requires temporary local services and may still fail to
  produce acceptable evidence.
- Risks: proceeding despite a changed test hash, occupied service name or
  port, or an expanded test/service scope would exceed this authorization.

## Alternatives

- **Treat Q19 as sufficient and do not rerun** — rejected because its
  successful test result did not establish the identity of the test artifact
  at runtime.
- **Authorize repeatable service or test runs** — rejected; Q20 grants one
  evidence-bound run only.

## References

- `TASK-92.1.4` — Q19 evidence and its recorded expected test-file hash.
- `TASK-92.24` — Q21 authorization for exactly one fourth Validator review
  after Q20 evidence is recorded.
