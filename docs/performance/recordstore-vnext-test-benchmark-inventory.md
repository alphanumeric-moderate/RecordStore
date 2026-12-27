# RecordStore vNext test and benchmark inventory

## Snapshot

- Source snapshot: `main` at `f9d7295095c4ea63d695524c8526fb798ba54f50`.
- Latest implementation/test source head reviewed: `1be6677845019a7f0c37db2cc0ac4fc70cdabc2d`.
- Latest PR documentation head at this inventory: `62fb11072a67c75d7a89391a27b7ad3bfd1204f4`.
- Checked-in test scripts: 24 `tests/*.server.luau` files.
- Benchmark and test-support scripts: 102 `bench/**/*.luau` files.
- Main baseline (`main` at the source snapshot above): `bench/run_regression_tests.luau` contains 67 unique literal source/harness `.luau` paths across its syntax-compile list and additional runtime-loaded test/harness paths, and makes 27 unique `RobloxShim.run_script` calls. The current PR branch adds the two new regression scripts to the 62-path syntax-compile list and now makes 29 unique `RobloxShim.run_script` calls; it has 69 unique literal `.luau` paths overall. The pre-existing `RecordStore_Reconcile_InPlaceRegression.server.luau` test remains in its own `bench/run_reconcile_regression_tests.luau` workflow stage. The syntax-compile list itself contains 60 paths on main and 62 on this branch. The literal references contain 24 unique `bench/*.luau` paths; that count is not the runtime invocation count.
- Current `.github/workflows/luau-regression.yml` contains 31 named steps: one Lune installation step and 30 regression scenarios.

This is a source and CI inventory, not proof that every listed test is executed by every workflow. Some checked-in test files are run directly; many Lune harnesses wrap or invoke Studio-style test scripts through RobloxShim. Test filenames are labels, not sufficient evidence of the exact assertions they contain.

## Checked-in regression scripts

| File | Name-derived subject | Evidence limitation |
|---|---|---|
| `tests/CodeNumFormattingRegression.server.luau` | CodeNumFormattingRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/CodeNumValueRegression.server.luau` | CodeNumValueRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/IntegerInfinityValueRegression.server.luau` | IntegerInfinityValueRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/PlayerDataSetRegression.server.luau` | PlayerDataSetRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/PurchaseAuthorityMigrationRunnerRegression.server.luau` | PurchaseAuthorityMigrationRunnerRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/PurchaseDataStoreAuthorityRegression.server.luau` | PurchaseDataStoreAuthorityRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/PurchaseReceiptProcessorRegression.server.luau` | PurchaseReceiptProcessorRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStoreMaintenanceRobloxAdapterRegression.server.luau` | RecordStoreMaintenanceRobloxAdapterRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStoreV2NonSaveServicesRegression.server.luau` | RecordStoreV2NonSaveServicesRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_EventQueueRegression.server.luau` | RecordStore EventQueueRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_LegacyPayloadRegression.server.luau` | RecordStore LegacyPayloadRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_NonFiniteNumbersRegression.server.luau` | RecordStore NonFiniteNumbersRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_NonSaveRoadmapRegression.server.luau` | RecordStore NonSaveRoadmapRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_OpenCorrupt_CompatibilityRegression.server.luau` | RecordStore OpenCorrupt CompatibilityRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_OutboxConsumerAdapterRegression.server.luau` | RecordStore OutboxConsumerAdapterRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_OutboxMailboxAdapterRegression.server.luau` | RecordStore OutboxMailboxAdapterRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_PatchRegression.server.luau` | RecordStore PatchRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_QuarantineFenceRegression.server.luau` | RecordStore QuarantineFenceRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_Reconcile_InPlaceRegression.server.luau` | RecordStore Reconcile InPlaceRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_TransactionMutationReconciliationRegression.server.luau` | RecordStore TransactionMutationReconciliationRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_UnknownSaveRecoveryRegression.server.luau` | RecordStore UnknownSaveRecoveryRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |
| `tests/RecordStore_UpdateValidationRegression.server.luau` | RecordStore UpdateValidationRegression | Path-derived label only; inspect assertions before claiming exact invariant coverage. |

