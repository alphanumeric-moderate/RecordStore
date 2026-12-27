# Implementation plan: RecordStore two-module core redesign

- Date: 2026-12-25
- Status: Task 1 repository-local source inventories substantially complete; compatibility-first API proposal recorded; two-module package and additive config-first constructor implemented. Persistence safety paths are unchanged; the Mailbox removal, fixed-shard transport and scheduler redesign remain unimplemented. Task 1 remains open for parser-backed/body-level and external-deployment evidence.
- Specification: `docs/superpowers/specs/2026-12-25-recordstore-two-module-redesign.md`
- Base: `main` at `f9d7295095c4ea63d695524c8526fb798ba54f50`
- Active separate audit: PR #85. Do not modify its branch or silently stack this redesign on it.

## Global constraints

- The installed package contains exactly two public ModuleScripts: `RecordStore.luau` and `RSConfig.luau`.
- Every new or substantively changed project-owned Luau source starts with `--!strict`.
- Do not introduce `any`, `:: any`, broad casts, broad suppressions, or `--!nonstrict`/`--!nocheck`.
- DataStoreService remains authoritative. Preserve key names, scopes, supported formats, fencing, revisions, and unknown-write reconciliation unless an explicit migration is approved.
- Every `UpdateAsync` transformer is deterministic, non-yielding, and free of external or process-local side effects.
- MessagingService is advisory and best-effort. It cannot authorize, commit, or confirm a durable state transition.
- Do not re-add durable mailbox, inbox, outbox, or general-purpose idempotent business transaction APIs.
- Core persistence operation IDs and idempotency required for save/lease/release correctness remain.
- Do not claim Roblox performance or service semantics from Lune, mocks, or CodSpeed simulation.
- Do not use Robin review. Keep Cubic as the final automated reviewer only if the project still uses it.

## Review Focus

1. An UpdateAsync response is lost after the write commits; retry/reconciliation must not overwrite a newer revision or replay a business effect. Owned by Tasks 4–6.
2. A stale server receives a delayed or duplicated takeover message after its lease has been replaced; it must not release or mutate the current owner's session. Owned by Tasks 5 and 8.
3. A priority storm fills the queue while lease renewal/release is due; reserved capacity and fairness must prevent critical work starvation. Owned by Task 7.
4. A persisted envelope is corrupt, future-version, or contains legacy non-finite sidecar values; it must fail closed or decode through an explicitly supported legacy path, never load defaults silently. Owned by Task 6.
5. PlayerRemoving/BindToClose races an in-flight save or delayed callback; ownership, pending mutations, task references, and admission counters must settle exactly once. Owned by Tasks 4, 7, and 10.

## Task 1 — complete baseline and function inventory

**Files:**
- Create: `docs/performance/recordstore-vnext-function-inventory.md`
- Create: `docs/performance/recordstore-vnext-persisted-format-inventory.md`
- Create: `docs/performance/recordstore-vnext-test-benchmark-inventory.md`
- Create: `docs/performance/recordstore-vnext-public-api-inventory.md`
- Create: `docs/performance/recordstore-vnext-dependency-graph.md`
- Create: `docs/performance/recordstore-vnext-test-invariant-map.md`
- Create: `docs/performance/recordstore-vnext-benchmark-contracts.md`
- Create: `docs/performance/recordstore-vnext-public-api.md`
- Inspect: all current `src/PlayerDataInitializer/*.luau`, `src/CodeNum/*`, tests, CI workflows, Rojo projects, README, and design docs.

- [x] Capture the exact main commit/tree, repository-local ModuleScript map, public export names/types, direct literal requires, and default/current Rojo install trees. External consumers are separately marked unknown.
- [x] Enumerate named function declarations/function assignments and all lexical function expressions across the 30-file main baseline; the current branch's new RSConfig module is inventoried separately.
- [ ] Complete parser-backed scope/capture/call-edge analysis and classify every function body with side effects, yielding, failure behavior, bounds, callers and tests.
- [x] Inventory profile envelope versions, sidecars, metadata names, legacy queue/mailbox key families, RecordStoreV2 store families, Durable Streams schemas, CodeNumValue formats, purchase/entitlement formats, and supported legacy readers from repository source.
- [ ] Obtain consuming-game DataStore names/scopes/key builders and confirm external API callers; these cannot be established from this repository alone.
- [x] Inventory all 22 checked-in regression scripts on the main baseline (24 on the current branch), main runner/workflow entry points, primary benchmark scenarios and measurement contracts. Per-minor-support-script assertion coverage remains open.

