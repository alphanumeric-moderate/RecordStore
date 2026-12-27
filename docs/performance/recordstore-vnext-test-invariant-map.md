# RecordStore vNext test-to-invariant map

## Snapshot and evidence boundary

- Source snapshot: main at f9d7295095c4ea63d695524c8526fb798ba54f50.
- Checked-in server-script tests: 24 on the current branch (22 baseline + 2 additions).
- Main Lune runner: baseline 60 unique paths syntax-compiled, 67 unique literal `.luau` source/harness paths overall and 27 `RobloxShim.run_script` calls; current branch has 62 syntax-compiled paths, 69 literal paths overall and 29 calls. The two new test files add two compile paths and two runtime calls; the pre-existing Reconcile regression is exercised by its own workflow runner, not the main runner.
- .github/workflows/luau-regression.yml: 31 named steps, including Lune installation and 30 regression stages.
- This map is based on inspected assertion paths and runner calls. It does not claim every Roblox engine behavior is exercised by the Lune mock runtime.

## Disposition terms

- **Core retain**: must remain in the two-module core acceptance suite.
- **Split**: preserve shared invariant assertions, but remove assertions for an API being deleted.
- **Externalize**: move to a separate application/operations package and keep tested there only if a consuming application uses it.
- **Replace**: retire the old implementation test and add tests for the new behavior.
- **Retire**: remove after confirming no consuming application depends on the optional feature; not permission to delete persisted data.
- **Conditional retain**: keep if Task 2 decides the public capability remains supported.

## 1. Checked-in tests