| `tests/RecordStore_RSConfigRegression.server.luau` | Additive config-first constructor validation; default-data snapshot detachment; key-prefix composition; schema persistence; per-profile metadata/UserIds overrides; explicit Open default precedence; legacy constructor preservation. | Core retain. Keep as the constructor and RSConfig acceptance suite. |
| `tests/RecordStore_V3SidecarPreservationRegression.server.luau` | Seeds a valid implementation-version-3 envelope with non-empty inbox, transaction and outbox sidecars; recursively compares the entire sidecar tree after Open, Update/Save and Close. | Core retain. Keep after inbox/transaction/outbox APIs are removed; it proves old sidecar data remains preserved by normal profile persistence. |

## Regression runner entry points

The following 24 distinct `bench/*.luau` paths occur in the runner's literal compile/run path list. The current PR branch makes 29 unique `RobloxShim.run_script` calls (the main baseline made 27). The Reconcile in-place test is invoked by the separate `bench/run_reconcile_regression_tests.luau` workflow stage. The total number of distinct literal `.luau` paths is 69 (67 on main).

- `bench/run_transient_messaging_regression.luau`
- `bench/run_durable_streams_regression.luau`
- `bench/run_scheduler_bugfix_regression.luau`
- `bench/scheduler_backlog_scaling.bench.luau`
- `bench/run_v2_services_regression.luau`
- `bench/run_mailbox_v2_migration_regression.luau`
- `bench/DeterministicCrashSimulator.luau`
- `bench/run_erasure_regression.luau`
- `bench/run_crash_simulator_regression.luau`
- `bench/run_acceleration_regression.luau`
- `bench/run_offline_maintenance_runner_regression.luau`
- `bench/codenum_shim.luau`
- `bench/run_codenum_regression_tests.luau`
- `bench/run_codenumvalue_regression_tests.luau`
- `bench/codenum.bench.luau`
- `bench/codenumvalue.bench.luau`
- `bench/reconcile_pipeline.bench.luau`
- `bench/playerdata_set_harness.luau`
- `bench/playerdata_set_paths.bench.luau`
- `bench/playerdata_startup_common.luau`
- `bench/playerdata_startup_eager.bench.luau`
- `bench/playerdata_startup_lazy.bench.luau`
- `bench/run_services_regression.luau`
- `bench/run_outbox_adapter_unit_regression.luau`

## GitHub Actions regression workflow steps

The workflow has 31 named steps: one Lune installation step plus 30 named regression scenario steps. The command is included when the workflow specifies it on the immediate step. These are current CI proof surfaces to preserve or deliberately replace when deleting a feature.

| CI step | Command |
|---|---|
| Install Lune | / |
| Regression - CodeNum 0.6 range and precise arithmetic | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_codenum_regression_tests.luau |
| Regression - CodeNumValue legacy migration and payload preservation | timeout --signal=TERM --kill-after=5s 60s lune run bench/codenumvalue_migration.bench.luau |
| Regression - CodeNumValue persistence | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_codenumvalue_regression_tests.luau |
| Regression - Reconcile snapshot isolation | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_reconcile_regression_tests.luau |
| Regression - RecordStore core | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_regression_tests.luau |
| Regression - PlayerData.Set | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_playerdata_set_regression_tests.luau |
| Regression - PlayerData ResetOnJoin | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_playerdata_reset_on_join_regression.luau |
| Regression - 64-edge raw-envelope mutation boundary | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_raw_envelope_depth_regression.luau |
| Regression - DRR stale cursor first-live-lane fallback | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_drr_missing_cursor_regression.luau |
| Regression - Advanced scheduler | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_advanced_scheduler_regression.luau |
| Regression - scheduler admission safety | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_scheduler_security_regression.luau |
| Regression - scheduler bug fixes | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_scheduler_bugfix_regression.luau |
| Regression - scheduler critical vulnerabilities | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_scheduler_critical_vulnerability_regression.luau |
| Regression - scheduler hot-path performance | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_scheduler_hot_path_regression.luau |
| Regression - wake-up acceleration queues | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_acceleration_regression.luau |
| Regression - bounded scheduler metric windows | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_scheduler_metrics_window_regression.luau |
| Regression - V2 mailbox ordering and security | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_mailbox_v2_ordering_regression.luau |
| Regression - V3-to-V2 migration protocol | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_mailbox_v2_migration_regression.luau |
| Regression - independent maintenance runner | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_offline_maintenance_runner_regression.luau |
| Regression - production DataStore adapter safety | timeout --signal=TERM --kill-after=5s 240s lune run bench/run_production_adapter_safety_regression.luau |
| Regression - real DataStore maintenance adapter contract | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_maintenance_roblox_adapter_regression.luau |
| Regression - multi-family maintenance adapter catalog | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_maintenance_datastore_adapter_regression.luau |
| Regression - SHA-256 known-answer vectors | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_sha256_regression.luau |
| Regression - purchase authority erasure | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_purchase_authority_erasure_regression.luau |
| Regression - purchase inventory manifest | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_purchase_inventory_manifest_regression.luau |
| Regression - lifetime purchase entitlements | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_purchase_entitlement_regression.luau |
| Regression - lifetime entitlement erasure fences | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_entitlement_authority_erasure_regression.luau |
| Regression - atomic maintenance tombstone | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_maintenance_atomic_tombstone_regression.luau |
| Regression - maintenance manifest binding | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_maintenance_manifest_binding_regression.luau |
| Regression - RTBF manifest binding | timeout --signal=TERM --kill-after=5s 60s lune run bench/run_rtbf_manifest_binding_regression.luau |