**Acceptance:** no public function, persisted format, runtime module, direct module dependency, or current behavior is left unclassified.

**Verify:**
- Compare inventory counts against a fresh source-tree enumeration.
- Review every function declaration against the inventory.
- Review every DataStore key/envelope constructor and parser against the format inventory.

## Task 2 — settle the new public API and package contract

**Files:**
- Update: `docs/superpowers/specs/2026-12-25-recordstore-two-module-redesign.md`
- Create: `docs/performance/recordstore-vnext-public-api.md`
- Inspect: README examples and all current public RecordStore callers.

**Progress:** `docs/performance/recordstore-vnext-public-api.md` now defines an additive config-first constructor while retaining the current four-argument constructor, `Record.Data`, `Open(default_data, recreate?)`, `MessageAsync`, the separate durable queue, Patch/Reconcile, UserIds/metadata, observers and scheduler compatibility entry points. The explicitly removed APIs are Mailbox V2, inbox, generic business transactions, outbox and their migration/delivery/wakeup adapters. The config-first constructor overload is now implemented and covered by `RecordStore_RSConfigRegression`; the fixed-shard transport has not been implemented.

- [ ] Specify exact constructors and lifecycle method signatures, return tuples/status unions, ownership/copy rules, yielding behavior, and error contracts.
- [ ] Specify a minimal newcomer flow using only RecordStore and RSConfig.
- [ ] Define the migration boundary for PlayerDataCore, PlayerData, ValueBase wrappers, and optional CodeNum representations.
- [x] Classify existing export names into keep/compatibility versus explicit Mailbox/inbox/transaction/outbox removals in the public API proposal.
- [ ] Complete signature-level fixtures and migration samples before implementation.
- [ ] Keep internal queues, owners, tokens, scheduler state, caches, and mutable profile internals private.

**Acceptance:** a consumer can implement open/update/save/close using only the final documented API; no public method has implicit or ambiguous return/error semantics.

**Verify:**
- Review API matrix against Task 1 inventory.
- Add strict positive and negative type fixtures for public option/result unions before implementation.
- Compile a minimal consumer fixture importing the actual RecordStore and RSConfig paths.

## Task 3 — implement RSConfig and two-module project mapping

**Files:**
- Create: `src/PlayerDataInitializer/RSConfig.luau`
- Keep: `src/PlayerDataInitializer/RecordStore.luau` as the existing core ModuleScript; its package path is established by Rojo mapping.
- Update: Rojo project mappings and install documentation.

- [x] Define a small declarative config table with sensible defaults and comments only where a field is not self-explanatory.
- [x] Keep service acquisition, validation, normalization, mutable state, and all runtime behavior in RecordStore.
- [x] Validate config/override names and types and normalize option bounds, enums and cross-field timing constraints through the shared normalizer; validate the detached profile default-data shape in `Open()` before any acquisition write.
- [x] Normalize options and retain the detached default-data snapshot privately before starting work.
- [x] Map exactly two RecordStore ModuleScripts in the default/example installed hierarchy; leave tests/benchmarks and app adapters outside the runtime install.

**Progress:** `RSConfig.luau`, default/example Rojo mappings, README install guidance, the separate full-source typecheck project, and a generated-RBXLX two-module verifier are in place. The typecheck workflow passed on head `82ed70355e27a2e8c8610d894fd4cb860ea273b5`, including the two-module build check. The regression suite also passed on that head. Performance, CodSpeed and Bencher runs were still in progress at the last check. Config validation/normalization and the additive config-first constructor are implemented in RecordStore.

**Acceptance:** a fresh Rojo build contains exactly two public RecordStore ModuleScripts and no required hidden module dependency.

**Verify:**
- `rojo build <new-project-file> -o /tmp/RecordStore-vnext.rbxlx`
- Inspect the built DataModel/tree and assert the exact ModuleScript count and names.
- Run the pinned strict analyzer workflow and dedicated DataModel fixtures.

