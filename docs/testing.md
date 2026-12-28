# Test strategy

[README](../README.md) → [docs/index.md](index.md) → **testing.md**

## 1. Purpose and scope

This document bindingly defines how tests are selected, designed and
proven before a merge. It complements the
[documentation index](index.md) and the [guiding principles](principles.md),
in particular the "spec before code" principle.

The test levels are means of risk reduction, not a mandatory list for every
project. If a level is missing, the project decision must justify why it
does not fit the risk and cut of the system.

## 2. Test levels

### Unit tests

- **Check:** A small unit in isolation, for example a function or
  component logic, including its relevant edge cases.
- **Explicitly do not check:** Interaction with real external systems
  or the complete user-relevant flow.
- **Useful:** For deterministic logic, validations, calculations and
  error handling. They give fast, focused feedback.

### Integration tests

- **Check:** The interaction of several components or a concrete boundary
  to an external system against the agreed contract.
- **Explicitly do not check:** All flows and environments of the overall system
  or all user-side interactions.
- **Useful:** When errors at interfaces, in configuration or in
  the interaction are likely. External dependencies can be checked through
  controlled test instances or suitable test doubles.

### End-to-end tests

- **Check:** A user-relevant flow through the essential components
  via the intended interfaces.
- **Explicitly do not check:** Every internal branch or all
  error combinations in detail.
- **Useful:** For critical flows whose success depends on several
  components working together. The selection should stay
  limited to a few meaningful flows.

Not every project needs all three levels. A missing level and the
reason for it are documented in the project-specific test convention or a
traceable architecture decision.

## 3. Choosing the test level

Choose the smallest level that reliably checks the risk of the change:

- **Pure logic:** Unit test; integration test only if the contract or the
  interaction is affected.
- **Boundary to an external system:** Integration test for the contract and
  relevant error cases. Unit tests can complement the internal decision
  logic.
- **User-relevant flow:** End-to-end test for the critical path;
  supplementary tests check individual rules more precisely.

New non-trivial logic needs at least one test that fails without the
corresponding change. The test must check the expected behavior,
not reproduce the concrete implementation.

## 4. The red test

A **red test** is a reproducible test that is run before the implementation
and fails because of the behavior that is still missing or faulty. It
proves that the requirement is actually checked.

Before the implementation, the executed command and the meaningful
output are recorded:

```text
Command: MIX_HOME=$PWD/.tools/mix mix test <test-file>
Expected state: failing
Output: <relevant error output>
```

