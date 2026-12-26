# Implementation plan: RecordStore two-module core redesign

- Date: 2026-12-25
- Status: Task 1 in progress; runtime implementation has not started. Task 1 remains open pending the gaps listed below.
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

- [ ] Capture the exact main commit, tree, module graph, public exports, exported types, direct requires, external callers, and every installed ModuleScript.
- [ ] Enumerate every public and private function in the current RecordStore, PlayerDataCore, scheduler/governor, V2, acceleration, adapters, codecs, and lifecycle modules.
- [ ] Classify every function as rewrite, simplify, retain with evidence, compatibility wrapper, or delete. Record call sites, side effects, yielding, failure behavior, bounds, and tests.
- [ ] Inventory DataStore names/scopes/key prefixes, envelope versions, sidecars, metadata, legacy formats, migrations, quarantine/erasure markers, and old-binary compatibility.
- [ ] Inventory all tests and benchmark scenarios and map them to the behavior they prove.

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

**Progress:** a proposed public API contract is drafted in `docs/performance/recordstore-vnext-public-api.md`. It defines the two-ModuleScript install tree, a plain declarative RSConfig, a beginner open/update/save/close flow, profile-targeted fixed-shard messaging methods, and explicit remove/retain decisions. It is deliberately a breaking proposal. No API has been accepted or implemented yet.

- [ ] Specify exact constructors and lifecycle method signatures, return tuples/status unions, ownership/copy rules, yielding behavior, and error contracts.
- [ ] Specify a minimal newcomer flow using only RecordStore and RSConfig.
- [ ] Define the migration boundary for PlayerDataCore, PlayerData, ValueBase wrappers, and optional CodeNum representations.
- [ ] Classify every existing exported API as keep, replace, or remove; map each breaking change to an explicit migration note.
- [ ] Keep internal queues, owners, tokens, scheduler state, caches, and mutable profile internals private.

**Acceptance:** a consumer can implement open/update/save/close using only the final documented API; no public method has implicit or ambiguous return/error semantics.

**Verify:**
- Review API matrix against Task 1 inventory.
- Add strict positive and negative type fixtures for public option/result unions before implementation.
- Compile a minimal consumer fixture importing the actual RecordStore and RSConfig paths.

## Task 3 — implement RSConfig and two-module project mapping

**Files:**
- Create: `src/RecordStore/RSConfig.luau`
- Create or move: `src/RecordStore/RecordStore.luau` (initial strict shell/API boundary only)
- Update: Rojo project mappings and install documentation.

- [ ] Define a small declarative config table with sensible defaults and comments only where a field is not self-explanatory.
- [ ] Keep service acquisition, validation, normalization, mutable state, and all runtime behavior in RecordStore.
- [ ] Validate unknown fields, types, bounds, finite numbers, enum values, and cross-field constraints in one shared boundary.
- [ ] Normalize into a private immutable configuration snapshot before starting work.
- [ ] Map exactly two RecordStore ModuleScripts in the installed hierarchy; leave tests/benchmarks outside the runtime install.

**Acceptance:** a fresh Rojo build contains exactly two public RecordStore ModuleScripts and no required hidden module dependency.

**Verify:**
- `rojo build <new-project-file> -o /tmp/RecordStore-vnext.rbxlx`
- Inspect the built DataModel/tree and assert the exact ModuleScript count and names.
- Run the pinned strict analyzer workflow and dedicated DataModel fixtures.

## Task 4 — rework session ownership and lifecycle state machine

**Files:**
- Modify: `src/RecordStore/RecordStore.luau`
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
- Modify: `src/RecordStore/RecordStore.luau`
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
- Modify: `src/RecordStore/RecordStore.luau`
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
- Modify: `src/RecordStore/RecordStore.luau`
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
- Modify: `src/RecordStore/RecordStore.luau`
- Create/modify: transport protocol, fault simulation, and messaging regression fixtures.

- [ ] Implement a fixed, bounded, namespaced shard topology with no per-player subscriptions.
- [ ] Define a versioned envelope with opaque identities, target routing, expiry, and bounded payload.
- [ ] Validate total encoded byte size against current official platform constraints and leave substantial quota headroom.
- [ ] Add bounded send admission, coalescing only for explicitly coalescible hints, deduplication history, retry/backoff, and callback dispatch.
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
- Modify: `src/RecordStore/RecordStore.luau`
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

### 2026-12-26 - Task 1 inventory pass

Added:

- `docs/performance/recordstore-vnext-function-inventory.md`
  - Enumerates all 30 current source Luau files and 1,527 named function declarations.
  - Gives a preliminary disposition for each named declaration.
  - Adds the current RecordStore public surface, exported type categories, current installed-module count, and sampled dependency edges.
- `docs/performance/recordstore-vnext-persisted-format-inventory.md`
  - Maps current profile envelope versions 1, 2 and 3, legacy envelope shapes, metadata names, queue and mailbox key families, RecordStoreV2 store families, Durable Streams keys, CodeNumValue formats, purchase and entitlement schemas, and existing CI baseline evidence.