| Test file | Observed assertion coverage | Disposition | Required vNext action |
|---|---|---|---|
| **CodeNumFormattingRegression.server.luau** | CodeNum version and display formatting; finite/negative/infinite/NaN values; configurable decimals and suffix formatting; CN1/CN2 serialization, scientific notation and high-exponent round trip; invalid format options rejected. | Externalize | Keep in a CodeNum package/consumer test suite. RecordStore must not import CodeNum or require its Value/formatting modules. |
| **CodeNumValueRegression.server.luau** | StringValue-backed CodeNum codec; current JSON envelope and older schema migration/normalization. | Externalize | Preserve CodeNumValue compatibility tests outside the core if the consuming game still uses it. |
| **IntegerInfinityValueRegression.server.luau** | NumberValue normalization for +/-infinity, NaN, and finite nearest rounding including negative values. | Externalize | Move into the application numeric-value adapter suite. It is not a persistence-core requirement. |
| **PlayerDataSetRegression.server.luau** | PlayerData initialization, scheduler rollout, value schema validation, leaderstats and display formatting; uncertain ownership/save backpressure; commit-then-error reconciliation; shutdown flush and reopen. | Split / Externalize | Move PlayerData/leaderstats behavior tests to app integration. Extract core assertions for uncertain save, stale ownership, mutation fencing, shutdown and reopen into RecordStore-only tests. |
| **PurchaseAuthorityMigrationRunnerRegression.server.luau** | Bounded paged purchase-ledger migration; checkpoint idempotency; lost response reconciliation; digest/count mismatch; source revision conflict; stable cursor ordering; malformed/corrupt/future checkpoint failure; concurrent CAS. | Externalize | Retain in purchase migration package only if used. Do not embed purchase-specific checkpoint or manifest workflows in RecordStore. |
| **PurchaseDataStoreAuthorityRegression.server.luau** | Purchase identity claims, stable player/product binding, duplicate/conflicting claims, response-loss recovery, historical backfill, stale generation rejection, erasure locator and hashed tombstone privacy. | Externalize | Move to purchase/receipt authority package. Preserve its own fences and tombstone tests if deployed. |
| **PurchaseReceiptProcessorRegression.server.luau** | Exactly-once purchase reducer effects; duplicate/conflicting/malformed/unsafe receipts; permanent purchase ledger after sidecar expiry; fail-closed migration from old receipt state; external authority and unknown-write retry cases. | Externalize / Split | Purchase reducer and permanent-ledger tests remain in the app package. Keep separate RecordStore unknown-write and profile mutation tests that do not call purchase transaction APIs. |
| **RecordStoreMaintenanceRobloxAdapterRegression.server.luau** | Fresh list/read adapter behavior, cursor paging, job identity on deletes, range/prefix validation, eligibility, checkpoint reconciliation, generation-aware deletion and stale-generation skips. | Externalize | Preserve in operations/maintenance adapter tests if the game uses the adapter; do not install the adapter as a core ModuleScript. |
| **RecordStoreV2NonSaveServicesRegression.server.luau** | Mixed V2 service coverage: service registry, trace redaction/retention, generic transaction and inbox/outbox receipts, purchase receipt safety, cross-profile saga/transfer settlement, deduplication/conflicts, response loss, manual resolution and transition history. | Split / Externalize / Retire | Split by service. Retire inbox/outbox/business-transaction tests with those APIs. Move purchase and cross-profile business workflows to app packages. Keep diagnostics only if retained by Task 2. Preserve core write/fence behavior as isolated persistence tests. |
| **RecordStore_EventQueueRegression.server.luau** | Bounded change-event overflow and truncated full-snapshot collapse; detached snapshots and subscriber copies; deterministic path ordering; observer isolation; event queue overflow; legacy durable queue and Mailbox message-handler queue semantics; nested-save busy behavior. | Split | Keep change-observer delivery bounds, snapshot detachment, callback isolation, and legacy durable-queue behavior. Remove Mailbox V2-specific message processing. Add fixed-shard transport tests separately. |
| **RecordStore_LegacyPayloadRegression.server.luau** | Invalid options rejected; opaque legacy numeric application payload survives update/save/close/reopen without core interpretation. | Core retain | Preserve opaque application data and explicit legacy-decoder boundaries. Do not add CodeNum knowledge to the core. |
| **RecordStore_NonFiniteNumbersRegression.server.luau** | +/-infinity and NaN preserved through open, Update, JSON placeholder/sidecar serialization and reopen; reserved-key isolation; quarantine marker handling; depth boundary and over-depth rejection; malformed marker paths fail as corrupt. | Core retain / Split | Keep all profile value codec, depth, no-partial-mutation and malformed-envelope assertions. Move quarantine-specific integration assertions to operations tests only if quarantine leaves core. |
| **RecordStore_NonSaveRoadmapRegression.server.luau** | Mixed non-save API checks: diagnostics/session status; old mailbox migration/maintenance; Profile Doctor; history/diff redaction and limits; read-only migration preview; generic transactions/inbox/outbox; further service checks. | Split | Keep read-only diagnostics/history/migration-preview checks only for APIs retained in Task 2. Remove Mailbox and general transaction/inbox/outbox portions. Move quarantine/erasure/repair maintenance behavior to app-owned operations tests if externalized. |
| **RecordStore_OpenCorrupt_CompatibilityRegression.server.luau** | Legacy envelope migration; generation-zero fencing; historical baseline recovery; old lease-bearing envelope fails closed; data preservation on update/save/reopen; direct Data mutations at Close; validator isolation; ordered change events; sync-path direct mutation; cycles/shared-subtree clone safety. | Core retain / Split | Keep envelope, tombstone, fencing, fail-closed, copy-isolation and update/save/reopen assertions. Preserve direct public Data behavior only if Task 2 retains mutable Data. Remove or move observer-specific assertions if observers are not kept. |
| **RecordStore_OutboxConsumerAdapterRegression.server.luau** | Durable outbox to destination Mailbox delivery; inbox dedupe, forged-target and unsafe-user rejection, unsupported-version handling, activation and explicit prune behavior. | Retire | Retire with outbox/inbox/Mailbox APIs. Replace with new MessagingService tests that assert best-effort delivery, duplicate/loss tolerance, TTL validation, bounded handler queue, no lease authority and DataStore re-check. |
| **RecordStore_OutboxMailboxAdapterRegression.server.luau** | Atomic debit+outbox event, durable mailbox receipt, duplicate delivery receipt preservation, wrong target and rollout denial, malformed metadata and closed-destination rejection. | Retire / Split | Remove outbox/mailbox adapter tests. Keep core conditional-write/unknown-write and caller-validation assertions in independent persistence tests. |
| **RecordStore_PatchRegression.server.luau** | Copy-on-write patch paths; caller value detachment; nested mutation/revision; invalid parent/sparse arrays/depth/node count/buffer/string/JSON boundaries; atomic rollback on batch failure; validator rollback; invalid root/unknown operation; save/reopen. | Conditional retain | Keep if Task 2 supports Patch. Otherwise its copy/atomic-validation invariants must still be tested through Update and ordinary mutation API tests. |
| **RecordStore_QuarantineFenceRegression.server.luau** | Durable quarantine markers; ambiguous commit reconciliation; idempotent/conflicting fence identity; writer denial; fail-closed unknown/future schema; release-pending recovery; orphan discovery; generation/revision/fingerprint checks; erasure override. | Split / Externalize | Keep generation, writer-gating, ambiguous fence-write and stale-owner assertions at the core boundary. Move quarantine/erasure manifest lifecycle and operational resolution to app-owned operations if no longer public. |
| **RecordStore_Reconcile_InPlaceRegression.server.luau** | Existing values preserved while missing template fields/subtrees inserted; incompatible shape ignored; sparse template fails without partial mutation; stale public Data references cannot mutate the replacement table after no-op Reconcile; Save/reopen persists reconciled data. | Conditional retain | Keep if Reconcile remains public. Preserve the no-op copy/aliasing regression and equivalent data-preservation/atomic-validation coverage through any supported replacement mutation API. |
| **RecordStore_TransactionMutationReconciliationRegression.server.luau** | General transaction callback mutations interleaved with local changes; preflush deadline; array mutation; unknown committed transaction retry returns duplicate receipt; validator-rejected merge and same-ID recovery. | Split | Retire user-facing business transaction API and receipt tests. Preserve tests for concurrent local mutation during persistence, revision correctness, unknown-write reconciliation and dirty watermark semantics through core Save/Update tests. |
| **RecordStore_UnknownSaveRecoveryRegression.server.luau** | Extensive unknown save/renew/release cases: commit-then-error, read failure, write ID reconciliation, uncertain ownership/durability, mutation fencing, authoritative read-back, stale lease, concurrent local mutation, close/release recovery. | Core retain | Preserve and expand. This suite protects core persistence idempotency and must not be removed with generic business transactions. |
| **RecordStore_UpdateValidationRegression.server.luau** | Detached Update snapshot, validator invocation rules, saved snapshot, direct mutation detection, reconciliation, sparse arrays/string/node/depth/cycle validation, custom iterator, close-time snapshot and persisted data checks. | Core retain | Preserve and expand around new internal codec/validator structure, no-yield callback contract and bounded validation cost. |