## Task 4 — rework session ownership and lifecycle state machine

**Files:**
- Modify: `src/PlayerDataInitializer/RecordStore.luau`
- Create/modify: focused session lifecycle/fencing regression fixtures and Lune runners.

- [ ] Define explicit Opening, Active, Saving, Closing, Unknown, Failed, and Closed state transitions.
- [ ] Rework session lease acquisition, renewal, safety margins, fencing generation increments, takeover detection, and release.
- [ ] Ensure each async continuation carries a generation/token and revalidates ownership after every yield.
- [ ] Make PlayerRemoving and shutdown operations idempotent and bounded; avoid unbounded task spawning and callback retention.
- [ ] Preserve safe behavior when load cannot prove durable ownership: no default profile publication or success status.
- [ ] Preserve the existing fail-closed behavior on corrupt/future/unknown records.

**Acceptance:** stale owners cannot write or release after takeover; no profile is published as active until the durable ownership result is confirmed.

**Verify:**
- Focused lease/fencing/lifecycle tests.
- `lune run bench/run_crash_simulator_regression.luau`
- `lune run bench/run_production_adapter_safety_regression.luau`
- Studio multi-server takeover and shutdown acceptance before platform claims.

## Task 5 — rework write orchestration and uncertain-outcome recovery

**Files:**
- Modify: `src/PlayerDataInitializer/RecordStore.luau`
- Modify: unknown-save, session lifecycle, and adapter regressions.

- [ ] Give each durable operation an immutable request description and stable operation identity where reconciliation requires it.
- [ ] Separate known-not-committed, committed, conflict, permanent failure, and unknown outcomes.
- [ ] On unknown outcomes, perform authoritative uncached reconciliation against exact operation ID, owner, fencing generation, and revision.
- [ ] Never blindly replay a write whose result could have committed.
- [ ] Detach immutable save snapshots without losing newer mutations arriving while the previous write is unresolved.
- [ ] Keep all external effects outside UpdateAsync transforms.

**Acceptance:** injected commit-then-error, pre-commit failure, concurrent mutation, and takeover traces preserve the newest valid data and never allow a stale write.

**Verify:**
- `lune run bench/run_regression_tests.luau`
- `lune run bench/run_unknown_save_recovery_regression.luau` (add/rename runner if needed)
- `lune run bench/run_production_adapter_safety_regression.luau`
- Live DataStore fault/latency test where supported.

## Task 6 — unify read, decode, validation, copy, mutation, snapshot, and serialization paths

**Files:**
- Modify: `src/PlayerDataInitializer/RecordStore.luau`
- Modify: RecordStore validation, patch, non-finite, corruption, and legacy-format fixtures.

- [ ] Rework the complete read/decode/validate/prepare/encode pipeline around typed internal representations and explicit ownership.
- [ ] Fuse compatible traversals only where exact semantics and custom-validator isolation remain intact.
- [ ] Preserve defensive copying for public Record.Data, Get(), GetLastSaved(), callback inputs, and validator arguments.
- [ ] Preserve Update/Patch atomicity, mutation detection, snapshots, LastSaved, and save/reopen behavior.
- [ ] Keep exact JSON encoding as the final payload-size authority.
- [ ] Preserve all supported legacy and non-finite sidecar formats and reject unsupported future/corrupt data.
- [ ] Validate runtime values from DataStore/config/callback boundaries; strict types are not runtime validation.

**Acceptance:** old supported records round-trip correctly; malformed and future formats fail closed; no external alias can mutate an internal snapshot; serialization and validation do not skip required work.

**Verify:**
- `lune run bench/run_regression_tests.luau`
- Existing Patch, UpdateValidation, NonFiniteNumbers, LegacyPayload, OpenCorrupt, and UnknownSaveRecovery regressions.
- New differential, property, boundary, and malformed-payload tests.
- Strict analyzer and Rojo build.

## Task 7 — redesign scheduler and request governor

**Files:**
- Modify: `src/PlayerDataInitializer/RecordStore.luau`
- Create/modify: scheduler state-machine, fairness, budget, and replay tests.
- Modify: scheduler benchmark definitions.