The red test must exist before the implementation; it must not be
adapted to the already built behavior afterwards. The evidence
belongs to the gate evidence in
[project start, section 6](project-start.md#6-task-abschluss-und-nachweise).

### Red test for newly created crates

Section 4 requires a test that exists **before** the implementation
and fails without it. That presupposes a code base against which the
test can run. For a crate that does not yet exist on the base,
the condition cannot be met in this form: there cannot be a test
there that compiles against the base.

For a newly created crate, the equivalent evidence applies instead:

1. The tests are written and run **first**. The run
    fails, usually at compile time, because the library is still missing.
2. Command, exit code and the concrete compiler output are recorded.
3. The evidence is stored under version control, not under `tmp/`.

The later reconstruction - copying the suite onto the base and
running it - confirms that the suite does not compile against the base.
It does **not** replace the statement "the test existed before the
implementation"; that is only provable through the process, not through an
artifact.

A reviewer should not derive a defect from this when the library is
demonstrably missing on the base. Otherwise the defect would be a demand that no
subagent can fulfill.

## 5. Test location and naming convention

Project-specific convention for the M13 rebuild:

- **ExUnit location:** `apps/<app>/test/unit/` and
  `apps/<app>/test/integration/`; currently populated for `calc_proto`,
  `calc_add`, `calc_sub`, `calc_mul`, `calc_div` and `backend`. The frontend
  ExUnit suites live in `apps/frontend/test/frontend/`, with helpers and test
  doubles in `apps/frontend/test/support/`.
- **File name:** `<name>_test.exs`; property tests use
  `<name>_property_test.exs`.
- **Hook tests:** Bats tests live in `tests/unit/` (`autohook.bats`,
  `pre-commit-main-guard.bats`).
- **End-to-end tests:** the Playwright suite lives in `test/e2e/` (browser and
  API acceptance, `npm run acceptance`) and the Robot Framework suite in
  `test/robot/` (OIDC login flows through Rauthy, `uv run robot`). Both trust
  `certs/root_ca.crt` and run against the compose stack; prerequisites and
  variables are documented in [`test/README.md`](../test/README.md).

Property tests with StreamData (`ExUnitProperties`) live in the same app
test tree as the unit tests.

## 6. Tools and commands

The project documents the concretely chosen tools and commands:

- **Test framework:** `ExUnit`, Bats for the Git hooks
- **Assertion library:** `ExUnit.Assertions` (built in), property tests with
  `StreamData`
- **Runner command:** `mix test` from the umbrella root (with
  `MIX_HOME=$PWD/.tools/mix` for the project-local Mix installation); requires
  PostgreSQL 16 on `localhost:5432` and Redis 7 on `localhost:6379` with the
  credentials from `config/test.exs` and `.github/workflows/ci.yml`.
  `bats tests/unit` runs the hook tests if `bats` is installed.
  `cd test/e2e && npm ci && npm run acceptance` runs the Playwright suite
  (16 tests) against the running compose stack. The Robot OIDC suite (4 tests)
  needs the Browser library binaries once (`uv run rfbrowser init chromium`)
  and runs with:
  `uv run robot --variable CERT:$PWD/certs/root_ca.crt --variable BASE_URL:https://localhost:8120 test/robot`
  (`test/README.md`). `scripts/acceptance.sh` runs ExUnit and the Playwright
  level (`npm run acceptance` in `test/e2e`) and prints one `PASS`/`FAIL` line
  per level; it reports the Playwright level as failing if `test/e2e` or its
  `package.json` is missing.
- **Command for hook or CI:** CI (`.github/workflows/ci.yml`) runs
  `mix deps.get`, `mix format --check-formatted`, `mix ecto.create -r
  Backend.Repo`, `mix ecto.migrate -r Backend.Repo` and `mix test` with
  PostgreSQL 16 and Redis 7 service containers. The local hooks do not run
  ExUnit.
- **Current inventory:** 189 ExUnit tests (70 in `calc_proto` and the four
  `calc_*` apps, including 8 doctests; 39 in `backend`; 80 in `frontend`),
  8 Bats tests in `tests/unit/` (two files), 16 Playwright tests under
  `test/e2e` and 4 Robot tests under `test/robot`.

The gate configuration must execute the same documented check.
Tool and command names are project-specific; this concept prescribes
no language, runtime or implementation.

## 7. Test data and mocking

- Test data is deterministic, traceable and limited to the
  test case.
- Real secrets, credentials and personal data belong neither in
  test files nor in test output. Use only suitable
  placeholders or synthetic data.
- Mocks and other test doubles are used at system boundaries, not
  indiscriminately for internal collaboration. This keeps tests meaningful
  without unnecessarily pinning implementation details.
- Tests must control the data and preconditions they need themselves;
  they must not silently depend on a random local
  state.

## 8. Coverage

Project setting: **minimum threshold not set yet (open)**; the project has no coverage configuration yet, the threshold is decided when it is introduced.

Falling below it needs a documented decision with reason
and scope. Coverage is an indication of checked code, not proof
that the checked expectations are correct in substance. According to the
[guiding principles](principles.md#gate-manipulation), coverage exceptions
without a documented decision already count as a rule violation.

## 9. Tests in the gate and evidence

Before a merge, the tests relevant to the change must
pass. The project defines which unit, integration and
end-to-end tests are mandatory in the hook or in CI; an omitted
level is justified according to section 2.

At minimum, the following is recorded for the gate evidence:

- the command actually executed,
- the exit code,
- the meaningful log output or a durable reference to it,
- the state on which the run was executed.

The evidence must belong to the checked change state. An earlier run or
a result from another state does not replace it.

### Bind evidence to an invariant, not to a revision

Evidence that names the current HEAD goes stale with every commit that
only adds votes, evidence or documentation. The evidence then
becomes the reason for another gate round, although nothing
has changed in the checked code.

Evidence therefore names:

- the revision that last changed the checked files,
- the command that proves their unchangedness, with output,
- the rule that it must be regenerated as soon as one of the checked
  files changes.

A reviewing agent that names a revision instead of an invariant delivers
evidence that becomes invalid with the next commit. That is a finding.

### Evidence must be under version control

A log that only exists under `tmp/`, `/tmp` or another
ignored directory is **not** a durable reference. The
reviewer cannot cite it, and after a clone it no longer exists.
Evidence therefore belongs under version control in the repository, at
`docs/nachweise/<task-id>.md`. The vote itself is a comment in the
backlog task.

Evidence that names a revision goes stale with every further commit.
Better to bind it to an invariant: name the revision that
last changed the checked files, the command that proves their
unchangedness, and the rule that the evidence must be regenerated
as soon as one of the checked files changes.

```text
Last change of the checked files: <revision>
Command: git diff --name-only <revision>..HEAD -- <checked paths>
Output: (empty)
Rule: If a commit changes one of the checked files, this
      evidence must be regenerated.
```

Content in code blocks must also be indented straight. The
normalization script deliberately does not touch code blocks, because a
shift by one space would destroy ASCII diagrams.

The general gate evidence is described in
[project start](project-start.md#6-task-abschluss-und-nachweise).

The project-wide acceptance with its run and
evidence criteria is in the [acceptance catalog](abnahme.md).
