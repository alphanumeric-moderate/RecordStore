# RecordStore vNext benchmark contracts

## Snapshot and method

- Source snapshot: main at f9d7295095c4ea63d695524c8526fb798ba54f50.
- Current benchmark environment uses Lune 0.11.0 on Ubuntu runners, with Roblox API shims for most core workloads.
- bench/ contains 102 Luau files, of which 53 are named *.bench.luau. Many very small files are entry-point delegates; count them as runnable entry points, not 53 independent benchmark algorithms.
- The root CodSpeed config contains 33 named simulation entries.
- Bencher runs four separate diagnostic scripts, then 24 named Hyperfine workloads.
- These benchmarks measure local Luau/Lune/Mock execution and deterministic synthetic workloads. They do not establish Roblox VM, DataStoreService, MessagingService, scheduler contention, garbage collector or server-frame performance.

## Measurement contract: Bencher / Hyperfine

The Bencher job in `.github/workflows/bencher.yml` is enabled when repository variable `BENCHER_PROJECT` is configured. The diagnostics, Hyperfine benchmark and publish steps run only when the `BENCHER_API_KEY` secret is also present; with the project variable but no API key, the job starts and explicitly skips those benchmark steps.

- Runner: ubuntu-24.04.
- Lune: 0.11.0.
- Four diagnostics are run directly before the Hyperfine suite.
- Hyperfine: one warmup, five measured runs per named command, JSON output.
- Bencher adapter: shell_hyperfine.
- Aggregate: median.
- Pull-request baseline: base branch and base SHA are passed, with start-point clone thresholds and --error-on-alert.
- Main-branch threshold configuration: latency, t-test, max sample size 64, upper boundary 0.99.

### Four standalone diagnostics

| Script | Workload and measurement |
|---|---|
| bench/scheduler_backlog_scaling.bench.luau | 4 selectors (FIFO, weighted, deadline, DRR) × 6 scenarios × 4 queue sizes (128, 512, 2,048, 8,192) = 96 cases. Two repeats per case. Scenarios: all-ready, quarter-ready, none-ready, owner-saturated, dependency-heavy and non-inheritable-dependency-heavy. Queue construction occurs outside the timed TakeNext call. |
| bench/scheduler_completion_scaling.bench.luau | 4 queue sizes × 3 lane cardinalities (1, 8, 64) = 12 cases. Five repeats. Fills eight in-flight items and measures indexed MarkCompleted versus a benchmark-only legacy scan that walks queued and in-flight items to clean DRR deficits. |
| bench/drr_lane_cardinality.bench.luau | 17 valid combinations of queue sizes 128/512/2,048/8,192 and distinct lanes up to 2,048. Five samples each. Enqueue/setup is outside the timed TakeNext call; selection result is completed after timing. |
| bench/durable_streams_index_break_even.bench.luau | 7 producer-pool fixtures × 4 segment sizes (16, 32, 48, 64) × 4 batch sizes (4, 8, 16, 32) × 5 duplicate/conflict scenarios = 560 cases. Seven alternating-order samples per case, with 24 batch repetitions per sample. Compares linear segment scan against rebuilding an index and using it for each batch. This isolates index lookup trade-offs and is not a full DataStore stream benchmark. |

### 24 Hyperfine measurements