- [ ] Define work classes separately from priority, deadlines, operation class, and durability criticality.
- [ ] Add library-only protected critical persistence capacity; generic public jobs cannot request or inherit it.
- [ ] Implement bounded per-owner fairness, cost-aware DRR or an equivalently proven selector, deterministic FIFO tie-breaking, deadline/age influence, and anti-starvation behavior.
- [ ] Rework read/write budget admission, cost estimates, retry tokens/backoff, bounded in-flight work, cancellation, expiry, and queue-overflow behavior.
- [ ] Rework every scheduler/governor function, including observation, queue indexing, candidate selection, DRR accounting, history, shadow/replay, metrics, dispatch, and shutdown.
- [ ] Remove unused selector features or complexity only after proving that no retained public contract depends on them.
- [ ] Keep unknown callback outcomes out of automatic retry unless the callback explicitly proves no effect committed.

**Acceptance:** critical lease work is protected; interactive work is responsive; normal/background work remains fair under sustained load; queue and memory are bounded; all counters/reservations settle exactly once.

**Verify:**
- `lune run bench/run_advanced_scheduler_regression.luau`
- `lune run bench/run_scheduler_security_regression.luau`
- `lune run bench/run_scheduler_bugfix_regression.luau`
- `lune run bench/run_scheduler_critical_vulnerability_regression.luau`
- `lune run bench/run_scheduler_hot_path_regression.luau`
- `lune run bench/run_scheduler_metrics_window_regression.luau`
- Run matched backlog scaling benchmarks at realistic and adversarial queue sizes.

## Task 8 — implement the new cross-server messaging transport

**Files:**
- Modify: `src/PlayerDataInitializer/RecordStore.luau`
- Create/modify: transport protocol, fault simulation, and messaging regression fixtures.

- [ ] Implement a fixed, bounded, namespaced shard topology with no per-player subscriptions.
- [ ] Define a versioned envelope with opaque identities, target routing, expiry, and bounded payload.
- [ ] Validate total encoded byte size against current official platform constraints and leave substantial quota headroom.
- [ ] Add bounded send admission through the shared experience-wide MemoryStoreHashMap reservation governor (initial ceiling: 20 reservations per 60-second window across all namespaces and shards), with bounded coalescing only for explicitly coalescible hints, deduplication history, retry/backoff, and callback dispatch. A local per-server bucket may smooth bursts but is not a substitute for shared coordination.
- [ ] Expose explicit Start/Stop/Close lifecycle and clean every connection/task on shutdown.
- [ ] Integrate takeover notifications only as advisory re-check signals; actual ownership remains a fresh DataStore read plus conditional fenced write.
- [ ] Keep profile load/save/recovery correct with messaging disabled, throttled, lost, duplicated, delayed, or unavailable.

**Acceptance:** malformed or stale messages cannot mutate a profile; duplicate/lost/reordered messages do not break ownership; service failure degrades to local persistence/reconciliation.

**Verify:**
- Lune tests for malformed/oversized messages, loss, duplication, reordering, unknown publish, rate limiting, overflow, handler failures, and teardown.
- Deterministic crash simulator tests.
- Studio multi-server acceptance using the actual MessagingService API; mock results do not satisfy this gate.

## Task 9 — remove unused durable business-messaging features

**Files:**
- Modify: `src/PlayerDataInitializer/RecordStore.luau`
- Remove obsolete source: Mailbox V2/migration, V2 acceleration, outbox/inbox adapters, and any dedicated files identified by the completed inventory.
- Remove or update tests/docs specific to deleted API only after replacement/absence assertions exist.

- [ ] Remove embedded durable mailbox, legacy mailbox import/migration, transactional inbox, outbox, outbox dispatch/delivery, and general idempotent business transaction APIs.
- [ ] Remove dead adapters, internal state, scheduler work classes, config knobs, migration paths, and documentation that existed only for these features.
- [ ] Preserve generic core save/lease/release idempotency and unknown-write reconciliation.
- [ ] Search every direct require, exported API, README section, spec, fixture, benchmark, and CI step for deleted identifiers.
- [ ] Ensure no compatibility wrapper silently keeps the removed behavior reachable.

**Acceptance:** no removed public export or required runtime file remains; no unrelated core durability protection is removed.

