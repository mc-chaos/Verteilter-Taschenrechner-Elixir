# Acceptance evidence — TASK-86.1.2 (M13 Restart v2)

[README](../../README.md) → [docs/index.md](../index.md) →
[abnahme.md](../abnahme.md) → **TASK-86.1.2.md**

Durable run evidence for the M13 Restart v2 acceptance matrix. The prover report
for this task is the source of every number below; the transient run logs live
under `/tmp/opencode/m13-task-86-1-2-*.log` and are not versioned. This file
records the results they produced.

> **Superseded for the current state:** the post-review fixes (PRs #162–#164,
> final `main` `d462dc7`) changed files in the checked paths, so the run
> evidence and test counts below (ExUnit 182) are historical for `5941cc4`.
> The final evidence is in [TASK-88.1.1.md](TASK-88.1.1.md). The
> ADR/PDR/FR/AB matrices in this file stay historical for `5941cc4`.

## 1. State and invariant

```text
State: main 5941cc4; branch M13/task-86.1.2-acceptance; git status --porcelain empty
Last change of the checked files: 9d6f151
Command: git diff --name-only 5941cc4..HEAD -- test apps config container podman-compose.yml scripts mix.exs mix.lock pyproject.toml uv.lock
Output: (empty), exit 0
Rule: If a commit changes one of the checked files, this evidence must be regenerated.
```

## 2. Run evidence

All commands exited 0.

| Step | Command | Result |
| --- | --- | --- |
| PKI and stack | `bash scripts/step-ca-init.sh`; `podman-compose -p m13task8612 build`; `... up -d` | 13 services live |
| Health | `curl --cacert certs/root_ca.crt -fsS https://localhost:8132/api/health` | HTTP 200, `{"status":"ok"}` |
| Test database | fresh worktree `mix deps.get`; temporary PostgreSQL/Redis on 5432/6379; `mix ecto.create`; `mix ecto.migrate -r Backend.Repo` | OK |
| Acceptance suite | `bash scripts/acceptance.sh` | ExUnit **182**: calc_proto 15, calc_add 13, calc_mul 12, calc_sub 14, calc_div 16 (70 incl. 8 doctests), frontend 75, backend 37; Playwright **16** |
| Robot OIDC | `uv run rfbrowser init chromium`; `uv run robot --variable CERT:$PWD/certs/root_ca.crt --variable BASE_URL:https://localhost:8132 test/robot` | **4 passed** |
| Hook tests | `bats tests/unit` | **8 passed** |
| Docs check | `bash scripts/check-docs.sh --strict` | OK, 600 links |
| Collector proof | collector log inspected after the Playwright run | 173 `frontend.request`, 54 `frontend.backend_call`, 54 `correlation_id`, 402 `Trace ID` lines; Playwright observability test passed |
| Cleanup | `podman-compose -p m13task8612 down -v`; temporary DB/MQ removed | ports clean |

Transient logs: `/tmp/opencode/m13-task-86-1-2-{stepca,deps-get,exunit-create,exunit-migrate,build,up,health,acceptance,robot,collector,bats,check-docs,down}.log`.

## 3. ADR and PDR matrix