- `docs/performance/recordstore-vnext-test-benchmark-inventory.md`
  - Lists all 22 checked-in regression files, 24 unique runner references in the main Lune regression runner, 30 named Luau Regression workflow steps, and all 102 benchmark/support Luau files; explicitly distinguishes name-derived labels from verified assertions.
- `docs/performance/recordstore-vnext-public-api-inventory.md`
  - Enumerates all 48 exported types, the 58-member `Record` type, 33 `Options` fields, 37 `Mock` members, module exports, and embedded Mailbox/Streams/Publisher/Worker/TransientMessaging surfaces; dispositions remain provisional pending external caller review.
- `docs/performance/recordstore-vnext-dependency-graph.md`
  - Maps all 36 static `require` edges across the 30 source files, including the lazy CodeNumValue import, the 21-import `RecordStoreServices` hub, and the initializer child-Script reference; excludes game-level external dependencies.
- `docs/performance/recordstore-vnext-test-invariant-map.md`
  - Inspects each of the 22 checked-in test files at assertion level; separates core persistence guarantees from mailbox/inbox/outbox/business transaction APIs and app-owned CodeNum, PlayerData, purchase and maintenance services; defines required replacement suites.
- `docs/performance/recordstore-vnext-benchmark-contracts.md`
  - Records the four standalone Bencher diagnostics, all 24 Hyperfine commands and their one-warmup/five-run/median measurement settings, 33 CodSpeed simulation scenarios, and primary workload input sizes.

Snapshot facts verified against the exact branch tree:

- Current source contains 30 Luau files: 29 ModuleScripts and one server Script.
- The current default Rojo layout maps the `PlayerDataInitializer` folder and `CodeNum`, and does not yet contain the desired `RSConfig.luau`.
- The function inventory contains 1,527 named declaration rows.
- The test inventory maps 22 `tests/*.server.luau` scripts, 60 syntax-compiled source/harness paths, 27 unique main-runner runtime invocations, 30 named regression workflow steps, and 102 `bench/*.luau` support/benchmark scripts.
- The public API inventory lists all 48 exported type names, 58 Record members, 33 Options fields, 37 Mock members, and nested optional service method surfaces.
- The repository-local dependency inventory records 36 static `require` edges across 12 files, plus the `init.server.luau` child-Script link.

Task 1 is **not complete**. Remaining gaps:

- Complete AST/parser-backed function and anonymous-closure inventory.
- Complete the public API matrix with every type signature, runtime return/error union, callback replay/yield contract and copy/ownership guarantee; names and member counts are now inventoried.
- Repository-local literal direct/lazy `require` graph is mapped; external modules, conditional asset loading and the full consuming-game require graph remain unverified.
- Search consuming application repositories for external callers; those call sites are not visible in this repository.
- The checked-in test files have an assertion-level retain/split/externalize/replace map; runner-level mappings and primary benchmark input contracts are documented. Remaining: inspect every minor benchmark/support script and map every assertion/runner branch to a precise invariant and failure mode.
- Complete the remaining persisted-format details for Durable Streams manifest, configured maintenance stores and caller-owned external service stores.
- Replace the broad provisional per-function dispositions with final evidence for side effects, yielding, error behavior, limits, callers and tests.

Baseline evidence recorded:

- Luau Regression Tests run `51872925875`: success.
- Luau Type Check run `51872925985`: success.
- RecordStore Update Latency run `51872925878`: workflow success; its CodSpeed WallTime values are explicitly not accepted as reliable measurements because the run did not use a Macro Runner.
- Bencher Continuous Benchmarks run `51872925907`: success on offline diagnostics.
- Latest previously checked documentation head `6fc793d3abb8acd26936f36576fd1efbbd51cbfc`: Type Check was in progress, Regression Tests were queued, RecordStore Update Latency and CodSpeed CPU Simulation were in progress, and Bencher was pending. Historical source-snapshot CI passes above remain the only completed regression/typecheck evidence recorded here.
- No Studio multi-server, live DataStoreService, live MessagingService, Script Profiler/MicroProfiler, or shutdown acceptance has been run for this redesign.

No runtime source file has been changed. Task 2 and all implementation tasks remain gated on Task 1 review and the outstanding data/API compatibility checks above.


### Additional Task 1 progress - public API inventory

Added `docs/performance/recordstore-vnext-public-api-inventory.md` from the source type and export declarations. It records 48 exported type names; all 58 members of the `Record` type; all 33 `Options` fields; all 37 `Mock` fields; 18 directly assigned module exports plus the two accessors assigned inside the mock initialization block; and the non-underscore public method names on Mailbox V2, Durable Streams, publisher, worker and TransientMessaging clients.

The document explicitly marks dispositions provisional. The precise API signature matrix and external consumer search remain open. In particular, no absence-of-use claim is made for Mailbox or transaction APIs until consuming-game call sites are available.