**Verify:**
- Repository-wide source/docs search for removed symbol families.
- A static dependency check asserts there are no references to removed ModuleScripts/APIs.
- The remaining full regression/type/build suites pass.

## Task 10 — finish two-module consolidation and consumer migration

**Files:**
- Modify: Rojo project files, `README.md`, installation examples, API docs, migration docs.
- Modify/remove: current PlayerData and PlayerDataCore modules after their behavior has been classified.

- [ ] Consolidate retained behavior into RecordStore; keep all internal helpers local/private.
- [ ] Remove PlayerDataCore, PlayerData, IntegerInfinityValue, CodeNumFormatter, CodeNumValue, RecordStoreV2, and other package runtime modules from the installed hierarchy after every retained consumer has an explicit migration or exclusion.
- [ ] Preserve optional CodeNum as an external application-owned concern only if the compatibility inventory confirms a consumer; do not make it a mandatory RecordStore require.
- [ ] Provide a compact RSConfig example for defaults, datastore identity, schema, autosave, and lease policy.
- [ ] Provide a minimal open/update/save/close example and an explicit old-to-new migration guide.
- [ ] Ensure default installation does not require a dedicated initializer ModuleScript or any hidden ModuleScript.

**Acceptance:** new users install exactly two RecordStore ModuleScripts; migrated users can identify each old API's replacement or know that the feature was intentionally removed.

**Verify:**
- Rojo build plus parsed DataModel tree count assertion.
- Static require graph search.
- Minimal consumer compile/typecheck.
- Manual migration example review and README links.

## Task 11 — complete every function inventory disposition

**Files:**
- Update: `docs/performance/recordstore-vnext-function-inventory.md`
- Modify: all retained runtime functions from Tasks 4–10.

- [ ] Review each function against the specification's ten-point function review.
- [ ] Link each rewritten function to behavior tests and, where material, benchmarks.
- [ ] Give a concrete reason for every retained function whose implementation is not changed.
- [ ] Remove functions whose only callers/features have been removed.
- [ ] Audit the final function inventory against source after dead-code removal; no stale or unclassified row remains.

**Acceptance:** 100% of function inventory entries have a final disposition and no orphaned function remains.

**Verify:** automated source/function enumeration compared with the final inventory and manual call-graph review for exported entry points.

## Task 12 — performance baselines, profiling, and optimization acceptance

**Files:**
- Modify: `bench/*`, `benchmarks/*`, `codspeed.yml`, and performance report docs where necessary.

- [ ] Preserve comparable baseline workloads for open/load, Update, Patch, save, close, serialization/validation, scheduler selection, and cross-server protocol encoding/dispatch.
- [ ] Profile the complete operation path, not isolated syntax fragments.
- [ ] Compare baseline/candidate under the same runner, input distribution, warmup/repetition policy, and operation mix.
- [ ] Report median and relevant tail distributions, variance, throughput, and memory/allocation evidence.
- [ ] Retain an optimization only when the benefit is repeatable and worth added complexity/retained memory.
- [ ] Run Roblox Script Profiler/MicroProfiler for actual Roblox scheduler, engine, GC, and service-bound workloads.

**Acceptance:** every performance claim has a named workload, baseline/candidate revision, environment, commands, data, correctness results, and platform-evidence classification.

**Verify:**
- Existing relevant Lune regressions and benchmarks.
- `codspeed run --mode simulation` for configured simulation workloads.
- Studio/target-device traces for Roblox-specific claims.

## Task 13 — final compatibility, security, CI, and release review

**Files:**
- Update: README, migration docs, Rojo projects, CI workflows, tests, and function/format inventories.

- [ ] Run the full repository regression workflow, strict typecheck workflow, all applicable Rojo builds, and relevant CodSpeed scenarios.
- [ ] Review all new/changed persistence transforms for purity, deterministic replay, and non-yielding behavior.
- [ ] Review every trust boundary, session transition, async yield, and shutdown path.
- [ ] Run the actual Roblox multi-server test for cross-server messaging and concurrent session acquisition.
- [ ] Inspect exact final runtime module tree and require graph.
- [ ] Map every specification requirement to code/tests/evidence and mark remaining platform acceptance as unverified if not run.
- [ ] Keep the PR draft until all required evidence and migration notes are present.