| ID | Verification | Status |
| --- | --- | --- |
| ADR-0001 | `apps/frontend/test/frontend/api_controller_test.exs:31-285`; `test/e2e/tests/calculator.spec.js:55,84`; REST edge green, distribution superseded by ADR-0011 | met/superseded |
| ADR-0002 | `apps/frontend/test/frontend/auth_controller_test.exs:21-257`; `auth_guard_test.exs:24-160`; `api_controller_test.exs:228`; `test/robot/auth.robot:21-46`; `test/e2e/tests/auth.spec.js:16-67` | green |
| ADR-0003 | `apps/backend/test/integration/backend_persistence_test.exs:11-210`; `grpc_backend_server_test.exs:283-343`; `test/e2e/tests/calculator.spec.js:156` | green |
| ADR-0004 | `apps/backend/test/integration/backend_redis_test.exs:12-99`; `backend_server_test.exs:15`; XADD/ordering green | partial: no publish span in the rebuild |
| ADR-0005 | `test/e2e/tests/calculator.spec.js:243`; compose/health `:23`; collector proof | partial: frontend spans only; no backend/calc spans, no log/metric proof |
| ADR-0006 | `apps/backend/test/integration/backend_persistence_test.exs:56-171`; `backend_server_test.exs:40-65`; `grpc_backend_server_test.exs:184-280`; `apps/frontend/test/frontend/api_controller_test.exs:100-182` | green |
| ADR-0007 | `apps/backend/test/integration/backend_redis_test.exs:90,49`; no consumer by inspection | partial: absence not directly tested |
| ADR-0008 | `apps/frontend/test/frontend/api_controller_test.exs:125-257`; `calculator_live_test.exs:37`; `apps/backend/test/integration/grpc_backend_server_test.exs:283` | green |
| ADR-0009 | `apps/frontend/test/frontend/calculator_live_test.exs:37`; `test/e2e/tests/calculator.spec.js:55` | green |
| ADR-0010 | `apps/frontend/test/frontend/auth_controller_test.exs:21-257`; `oidc_test.exs:15-350`; `auth_guard_test.exs:62-160`; `route_protection_test.exs:33-110`; live Robot/Playwright | green |
| ADR-0011 | `apps/backend/test/integration/grpc_backend_server_test.exs:345`; `apps/calc_*/test/integration/calculator_server_test.exs:129-140`; config has no distribution | green |
| PDR-0001 | Superseded by PDR-0005; mandatory-auth tests | superseded |
| PDR-0002 | Superseded by PDR-0005; mandatory-auth tests | superseded |
| PDR-0003 | `apps/frontend/test/frontend/localization_test.exs:38-135`; `test/e2e/tests/calculator.spec.js:203` | green |
| PDR-0004 | `scripts/rauthy-bootstrap.sh`; `test/robot/auth.robot:27`; `apps/backend/test/integration/backend_persistence_test.exs:180`; `apps/frontend/test/frontend/api_controller_test.exs:228` | partial: anonymous-row migration absent in the fresh schema |
| PDR-0005 | `apps/frontend/test/frontend/route_protection_test.exs:33-79`; `auth_guard_test.exs:62-160`; `test/robot/auth.robot:21-46`; `test/e2e/tests/auth.spec.js:16-67` | green |

## 4. FR matrix (FR-001..FR-018)