| **RecordStore_RSConfigRegression.server.luau** | Requires the actual shipped `ServerScriptService.RSConfig` module; checks its DataStore identity/schema/default fields; constructs a Mock record from that module and verifies key/default persistence; verifies strict option/override validation, one-time prefixing, metadata/UserIds overrides, explicit Open-default precedence and legacy constructor behavior; creates a second profile using the same config after caller mutation and proves the shared immutable template is not aliased. | Core retain | Keep as config/package acceptance coverage. `RobloxShim` must expose and load the same source module at `ServerScriptService.RSConfig` for the Lune run. |
| **RecordStore_V3SidecarPreservationRegression.server.luau** | Seeds a format-3 profile containing inbox receipts, transaction receipts and a pending outbox event; after Open/Save/Close recursively compares the entire sidecar tree against the original, including receipt result bodies, identities, revision/expiry fields, outbox payload/destination and delivery state, and verifies the profile envelope remains version 3. | Core retain | Keep after removing sidecar writers and public business APIs. This guards against destructive format downgrade, truncation or sidecar loss. |

## 2. Runner-level suites not represented as one checked-in test file

The main `bench/run_regression_tests.luau` compiles 60 unique paths and executes 27 unique `RobloxShim.run_script` entries. The current main runner compiles 62 paths and executes 29 entries. The existing Reconcile in-place regression is invoked by the separate `bench/run_reconcile_regression_tests.luau` entry point and its own workflow step. The main runner has 67 unique literal `.luau` references overall versus 69 on the current branch. The direct invocation list includes:

| Runner / script | Observed purpose | vNext disposition |
|---|---|---|
| **bench/run_services_regression.luau** | Service facade bindings and optional service bundle | Retire with RecordStoreServices if Task 2 removes the facade; add import-graph assertions for the two-module package |
| **bench/run_durable_streams_regression.luau** | Durable Streams API, ordering, consumer and persistence behavior | Conditional retain; decide public ownership before implementation. Stream data format remains provisionally in scope |
| **bench/run_transient_messaging_regression.luau** | Current per-stream/per-partition wake-up subscriptions | Replace with fixed-shard transport tests |
| **bench/run_outbox_adapter_unit_regression.luau** | Outbox-to-mailbox adapter units | Retire with outbox/Mailbox |
| **bench/run_v2_services_regression.luau** | V2 facade/services including service orchestration | Split by service; remove deleted services, externalize app workflows |
| **bench/run_mailbox_v2_migration_regression.luau** | V3-to-V2 migration and import compatibility | Retire migration writer/API; preserve old stored data until separate retention decision |
| **bench/run_scheduler_bugfix_regression.luau** | Scheduler behavior and bug regressions | Core retain, rewrite assertions for the new scheduler |
| **bench/run_erasure_regression.luau** | User-data erasure orchestration | Externalize unless erasure is deliberately kept inside the core contract |
| **bench/run_crash_simulator_regression.luau** | Deterministic crash/restart/fault injection | Core retain; update models for new ownership/write states |
| **bench/run_acceleration_regression.luau** | Old MemoryStore sorted-map hints and wake-up acceleration queues | Retire the hint cache/queue; replace with fixed-shard transport lifecycle and bounds. Keep only the distinct shared MemoryStore publish-budget reservation for messaging; no profile persistence or lease path may depend on MemoryStore. |
| **bench/run_offline_maintenance_runner_regression.luau** | Offline maintenance and manifest runner | Externalize to an operations package |
| Other direct tests/*.server.luau calls | See the checked-in test table above | Apply per-file dispositions above |

The luau-regression workflow has 31 named steps: Lune setup plus 30 named scenario steps. It includes a separate Reconcile snapshot-isolation run in addition to the main core runner. Beyond the main runner, it invokes separate regression workloads for CodeNum, CodeNumValue, PlayerData, raw envelope depth, DRR missing cursor, advanced scheduler, scheduler security/bugfix/critical-vulnerability/hot-path/metrics, Mailbox V2 ordering and migration, wake-up acceleration, offline maintenance, production adapter safety, maintenance adapters, SHA-256, purchase authority/receipt/inventory, and entitlement erasure. These workflows must be split or re-routed by the same boundaries above.

## 3. Core invariants that must survive feature removal

The following are not optional business services. They remain required even though generic business transaction, inbox, outbox and Mailbox APIs are removed:

1. **Authoritative ownership:** session leases, fencing generations, stale-owner rejection, tombstones and non-resurrection.
2. **Ambiguous write handling:** stable persistence operation identity, uncertain result state, fresh authoritative read-back, no duplicate revision or lost local mutation.
3. **Revision and dirty state:** concurrent local updates are not lost when a save/lease operation commits or returns an uncertain result.
4. **Codec and fail-closed behavior:** malformed/corrupt/future envelopes do not silently create a default record; legacy formats supported by the project remain readable.
5. **Caller-data ownership:** deep copy boundaries, validator isolation, cycle/sparse/depth/node/size checks and no partial mutation on validation failure.
6. **Lifecycle:** close, shutdown, renewal, release, retry and interruption behavior preserve the ownership contract.
7. **Observability:** error codes and durability state needed to diagnose uncertain writes stay available even if broad optional service telemetry is removed.

## 4. Required new test suites for the redesign

Add `LegacyQueueCompatibilityRegression` as a preserved suite rather than a removal test. It must cover current and legacy queue envelope reads, enqueue/claim/ack/retry/dead-letter behavior, queue key identity, fail-closed retirement/freeze markers, bounded processing and handler error isolation. Mailbox V2 migration writers are removed, but already-written retirement/freeze markers must continue to prevent accidental reactivation of frozen legacy queues.



| New suite | Required assertions |
|---|---|
| **RSConfigRegression** | Beginner-readable defaults; valid and invalid config; unknown keys; bounds and cross-field relationships; immutable normalized snapshot; namespace/key compatibility |
| **TwoModuleProjectRegression** | Rojo output contains exactly two installed ModuleScripts; no runtime third-module dependency; no hidden PlayerData/initializer/service-aggregator requirement |
| **PublicAPISurfaceRegression** | Removed transaction/inbox/outbox/Mailbox symbols absent; supported Save/Update/Open/Close/Message/Streams methods match documented signatures |
| **EnvelopeV1V2V3CompatibilityRegression** | Read/write preservation for existing formats; implementation-version-3 sidecars kept opaque/preserved; future versions fail closed; no silent sidecar loss |
| **CoreUnknownWriteRegression** | Commit-then-error, precommit failure, read-after-error failure, retry with same durable write identity, stale generation, dirty local mutation preservation |
| **SchedulerFairnessRegression** | FIFO/tie ordering, per-owner fairness, deadlines/aging, critical reserve, bounded queue, backpressure, no starvation, retry state, stale completion rejection |
| **TransportProtocolRegression** | Fixed shard mapping; bounded topic/envelope; TTL, version, target and namespace validation; duplicates, loss, reordering; bounded dedup and handler queue |
| **TransportLifecycleRegression** | Subscription start/stop, close, reconnect, rate-limit/backpressure, handler exception isolation, no unbounded retry/queue growth |
| **TransportAuthoritySeparationRegression** | A notification cannot grant/release ownership or commit a profile; takeover always re-checks authoritative DataStore state |
| **NoRemovedWritersRegression** | No new writes to Mailbox V2, inbox/transaction receipt or outbox key families after feature retirement; old data remains readable/preserved. The separate legacy RecordStoreQueue writers remain enabled and are tested independently. |
| **RobloxStudioMultiServerAcceptance** | Actual MessagingService delivery, service quotas, two-server ownership races and shutdown. Not replaceable by Lune Mock tests. |

## 5. External application acceptance still required

No RecordStore consumer project with PlayerData runtime code was found in the connected GitHub account. That does not prove no Roblox place, private repository or unlinked consumer exists.

Before deleting/externalizing public methods, the consuming game owner must supply or identify:
- actual ServerScriptService and ReplicatedStorage project layout;
- scripts requiring PlayerDataCore, RecordStoreServices, RecordStoreV2 or adapters;
- usage of Mailbox, queue, inbox, transactions, outbox, Durable Streams, purchase/erasure/maintenance;
- deployed DataStore names/scopes and any custom key builders;
- production rollout and rollback path for old envelopes and durable sidecars.

**Task 1 is not complete** until this evidence is available or the API migration scope is explicitly accepted as a breaking change by the application owner.


## 6. Added two-module install regression

`bench/verify_two_module_install.py` is invoked by the Luau Type Check workflow after the Rojo sourcemap step. It builds `default.project.json` to RBXLX and inspects the generated XML using Python's standard library. It asserts that the installed tree contains exactly two scripts, both ModuleScripts named `RecordStore` and `RSConfig`, with both as direct children of the `ServerScriptService.RecordStore` folder. This prevents the default project from accidentally re-installing the old initializer, application adapters or CodeNum.

The first verifier draft incorrectly read names from Item attributes; Rojo stores them under `Properties/Name`. That implementation was corrected. The first run is therefore not accepted as a valid failing test. The current implementation still requires a completed CI pass against the corrected verifier and current package tree.

The separate `RSConfigRegression` runtime test remains required. It should load the actual module through Rojo and assert its store identity, key prefix, schema version, default profile data, and supported option bounds. The current static strict-type check covers syntax/type analysis, not all runtime configuration values.


## Current branch regression additions

Two tests were added after the 22-file main baseline: the config-first constructor suite and the version-3 sidecar preservation suite. The main Lune runner now syntax-compiles 62 unique paths and makes 29 runtime script invocations. The latest branch CI status must be checked before reporting these tests as passing.