**Acceptance:** no outstanding function audit, data-format inventory, security review, type/build failure, or unexplained behavior difference remains. Any unavailable live-platform gate is explicitly listed as a release blocker, not claimed as passed.

**Verify:**
- `lune run bench/run_regression_tests.luau`
- `lune run bench/run_advanced_scheduler_regression.luau`
- `lune run bench/run_crash_simulator_regression.luau`
- `lune run bench/run_production_adapter_safety_regression.luau`
- `rojo build <new-project-file> -o /tmp/RecordStore-vnext.rbxlx`
- Full GitHub Actions Luau Regression Tests and Luau Type Check workflows.
- Studio multi-server session and MessagingService acceptance.


## Progress log

### 2026-12-26 - repository baseline and inventory

Added the repository-local audit documents:

- `docs/performance/recordstore-vnext-function-inventory.md`: 1,527 line-anchored named-declaration/function-assignment candidates with preliminary dispositions. This count is not a count of AST functions.
- `docs/performance/recordstore-vnext-function-closure-inventory.md`: token-aware lexical scan of the original 30-file `main` baseline, 47,674 newline-terminated lines, 2,008 executable `function` keywords, 1,376 named declarations and 632 function-valued expressions. It is explicitly not an AST.
- `docs/performance/recordstore-vnext-persisted-format-inventory.md`: profile envelope versions 1/2/3 and sidecars; legacy queue and Mailbox key families; RecordStoreV2 durable row shapes; Durable Streams manifest/head/segment/group/cursor schemas and bounds; CodeNumValue and purchase/entitlement formats. Deployment-owned adapter stores remain application evidence.
- `docs/performance/recordstore-vnext-public-api-inventory.md`: 48 baseline/50 current exported type names, all 58 `Record` members, 33 `Options` fields, 38 `Mock` fields and nested service surfaces; 41 root exports (21 direct assignments plus 20 public function declarations).
- `docs/performance/recordstore-vnext-dependency-graph.md`: 39 static `require` edges across 14 source files, including the initializer-to-PlayerData edge, lazy CodeNumValue/CodeNumFormatter edges and the RecordStoreServices aggregator.
- `docs/performance/recordstore-vnext-test-benchmark-inventory.md` and `docs/performance/recordstore-vnext-test-invariant-map.md`: 22 baseline plus 2 new config/sidecar regressions, main Lune runner counts (67 unique literal source/harness paths and 27 runtime calls at baseline; 69/29 on the current branch; explicit syntax-compile lists are 60/62), 31 workflow steps plus their runner setup/cleanup and assertion-level dispositions.
- `docs/performance/recordstore-vnext-benchmark-contracts.md`: four standalone diagnostics, 24 Hyperfine commands, 33 CodSpeed simulation entries and the measured workload inputs.
- `docs/performance/recordstore-vnext-public-api.md`: compatibility-first API proposal.

The base inventory describes the original 30-file main source snapshot (47,674 newline-terminated source lines). The current branch adds 186 newline-terminated lines to `RecordStore.luau` and `RSConfig.luau` as a 31st source file (29 newline-terminated lines and zero function expressions), bringing the source total to 47,889 newline-terminated lines. The default and example Rojo projects install exactly two ModuleScripts: RecordStore and RSConfig.

**Task 1 remains open** for the parser-backed AST/capture inventory, per-function body-level side-effect/yield/error/caller/test evidence, full minor-benchmark review, and consuming-game call-site/configuration evidence. No local Luau AST executable is installed in this working environment; the CI analyzer proves syntax/type acceptance but does not export an AST. The connected repositories show no clear consumer project, which is not proof that no deployed or unlinked game uses the APIs.

Historical base-source CI passed regression and typecheck. On implementation head `2bf704332bcb6461429c0febafb658cdcde8c4f1`, Luau Type Check passed and all 32 Luau Regression workflow steps passed. The Lune regression runner loaded the actual packaged RSConfig source through the shim and recursively verified the v3 sidecar tree. No Studio multi-server, live DataStoreService/MessagingService, Script Profiler/MicroProfiler or shutdown acceptance has been run.

### Additional Task 1 progress - public API inventory