| FR | Evidence | Status |
| --- | --- | --- |
| FR-001 | `apps/calc_add/test/unit/calc_add_test.exs:8`; `.../integration/calculator_server_test.exs:39`; `apps/backend/test/integration/grpc_backend_server_test.exs:143`; `test/e2e/tests/calculator.spec.js:55` | green |
| FR-002 | `apps/calc_sub/test/unit/calc_sub_test.exs:8`; `.../integration/calculator_server_test.exs:39`; `.../grpc_backend_server_test.exs:143`; `calculator.spec.js:55` | green |
| FR-003 | `apps/calc_mul/test/unit/calc_mul_test.exs:6`; `.../integration/calculator_server_test.exs:39`; `.../grpc_backend_server_test.exs:143`; `calculator.spec.js:55` | green |
| FR-004 | `apps/calc_div/test/unit/calc_div_test.exs:6`; `.../integration/calculator_server_test.exs:39,57`; `apps/frontend/test/frontend/api_controller_test.exs:62`; `calculator.spec.js:55` | green |
| FR-005 | `apps/calc_*/test/integration/calculator_server_test.exs:48`; `.../grpc_backend_server_test.exs:143`; `.../api_controller_test.exs:62` | green |
| FR-006 | `apps/calc_proto/test/unit/calc_proto_validation_test.exs:74`; `.../integration/calculator_server_test.exs:64`; `calculator_live_test.exs:63,78`; `calculator.spec.js:115,145` | green |
| FR-007 | `apps/calc_proto/test/unit/calc_proto_validation_test.exs:28,81`; `.../integration/calculator_server_test.exs:108-126`; `api_controller_test.exs:87,100` | green |
| FR-008 | `apps/calc_sub/test/unit/calc_sub_test.exs:23`; `.../integration/calculator_server_test.exs:64`; `apps/calc_div/test/integration/calculator_server_test.exs:57`; `.../grpc_backend_server_test.exs:143` | green |
| FR-009 | `apps/backend/test/integration/backend_server_test.exs:40`; `grpc_backend_server_test.exs:184`; `apps/frontend/test/frontend/api_controller_test.exs:100`; `test/e2e/tests/calculator.spec.js:115` | green |
| FR-010 | `apps/backend/test/integration/grpc_backend_server_test.exs:77,111`; `api_controller_test.exs:41`; `calculator.spec.js:84` | green |
| FR-011 | `grpc_backend_server_test.exs:214-280`; `api_controller_test.exs:125-182`; `calculator.spec.js:84` | green |
| FR-012 | `grpc_backend_server_test.exs:283-343`; `api_controller_test.exs:185-257`; `calculator.spec.js:156` | green |
| FR-013 | `apps/frontend/test/frontend/api_controller_test.exs:32`; `route_protection_test.exs:64`; `test/e2e/tests/calculator.spec.js:23`; curl health | green |
| FR-014 | Primary key only; no retry API or path | partial |
| FR-015 | `apps/backend/test/integration/backend_server_test.exs:87,108` | green |
| FR-016 | `apps/backend/test/integration/backend_server_test.exs:15`; `backend_redis_test.exs:12` | green |
| FR-017 | `apps/frontend/test/frontend/api_controller_test.exs:185` reads PostgreSQL; no restart test | partial |
| FR-018 | `apps/frontend/test/frontend/localization_test.exs:38-135`; `test/e2e/tests/calculator.spec.js:203` | green |

### NFR summary

- NFR-001, NFR-002: green (`backend_server_test.exs:87-108`).
- NFR-003, NFR-004: planned (ADR-0009).
- NFR-005: partial (frontend spans only).
- NFR-006: partial (Logger metadata, no log assertion).
- NFR-007: config-verified (loopback only).

## 5. AB1–AB7 on the rebuilt M13 tree

| ID | Status | Evidence / note |
| --- | --- | --- |
| AB1 | partial | Operations/history green (`test/e2e/tests/calculator.spec.js:55,156`); fixed values without a seed; no per-run artifact |
| AB2 | partial | Trace meta, frontend spans and correlation verified (`:37,243`); backend/calc spans absent; AB2.4/2.5 not verified |
| AB3 | partial | Traces over OTLP verified; health checks present; backend metrics/percentiles absent; no log/metric correlation proof |
| AB4 | partial | `check-docs.sh --strict` OK (600 links); threat model still has placeholders and omits `webui`/`step-ca` |
| AB5 | not met | FR-014/FR-017 partial, NFR-003/004 planned, SPECS §10 open question; no M13 vote |
| AB6 | not verified | Historical pre-restart vote only; M13 approval pending human/governance |
| AB7 | not verified | Human checklist not re-run on the rebuilt stack (historical 2026-12-19 run only) |

## 6. Open points and gaps

- **FR-014:** no retry path in the API; partial.
- **FR-017:** no restart test in the suite; partial.
- **NFR-003/004:** planned per ADR-0009.
- **ADR-0004:** no publish span in the rebuild; partial.
- **ADR-0005:** only frontend spans are proven; backend/`calc_*` spans, logs and metrics are absent; partial.
- **ADR-0007:** absence of a Redis stream consumer is verified by inspection only, not by a test; partial.
- **PDR-0004:** the anonymous-row migration is absent in the fresh schema; partial.
- **AB5:** not met; open specification items and the missing M13 vote keep it open.
- **AB6/AB7:** the M13 approval and the human acceptance run are pending.
- **Threat model:** still contains placeholders and omits `webui` and `step-ca`.

No red test and no product blocker was found; all executable suites are green.
The remaining gaps need follow-up by governance and the human, tracked in the
backlog.