## Full benchmark and test-support file inventory

All 102 Luau files under `bench/` on the reviewed source snapshot:

- `bench/CodeNumAptIntComparison.server.luau`
- `bench/DeterministicCrashSimulator.luau`
- `bench/FakeDataStore.luau`
- `bench/RobloxShim.luau`
- `bench/acceleration_event_dedup.bench.luau`
- `bench/acceleration_pending_queue.bench.luau`
- `bench/acceleration_workload.luau`
- `bench/advanced_scheduler.bench.luau`
- `bench/advanced_scheduler_deadline.bench.luau`
- `bench/advanced_scheduler_drr.bench.luau`
- `bench/advanced_scheduler_fifo.bench.luau`
- `bench/advanced_scheduler_weighted.bench.luau`
- `bench/advanced_scheduler_workload.luau`
- `bench/change_diff.bench.luau`
- `bench/change_diff_baseline.bench.luau`
- `bench/codenum.bench.luau`
- `bench/codenum_multiprecision.bench.luau`
- `bench/codenum_shim.luau`
- `bench/codenumvalue.bench.luau`
- `bench/codenumvalue_migration.bench.luau`
- `bench/copy_traversal_baseline.bench.luau`
- `bench/drr_lane_cardinality.bench.luau`
- `bench/durable_stream_publish_batch.bench.luau`
- `bench/durable_stream_publish_single.bench.luau`
- `bench/durable_streams_index_break_even.bench.luau`
- `bench/event_payload_reuse.bench.luau`
- `bench/event_payload_reuse_baseline.bench.luau`
- `bench/event_payloads.bench.luau`
- `bench/event_payloads_baseline.bench.luau`
- `bench/identity_set_baseline.bench.luau`
- `bench/identity_set_diff_baseline.bench.luau`
- `bench/identity_set_diff_optimized.bench.luau`
- `bench/identity_set_optimized.bench.luau`
- `bench/large_profile.bench.luau`
- `bench/lease_renewal_advice.bench.luau`
- `bench/lease_renewal_stats.bench.luau`
- `bench/lease_renewal_timing_workload.luau`
- `bench/legacy_migration.bench.luau`
- `bench/patch_update_pipeline.bench.luau`
- `bench/playerdata_set_harness.luau`
- `bench/playerdata_set_paths.bench.luau`
- `bench/playerdata_startup_common.luau`
- `bench/playerdata_startup_eager.bench.luau`
- `bench/playerdata_startup_lazy.bench.luau`
- `bench/production_adapter.bench.luau`
- `bench/read_history.bench.luau`
- `bench/reconcile.bench.luau`
- `bench/reconcile_baseline.bench.luau`
- `bench/reconcile_pipeline.bench.luau`
- `bench/run_acceleration_regression.luau`
- `bench/run_advanced_scheduler_regression.luau`
- `bench/run_codenum_regression_tests.luau`
- `bench/run_codenumvalue_regression_tests.luau`
- `bench/run_compatibility_regression_tests.luau`
- `bench/run_crash_simulator_regression.luau`
- `bench/run_drr_missing_cursor_regression.luau`
- `bench/run_durable_streams_regression.luau`
- `bench/run_entitlement_authority_erasure_regression.luau`
- `bench/run_erasure_regression.luau`
- `bench/run_mailbox_v2_migration_regression.luau`
- `bench/run_mailbox_v2_ordering_regression.luau`
- `bench/run_maintenance_atomic_tombstone_regression.luau`
- `bench/run_maintenance_datastore_adapter_regression.luau`
- `bench/run_maintenance_manifest_binding_regression.luau`
- `bench/run_maintenance_roblox_adapter_regression.luau`
- `bench/run_offline_maintenance_runner_regression.luau`
- `bench/run_outbox_adapter_unit_regression.luau`
- `bench/run_playerdata_reset_on_join_regression.luau`
- `bench/run_playerdata_set_regression_tests.luau`
- `bench/run_production_adapter_safety_regression.luau`
- `bench/run_purchase_authority_erasure_regression.luau`
- `bench/run_purchase_entitlement_regression.luau`
- `bench/run_purchase_inventory_manifest_regression.luau`
- `bench/run_raw_envelope_depth_regression.luau`
- `bench/run_reconcile_regression_tests.luau`
- `bench/run_regression_tests.luau`
- `bench/run_rtbf_manifest_binding_regression.luau`
- `bench/run_scheduler_bugfix_regression.luau`
- `bench/run_scheduler_critical_vulnerability_regression.luau`
- `bench/run_scheduler_hot_path_regression.luau`
- `bench/run_scheduler_metrics_window_regression.luau`
- `bench/run_scheduler_security_regression.luau`
- `bench/run_services_regression.luau`
- `bench/run_sha256_regression.luau`
- `bench/run_transient_messaging_regression.luau`
- `bench/run_v2_services_regression.luau`
- `bench/scheduler_backlog_scaling.bench.luau`
- `bench/scheduler_completion_scaling.bench.luau`
- `bench/scheduler_disabled_overhead.bench.luau`
- `bench/scheduler_enabled_overhead.bench.luau`
- `bench/scheduler_first_selection_scaling_codspeed.bench.luau`
- `bench/scheduler_metrics_observe.bench.luau`
- `bench/scheduler_metrics_wait.bench.luau`
- `bench/scheduler_rollout_overhead_workload.luau`
- `bench/session_lifecycle.bench.luau`
- `bench/update_sync.bench.luau`
- `bench/update_sync_baseline.bench.luau`
- `bench/update_validation_pipeline.bench.luau`
- `bench/v2_read_coalescer.bench.luau`
- `bench/v2_service_structures_workload.luau`
- `bench/v2_trace_ring.bench.luau`
- `bench/validation_identity_baseline.bench.luau`