Added `docs/performance/recordstore-vnext-public-api-inventory.md` from the source type and export declarations. It records 48 baseline/50 current exported type names; all 58 `Record` members; all 33 `Options` fields; 38 `Mock` fields; 41 root exports (21 direct assignments plus 20 public function declarations); and the public method names on Mailbox V2, Durable Streams, publisher, worker and TransientMessaging clients.

The document explicitly marks dispositions provisional. The precise API signature matrix and external consumer search remain open. In particular, no absence-of-use claim is made for Mailbox or transaction APIs until consuming-game call sites are available.


### Additional Task 1 progress - repository-local dependency graph

Added `docs/performance/recordstore-vnext-dependency-graph.md`. The graph maps all 38 literal static ModuleScript `require` edges across 31 source files, including lazy `PlayerDataCore -> CodeNumValue`, `PlayerDataCore -> CodeNumFormatter` and `CodeNumValue -> CodeNumFormatter` edges, the `RecordStoreServices` aggregator, and the initializer's child Script reference as a separate non-require edge.

The scan found no ModuleScript `require` calls inside the core `RecordStore.luau`; it is already a dependency-leaf within this repository snapshot. This does not prove there are no dependencies outside the repository or dynamically loaded from asset/package IDs.


### Additional Task 1 progress - test and benchmark contracts

Added:

- `docs/performance/recordstore-vnext-test-invariant-map.md`: assertion-level summary and provisional disposition for every checked-in test file; separates invariants that must survive from APIs/features that are being removed or externalized; maps runner-level suites and required vNext regressions.
- `docs/performance/recordstore-vnext-benchmark-contracts.md`: four standalone Bencher diagnostics; 24 Hyperfine workloads; one warmup, five measured runs and median aggregation; 33 CodSpeed simulation scenarios; key workload shapes and limits.

Runner counts are explicit and distinct: the main baseline contains 67 unique literal source/harness paths and 27 unique runtime `RobloxShim.run_script` calls; this branch contains 69 literal paths and 29 unique runtime calls. The existing Reconcile regression is a separate workflow stage and is not one of the main runner calls. The explicit syntax-compile list itself has 60 paths on main and 62 on this branch. The literal references contain 24 unique `bench/*.luau` entries. These are not interchangeable metrics.

The checked-in test-to-invariant map is source-based and assertion-oriented, but still preliminary where one test exercises both core and optional APIs. External game code is not available to prove which optional APIs are currently used. The benchmark contracts are source-level Lune/Mock contracts only; no Roblox engine profiler evidence has been produced.


### Task 2 proposal - compatibility-first API (2026-12-26)

The API proposal is additive for ordinary profile construction:

- New: `RecordStore.new(RSConfig, profile_id, overrides?)`
- Retained: `RecordStore.new(store_name, scope, key, options)`
- Retained: `record:Open(default_data, recreate?)`, `record.Data`, Get/Update/Patch/Reconcile, Save/Close/Delete, UserIds/metadata, SubscribeChanges, MessageAsync, and existing lifecycle/diagnostic compatibility surfaces.
- Removed by explicit redesign scope: Mailbox V2, transactional inbox, generic business transactions/receipts, transactional outbox/delivery, Mailbox migration/import APIs, and old TransientMessaging wake-up adapters.
- Retained separately: the legacy `RecordStoreQueue` durable queue API and formats. It is not the Mailbox V2 API; old migration/freeze marker reads remain fail-closed.

The config-first constructor and config normalization are now implemented in RecordStore. The fixed-shard MessagingService transport remains a later implementation task. This proposal does not remove mutable `Record.Data` or silently change the existing constructor/lifecycle signatures.

## Progress log - two-module package slice

### 2026-12-26 - initial package wiring

Added `src/PlayerDataInitializer/RSConfig.luau` as a strict, declarative module. It preserves the current PlayerDataCore DataStore identity (`PlayerData_Test1`, `global`, `Player_`), schema version 1 and default profile data, and carries only the supported persistence/lifecycle settings needed by the current constructor. It does not include leaderstats, ValueBase adapters, CodeNum, purchase/maintenance adapters, or scheduler rollout controls.

Changed `default.project.json` and `examples.project.json` to expose only:
- `ServerScriptService.RecordStore.RecordStore`
- `ServerScriptService.RecordStore.RSConfig`