| Name | Executed script | Source-level workload |
|---|---|---|
| scheduler-mixed-128 | bench/advanced_scheduler.bench.luau | 128 items, 16 owners, four algorithms; deterministic mixed lanes/classes/cost/deadline and virtual service time. This entry runs all four selectors as a smoke/diagnostic workload. |
| scheduler-fifo-128 | bench/advanced_scheduler_fifo.bench.luau | Same fixed 128-item / 16-owner workload with FIFO selection. |
| scheduler-weighted-128 | bench/advanced_scheduler_weighted.bench.luau | Same fixed workload with weighted selection. |
| scheduler-deadline-128 | bench/advanced_scheduler_deadline.bench.luau | Same fixed workload with deadline selection. |
| scheduler-drr-128 | bench/advanced_scheduler_drr.bench.luau | Same fixed workload with deficit round robin. |
| durable-stream-single-publish | bench/durable_stream_publish_single.bench.luau | Durable stream single-event publish scenario. |
| durable-stream-batch-publish | bench/durable_stream_publish_batch.bench.luau | Durable stream batch publish scenario. |
| lease-renewal-snapshot | bench/lease_renewal_stats.bench.luau | Full scheduler/lease-renewal diagnostic snapshot. |
| lease-renewal-advice | bench/lease_renewal_advice.bench.luau | Lightweight lease renewal advice calculation. |
| scheduler-disabled | bench/scheduler_disabled_overhead.bench.luau | Scheduler-disabled direct execution overhead. |
| scheduler-enabled | bench/scheduler_enabled_overhead.bench.luau | Scheduler-enabled dispatch overhead. |
| session-lifecycle | bench/session_lifecycle.bench.luau | 40 mock records; five Update calls per session; Save, Close, reopen and read validation. |
| large-profile-update-save | bench/large_profile.bench.luau | Profile with 150 inventory items and 50 quests; five sparse updates each followed by Save, observer notification, direct Data mutation captured by Close and reopen verification. |
| update-validation-pipeline | bench/update_validation_pipeline.bench.luau | 240 inventory items, 80 quests, 32 in-memory Update calls; nested item/quest edits with checksum validation. Save is not timed as a repeated operation; Close ends the workload. |
| patch-validation-pipeline | bench/patch_update_pipeline.bench.luau | Same 240-item / 80-quest profile shape and 32 update iterations, using six patch operations per iteration against matching touched paths. |
| reconcile-pipeline | bench/reconcile_pipeline.bench.luau | Profile with 480 inventory items and 120 quests; 32 no-op reconciliations, then one nested default-insertion reconciliation. Setup is outside each timed interval. |
| wide-profile-change-diff | bench/change_diff.bench.luau | Profile with 750 dictionary items; one update changes one nested item while a change observer is connected. |
| legacy-migration-history | bench/legacy_migration.bench.luau | 15 records per case across three envelope paths (45 total): marker envelope, previous payload/generation shape, and corrupt current envelope recovered from history; each case opens and closes. |
| read-version-history | bench/read_history.bench.luau | Builds 60 versions using Update+Save; performs 30 read_async calls, lists versions and reads up to 30 historical versions. |
| codenum-arithmetic | bench/codenum.bench.luau | 500 CodeNum arithmetic and encode/decode round trips using a large scientific-exponent value. Application numeric library only, not core persistence. |
| codenumvalue-format | bench/codenumvalue.bench.luau | 500 CodeNumValue normalization/decode/format cycles on a high-exponent number. Application codec only. |
| playerdata-startup-eager | bench/playerdata_startup_eager.bench.luau | PlayerData initialization with eager optional CodeNumValue loading. |
| playerdata-startup-lazy | bench/playerdata_startup_lazy.bench.luau | PlayerData initialization with lazy optional CodeNumValue loading. |
| playerdata-set-paths | bench/playerdata_set_paths.bench.luau | PlayerData.Set path lookup workload. Application integration only. |

## Other benchmark workloads that are not in the 24 Hyperfine list

| Family | Script examples | Contract / relevance |
|---|---|---|
| Copy and validation | copy_traversal_baseline, validation_identity_baseline, update_validation_pipeline, patch_update_pipeline | Current/past profiles with hundreds of nested values; useful for copy/validation path profiling. |
| Identity-set and diff | identity_set, identity_set_diff, change_diff | Paired old-source/current-source workloads, typically 500 or 750 dictionary/list entries and one sparse mutation. |
| Event payloads | event_payloads, event_payload_reuse | 1,000-entry archive, 16 sparse updates or one full subtree attach; change observer connected. |
| Reconcile | reconcile_baseline, reconcile, reconcile_pipeline | 500-item or 480-item inventory with default fields; no-op and default insertion cases. |
| Update sync | update_sync_baseline, update_sync | 750-key-wide nested profile with eight local Update operations; paired source comparison. |
| Scheduler scaling | scheduler_first_selection_scaling_codspeed, scheduler_backlog_scaling, scheduler_completion_scaling, drr_lane_cardinality | Queue depth 128 to 8,192; lane cardinality up to 2,048; timed selection/completion methods with setup outside selected intervals. |
| Stream internals | durable_stream_publish_single, durable_stream_publish_batch, durable_streams_index_break_even | Publisher workloads and pure in-memory segment-index break-even tests. |
| Persistence adapter | production_adapter, FakeDataStore | 20 fake-backed profiles × four mutations; one save each; every fifth save injected with commit-then-error and checked for fresh read-back reconciliation. FakeDataStore is not Roblox DataStoreService. |
| History and migration | read_history, legacy_migration | 60 saved versions; legacy v1/current format fixtures and corrupt-current recovery paths. |
| App-level number handling | codenum, codenum_multiprecision, codenumvalue, codenumvalue_migration | Optional numeric codec arithmetic, normalization, display and legacy conversion; move outside RecordStore benchmarks once modules are externalized. |
| Lease metrics | lease_renewal_timing_workload, lease_renewal_stats, lease_renewal_advice | Local advice/diagnostic calculations; not evidence of real-world Roblox lease timing. |