## Scenario families and redesign relevance

This table groups workloads by the names and current repository layout. Each family still requires an execution-level review before being used as an acceptance benchmark.

| Family | Current benchmark surfaces | Redesign implication |
|---|---|---|
| Core profile open, save, lease and lifecycle | Files beginning with `lease`, `session`, `update`, `reconcile`, and `production` | Preserve unknown write, stale owner, open-corrupt, save/close and DataStore adapter correctness. |
| Scheduler/governor | `advanced`, `scheduler`, `drr`, `event` and scheduler runner files | Redesign fairness, bounded queueing, stale completion, budget admission and protected critical work. |
| Copy/validation/serialization/patch | `copy`, `validation`, `patch`, `identity`, `large`, `nonfinite` and reconciliation files | Compare semantic equivalence, allocations, bounds and end-to-end save/update behavior. |
| Mailbox/queue/inbox/outbox | `mailbox`, `queue`, `outbox`, `acceleration` and V2 migration files | Feature-removal tests should assert the removed API and writers are absent while old profile envelope compatibility remains. |
| Durable Streams and transient wakeups | `durable`, `transient`, `stream` files | Keep durable stream formats provisionally; replace existing stream wake-ups with the new transport. |
| App adapters | `playerdata`, `codenum`, `codenumvalue`, `purchase`, `maintenance`, `erasure` | Keep outside core where appropriate and preserve app-level regression coverage only for supported integrations. |
| Crash/failure injection | `crash`, `fake datastore`, `RobloxShim`, `unknown save`, `commit then fail` fixtures | Required for unknown-write, shutdown, retry, fencing and callback isolation tests. |

## CI baseline and latest-head status

On the unchanged source snapshot, these runs completed successfully:

| Workflow | Run ID | Result |
|---|---:|---|
| Luau Regression Tests | `51872925875` | Success |
| Luau Type Check | `51872925985` | Success |
| RecordStore Update Latency | `51872925878` | Workflow success; the CodSpeed WallTime values were flagged unreliable outside Macro Runner |
| Bencher Continuous Benchmarks | `51872925907` | Success; offline scheduler/stream diagnostics |