### Additional Task 1 progress - repository-local dependency graph

Added `docs/performance/recordstore-vnext-dependency-graph.md`. The graph maps all 36 literal static ModuleScript `require` edges found across the 30 source files. It includes the lazy `PlayerDataCore -> CodeNumValue` import, the 21-module `RecordStoreServices` aggregator, and the initializer's child Script reference as a separate non-require edge.

The scan found no ModuleScript `require` calls inside the core `RecordStore.luau`; it is already a dependency-leaf within this repository snapshot. This does not prove there are no dependencies outside the repository or dynamically loaded from asset/package IDs.


### Additional Task 1 progress - test and benchmark contracts

Added:

- `docs/performance/recordstore-vnext-test-invariant-map.md`: assertion-level summary and provisional disposition for every checked-in test file; separates invariants that must survive from APIs/features that are being removed or externalized; maps runner-level suites and required vNext regressions.
- `docs/performance/recordstore-vnext-benchmark-contracts.md`: four standalone Bencher diagnostics; 24 Hyperfine workloads; one warmup, five measured runs and median aggregation; 33 CodSpeed simulation scenarios; key workload shapes and limits.

Runner counts are now explicit and distinct: 60 unique paths syntax-compiled by the main Lune runner, 27 unique runtime `RobloxShim.run_script` calls, and 24 unique `bench/*.luau` strings in its literal compile/run path list. These are not interchangeable metrics.

The checked-in test-to-invariant map is source-based and assertion-oriented, but still preliminary where one test exercises both core and optional APIs. External game code is not available to prove which optional APIs are currently used. The benchmark contracts are source-level Lune/Mock contracts only; no Roblox engine profiler evidence has been produced.


### Task 2 proposal draft - 2026-12-26

Added `docs/performance/recordstore-vnext-public-api.md` as a concrete API proposal. It narrows normal profile usage to:

- `RecordStore.new(RSConfig, profile_id)`
- `record:Open(default_data?)`
- `record:Get()` and `record:Update(callback)`
- `record:Save()`, `record:Close()`, and `record:Delete()`

The draft removes direct mutable `Record.Data` access in favor of defensive copies, removes user-facing generic transaction/inbox/outbox/Mailbox APIs, and replaces public legacy `MessageAsync`/TransientMessaging paths with profile-targeted `PublishMessageAsync` and `SubscribeMessages` methods backed by the single fixed-shard transport. Durable Streams remains provisional, with its old wake-up client removed.

The proposal is not yet accepted. External consumers are unknown, several optional APIs (Patch, Reconcile, UserIds/metadata, observers, Durable Streams) still have gated keep/remove decisions, and config defaults/limits need exact source and Roblox budget validation. No runtime source has changed.


## Progress log - two-module package slice

### 2026-12-26 - initial package wiring

Added `src/PlayerDataInitializer/RSConfig.luau` as a strict, declarative module. It preserves the current PlayerDataCore DataStore identity (`PlayerData_Test1`, `global`, `Player_`), schema version 1 and default profile data, and carries only the supported persistence/lifecycle settings needed by the current constructor. It does not include leaderstats, ValueBase adapters, CodeNum, purchase/maintenance adapters, or scheduler rollout controls.

Changed `default.project.json` and `examples.project.json` to expose only:
- `ServerScriptService.RecordStore.RecordStore`
- `ServerScriptService.RecordStore.RSConfig`

The previous default mapping installed the entire `PlayerDataInitializer` folder, its initializer Script, many sibling ModuleScripts and `ReplicatedStorage.CodeNum`. Those are no longer part of the default package project. Their source and the legacy `tests.project.json` compatibility graph remain untouched for this slice.

Updated README install instructions and the basic player bootstrap. The documented sample uses the current, implemented four-argument constructor and supplies `RSConfig.default_data` to `Open`; the config-first constructor remains only a proposed API and is not claimed to work yet. Player lifecycle/leaderstats binding is application code; RecordStore itself registers bounded BindToClose handling when required.

### Regression test added

Added `bench/verify_two_module_install.py` and a step in `.github/workflows/luau-typecheck.yml` that runs `rojo build default.project.json` and verifies:
- exactly two ModuleScripts exist, named `RecordStore` and `RSConfig`;
- no Script or LocalScript is installed;
- both ModuleScripts are direct children of the `ServerScriptService.RecordStore` folder.

The first verifier version incorrectly read instance names from Item attributes. It was corrected to read the XML `Properties/Name` value. The earlier failing run is not counted as a valid red test because the verifier had that parsing defect. The corrected verifier must be confirmed on the next completed CI run before this slice is marked verified.

**Current status:** package/source changes have been made; the fresh typecheck/build and regression workflows for the latest head have not yet been observed to completion. The constructor API, removal of Mailbox/transactions/outbox, and scheduler changes remain later tasks. No runtime persistence logic has been modified in this slice.