## CodSpeed simulation and paired Update WallTime

- .github/workflows/codspeed.yml runs 33 named scenarios in CodSpeed CPU simulation mode, on ubuntu-24.04, with Lune 0.11.0.
- codspeed.yml states that most workloads run via Lune and bench/RobloxShim.luau.
- The CI workflow explicitly notes this account cannot use Macro Runners and says not to accept exec-harness WallTime results.
- .github/workflows/codspeed-update-latency.yml is a separate paired mock Update benchmark. It materializes a historical pre-optimization RecordStore source file by Git SHA, then uses the same benchmark script with a baseline/current variant.
- benchmarks/RecordStore.bench.luau runs 3,000 RecordStore.Mock Update calls against a small nested profile with 32 inventory entries. DataStoreService.GetDataStore intentionally errors if called. The measured code path is not real DataStore I/O.
- codspeed-update-latency.yml config uses a one-second warmup and a 30-second maximum time for each paired benchmark.
- The workflow runner produces CodSpeed WallTime estimates that have been flagged unreliable outside Macro Runner. Treat the run completion as evidence the workload executed, not the displayed WallTime as an accepted improvement claim.

## Required benchmark rules for vNext

1. Keep a stable Lune/Mock baseline for source-level algorithm comparisons, and a separate Roblox Studio profile for engine-specific performance.
2. Compare like with like: identical data shape, queue depth, owner cardinality, read/write mix, warmup, sample count, runner class and metric.
3. Measure both isolated hot-path operations and end-to-end workflows. Do not confuse queue construction/setup with the timed selection interval.
4. Record median and tail distributions where available, workload parameters, seed, runtime/runner version and source commit.
5. Include correctness checks and checksums in every benchmark; fail if a benchmark stops exercising the intended path.
6. Run baseline and candidate on the same runner and source conditions. Do not compare different hardware sessions as if they were paired.
7. Use Script Profiler/MicroProfiler in Roblox Studio for GC/allocation and server-frame evidence; do not infer this from Lune walltime.
8. Rebenchmark scheduler selection and completion after the new scheduler is implemented; keep queue sizes at 128, 512, 2,048 and 8,192, include owner saturation, blocked dependencies, ready ratios and lane cardinality.
9. Retire or move CodeNum, PlayerData, purchase, mailbox, acceleration and service-adapter benchmarks with their modules. Preserve core large-profile, validation, unknown-write, lease and lifecycle workloads.
10. Keep separate benchmarks for cross-server MessagingService, but validate them with Studio multi-server tests and Roblox quotas rather than treating local mock timings as throughput evidence.

## Task 1 benchmark audit status

- Hyperfine command list and global measurement configuration: mapped.
- Main scheduler, Update, Patch, Reconcile, diff, large-profile, history, migration and fake-adapter workload inputs: source-inspected.
- All 102 bench files have been indexed; not every minor CodSpeed scenario has been individually inspected.
- Some workloads are paired against a historical source snapshot; confirm that source path/version before carrying those exact comparisons forward.
- No Roblox Studio Script Profiler/MicroProfiler benchmark has been run for this redesign.