The previous default mapping installed the entire `PlayerDataInitializer` folder, its initializer Script, many sibling ModuleScripts and `ReplicatedStorage.CodeNum`. Those are no longer part of the default package project. Their source and the legacy `tests.project.json` compatibility graph remain untouched for this slice.

Updated README install instructions and the basic player bootstrap. The README sample uses the additive config-first constructor; the legacy four-argument constructor remains supported and is documented separately for compatibility. Both constructor forms are implemented. The close helper retries only `busy` on the same handle and surfaces non-`closed` results; it does not blindly retry `unknown`. Player lifecycle/leaderstats binding is application code; RecordStore itself registers bounded BindToClose handling when required.

### Regression test added

Added `bench/verify_two_module_install.py` and a step in `.github/workflows/luau-typecheck.yml` that runs `rojo build default.project.json` and verifies:
- exactly two ModuleScripts exist, named `RecordStore` and `RSConfig`;
- no Script or LocalScript is installed;
- both ModuleScripts are direct children of the `ServerScriptService.RecordStore` folder.

The verifier reads instance names from XML `Properties/Name`, supports Rojo's actual `<roblox>` root with direct service children as well as an explicit `DataModel` wrapper, and requires the package folder directly under `ServerScriptService`. The current Luau Type Check workflow passed the verifier.

**Current status:** the config-first constructor is implemented as an additive overload in production and Mock. A default-data template is deep-copied and recursively frozen once per config-table identity in a weak-key cache shared by production and Mock; each Open deep-copies it into an independent profile. The factory/cache are captured by the constructor IIFEs through temporary `_internals`, avoiding extra top-level local registers. Type Check and all regression steps passed on implementation head `30d01de74cff0fd21faae75140fcbd1245eca2a5`, including the freeze and early key-length regressions. A subsequent shim-only type/validation adjustment has not yet been verified by CI on the latest PR head. Persistence/lease/save internals, scheduler and messaging runtime have not been redesigned.


### Task 3 implementation progress - config-first constructor

Implemented in `src/PlayerDataInitializer/RecordStore.luau`:

- Exported `Config` and `ProfileOverrides` types.
- Additive `RecordStore.new(config, profile_id, overrides?)` overload and matching `RecordStore.Mock.new` overload.
- Strict config/option/override field allowlists and validation through the existing `normalize_options` path.
- One-time key prefix composition followed by the existing DataStore identity/key validation.
- One deep-copied, recursively frozen default-data template shared per config-table identity through a weak-key cache. `Open()` deep-copies it independently for each Record only when no explicit default is supplied; explicit `Open(default_data, recreate?)` retains precedence and behavior.
- Existing four-argument production and Mock constructor paths remain unchanged in their validation and `make_record` call.
- Added `RecordStore_RSConfigRegression` covering the actual packaged `RSConfig.luau` source module, its DataStore identity/schema/default values, config-backed key and persisted record, same-config multi-profile snapshot isolation, metadata/UserIds overrides, explicit Open-default precedence, invalid configurations, and the legacy constructor.

Luau Type Check passed and all 32 Luau Regression workflow steps passed on head `2bf704332bcb6461429c0febafb658cdcde8c4f1`. The additive constructor did not change UpdateAsync transforms, profile envelope serialization, lease/fencing or unknown-write reconciliation.


### Task 3/4 safety evidence - version-3 sidecar preservation test

Added `tests/RecordStore_V3SidecarPreservationRegression.server.luau`, mapped in `tests.project.json` and the Lune regression runner. It seeds a valid implementation-version-3 envelope with non-empty inbox receipts, transaction receipts and a pending outbox event. After Open/Save/Close, the test recursively compares the entire sidecar tree against the seeded value, including all receipt result bodies and nested payloads, and verifies the envelope remains version 3.

This regression is required even though inbox/transaction/outbox APIs are removed. Existing server-written sidecar data must survive normal vNext profile activity. The current source already parses, validates and clones those sidecars in the ordinary persistence transforms; the new test pins that behavior before feature deletion. The sidecar and config regressions passed with the rest of the Luau Regression workflow on head `2bf704332bcb6461429c0febafb658cdcde8c4f1`.