On implementation head `2bf704332bcb6461429c0febafb658cdcde8c4f1`, the following checks completed:

| Workflow | Run ID | Result |
|---|---:|---|
| Luau Type Check | `51924890980` | Success |
| Luau Regression Tests | `51924890990` | Success; all 32 workflow steps passed |

On implementation/test head `30d01de74cff0fd21faae75140fcbd1245eca2a5`:

| Workflow | Run ID | Result | Evidence |
|---|---:|---|---|
| Luau Type Check | `51979752066` | Success | Full-source analysis, full-source and two-module Rojo builds, and strict/type fixtures passed. |
| Luau Regression Tests | `51979752038` | Success | All 32 workflow steps passed. The log explicitly records the RSConfig constructor/freeze/key-bound regression and the recursive v3 sidecar-preservation regression as passed. |
| RecordStore Update Latency | `51979752442` | Success | Paired mocked Update workload completed; this is not a Roblox DataStore latency result. |
| CodSpeed CPU Simulation | `51979752025` | In progress at last poll | No final result claimed. |
| Bencher Continuous Benchmarks | `51979752070` | Cancelled | Not a pass or a failure result. |

On implementation/test head `1be6677845019a7f0c37db2cc0ac4fc70cdabc2d`, the Luau Regression Tests workflow completed successfully (run `52090122831`). The log explicitly records the strict Reconcile in-place regression, shipped RSConfig constructor/freeze/key-bound regression, and complete v3 sidecar preservation regression as passing. The Luau Type Check workflow for that head remained queued at the last poll (run `52090122699`), so strict-analysis acceptance is not claimed yet. RecordStore Update Latency (run `52090122776`) and CodSpeed CPU Simulation (run `52090122797`) were also still queued; Bencher results were not available. A new workflow set is queued for the documentation-updated PR head `62fb11072a67c75d7a89391a27b7ad3bfd1204f4`; no result is claimed until those jobs complete. CodSpeed Reconcile In-Place Merge is skipped by its workflow condition, and skipped scenarios are not results.

No Studio multi-server acceptance, live DataStoreService/MessagingService behavior test, Script Profiler/MicroProfiler capture, or shutdown acceptance has been performed for the redesign. The Reconcile Lune benchmark has not produced a valid before/after performance comparison; no speedup is claimed.

## Work still required for Task 1

- Inspect each test's actual assertions and associate it with a named invariant, input boundary, expected outcome and failure mode.
- Inspect each benchmark's harness, input distribution, warmup, repetitions, metric and result parser; determine whether it measures a representative end-to-end path.
- Map every workflow step to its owning test runner and record any duplicated, unexecuted or obsolete paths.
- For every deleted feature, replace feature-specific tests with explicit absence/dependency assertions while retaining all tests that protect shared persistence invariants.
- Re-run all relevant suites on the implementation branch and keep the final test map synchronized with the final source tree.


## Evidence-level test review

The separate document `docs/performance/recordstore-vnext-test-invariant-map.md` reads each of the 24 checked-in test files at assertion level, assigns a provisional retain/split/externalize/replace/retire disposition, separates core persistence invariants from business/service features, maps the main Lune runner, and proposes the test suites required for the two-module API and bounded transport.

The separate document `docs/performance/recordstore-vnext-benchmark-contracts.md` maps all 24 Hyperfine commands and their global one-warmup/five-run/median configuration, the four standalone Bencher diagnostics, 33 CodSpeed simulation scenarios, and source-level workload sizes for the primary performance paths.

Neither document completes a parser-backed closure inventory, nor does it prove any external game's use/non-use of the optional APIs.


## Latest branch test-count delta

The main source baseline had 22 checked-in regression scripts on the main baseline. The current branch adds `RecordStore_RSConfigRegression.server.luau` and `RecordStore_V3SidecarPreservationRegression.server.luau`, for 24 total. The main Lune runner contains 67 unique literal `.luau` source/harness paths on main and 69 on this branch; its explicit syntax-compile list contains 60 on main and 62 here, while its unique `RobloxShim.run_script` calls increase from 27 to 29 because the two new test scripts are now invoked by the runner. The pre-existing Reconcile regression remains a separate workflow runner. The two new tests are added to both `tests.project.json` and the Lune runner. The existing Reconcile in-place regression is also now wired into the Lune runner and a separate workflow stage. The complete runner passed on implementation/test head `1be6677845019a7f0c37db2cc0ac4fc70cdabc2d` (run `52090122831`).
